const { pool } = require('../database/db');

async function create({ full_name, email, password_hash }) {
  const result = await pool.query(
    'INSERT INTO users (full_name, email, password_hash) VALUES ($1, $2, $3) RETURNING id, full_name, email, created_at',
    [full_name, email, password_hash],
  );
  return result.rows[0];
}

async function getByEmail(email) {
  const result = await pool.query(
    'SELECT id, full_name, email, password_hash FROM users WHERE email = $1',
    [email],
  );
  return result.rows[0] || null;
}

async function getById(id) {
  const result = await pool.query(
    'SELECT id, full_name, email FROM users WHERE id = $1',
    [id],
  );
  return result.rows[0] || null;
}

module.exports = { create, getByEmail, getById };
