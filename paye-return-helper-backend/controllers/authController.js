const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const userModel = require('../models/userModel');
const { getJwtSecret } = require('../middleware/auth');
const { sendWelcomeEmail } = require('../services/emailService');

function validation(message, field) {
  const error = new Error(message);
  error.status = 400;
  error.code = 'VALIDATION_ERROR';
  error.field = field;
  throw error;
}

function validateCredentials(body) {
  if (typeof body.full_name !== 'string' || !body.full_name.trim() || body.full_name.trim().length > 150) {
    validation('full_name must be a non-empty string of at most 150 characters', 'full_name');
  }
  if (typeof body.email !== 'string' || body.email.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(body.email)) {
    validation('email must be a valid email address of at most 150 characters', 'email');
  }
  if (typeof body.password !== 'string' || body.password.length < 6) {
    validation('password must be at least 6 characters long', 'password');
  }
}

function createToken(user) {
  return jwt.sign(
    { email: user.email, full_name: user.full_name },
    getJwtSecret(),
    { subject: user.id, expiresIn: '12h' },
  );
}

function publicUser(user) {
  return { id: user.id, full_name: user.full_name, email: user.email };
}

async function register(req, res) {
  validateCredentials(req.body);
  const full_name = req.body.full_name.trim();
  const email = req.body.email.trim().toLowerCase();
  const password_hash = await bcrypt.hash(req.body.password, 12);

  let user;
  try {
    user = await userModel.create({ full_name, email, password_hash });
  } catch (error) {
    if (error.code === '23505') {
      const conflict = new Error('An account with this email already exists');
      conflict.status = 409;
      conflict.code = 'CONFLICT';
      throw conflict;
    }
    throw error;
  }

  if (process.env.RESEND_API_KEY) {
    void sendWelcomeEmail(user).catch((error) => {
      console.error('Unable to send welcome email:', error.message);
    });
  }
  res.status(201).json({ token: createToken(user), user: publicUser(user) });
}

async function login(req, res) {
  const email = typeof req.body.email === 'string' ? req.body.email.trim().toLowerCase() : '';
  const password = typeof req.body.password === 'string' ? req.body.password : '';
  const user = email ? await userModel.getByEmail(email) : null;
  const passwordMatches = user ? await bcrypt.compare(password, user.password_hash) : false;
  if (!passwordMatches) {
    return res.status(401).json({
      success: false,
      error: { code: 'INVALID_CREDENTIALS', message: 'Email or password is incorrect' },
    });
  }
  return res.json({ token: createToken(user), user: publicUser(user) });
}

function me(req, res) {
  res.json({ user: publicUser(req.user) });
}

module.exports = { register, login, me };
