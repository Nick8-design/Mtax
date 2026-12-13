jest.mock('../models/userModel');
jest.mock('../services/emailService', () => ({
  sendSubmissionReceipt: jest.fn().mockResolvedValue({}),
  sendWelcomeEmail: jest.fn().mockResolvedValue({}),
}));

const bcrypt = require('bcryptjs');
process.env.JWT_SECRET = 'test-jwt-secret-that-is-at-least-32-characters';
const request = require('supertest');
const userModel = require('../models/userModel');
const { app } = require('../server');

const registeredUser = {
  id: '36a449c4-0885-489d-ae20-5ba143fc9e23',
  full_name: 'Ada Lovelace',
  email: 'ada@example.com',
};

beforeEach(() => {
  jest.clearAllMocks();
});

describe('authentication API', () => {
  test('registers a user and returns a bearer token with the public profile', async () => {
    userModel.create.mockImplementation(async (user) => ({ ...registeredUser, password_hash: user.password_hash }));

    const response = await request(app).post('/api/auth/register').send({
      full_name: 'Ada Lovelace',
      email: 'ADA@example.com',
      password: 'secure-pass-123',
    });

    expect(response.status).toBe(201);
    expect(response.body.user).toEqual(registeredUser);
    expect(typeof response.body.token).toBe('string');
    expect(userModel.create).toHaveBeenCalledWith(expect.objectContaining({
      email: 'ada@example.com',
      password_hash: expect.not.stringContaining('secure-pass-123'),
    }));
  });

  test('logs in with valid credentials and rejects invalid credentials', async () => {
    const password_hash = await bcrypt.hash('secure-pass-123', 4);
    userModel.getByEmail.mockResolvedValue({ ...registeredUser, password_hash });

    const success = await request(app).post('/api/auth/login').send({
      email: 'ada@example.com',
      password: 'secure-pass-123',
    });
    expect(success.status).toBe(200);
    expect(success.body.user).toEqual(registeredUser);
    expect(success.body.token).toBeTruthy();

    const failure = await request(app).post('/api/auth/login').send({
      email: 'ada@example.com',
      password: 'wrong-password',
    });
    expect(failure.status).toBe(401);
  });

  test('serves the authenticated user profile from the token', async () => {
    userModel.create.mockResolvedValue(registeredUser);
    const registered = await request(app).post('/api/auth/register').send({
      full_name: registeredUser.full_name,
      email: registeredUser.email,
      password: 'secure-pass-123',
    });

    const response = await request(app).get('/api/auth/me')
      .set('Authorization', `Bearer ${registered.body.token}`);
    expect(response.status).toBe(200);
    expect(response.body.user).toEqual(registeredUser);
  });

  test('validates required registration fields', async () => {
    const response = await request(app).post('/api/auth/register').send({
      full_name: 'Ada Lovelace',
      email: 'ada@example.com',
      password: '123',
    });
    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.field).toBe('password');
  });
});
