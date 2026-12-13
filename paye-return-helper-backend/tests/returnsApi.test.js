jest.mock('../models/returnModel');
jest.mock('../services/emailService', () => ({
  sendSubmissionReceipt: jest.fn().mockResolvedValue({}),
  sendWelcomeEmail: jest.fn().mockResolvedValue({}),
}));

const jwt = require('jsonwebtoken');
process.env.JWT_SECRET = 'test-jwt-secret-that-is-at-least-32-characters';
const request = require('supertest');
const returnModel = require('../models/returnModel');
const { app } = require('../server');
const { encryptReturnFields, decryptReturnFields } = require('../services/encryptionService');
const cacheService = require('../services/cacheService');

const userA = { id: '36a449c4-0885-489d-ae20-5ba143fc9e23', email: 'ada@example.com', full_name: 'Ada Lovelace' };
const tokenA = jwt.sign({ email: userA.email, full_name: userA.full_name }, process.env.JWT_SECRET, { subject: userA.id });
const userB = { id: 'b116e77c-c1e8-496a-90f4-032a720324d3', email: 'grace@example.com', full_name: 'Grace Hopper' };
const tokenB = jwt.sign({ email: userB.email, full_name: userB.full_name }, process.env.JWT_SECRET, { subject: userB.id });
const draft = {
  id: '98b6f318-1056-4e16-9bd1-e6d86a740006',
  full_name: 'Ada Lovelace',
  kra_pin: 'A123456789B',
  tax_month: '2026-11',
  email: null,
  gross_salary: '30000.00',
  status: 'Draft',
};

beforeEach(() => {
  jest.clearAllMocks();
  cacheService.clear();
  returnModel.getById.mockImplementation(async (id, userId) => userId === userA.id ? draft : null);
});

describe('PAYE returns API', () => {
  test('creates a calculated Draft return', async () => {
    returnModel.create.mockImplementation(async (userId, record) => ({ id: draft.id, user_id: userId, ...record }));

    const response = await request(app).post('/api/returns').send({
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
      gross_salary: '30000.00',
    }).set('Authorization', `Bearer ${tokenA}`);

    expect(response.status).toBe(201);
    expect(response.body.data.status).toBe('Draft');
    expect(response.body.data.paye_due).toBe('731.25');
    expect(returnModel.create).toHaveBeenCalledWith(userA.id, expect.objectContaining({ nssf: '1800.00' }));
  });

  test('allows a zero-salary draft and recalculates a draft update', async () => {
    returnModel.create.mockImplementation(async (userId, record) => ({ id: draft.id, user_id: userId, ...record }));
    const created = await request(app).post('/api/returns').send({
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
    }).set('Authorization', `Bearer ${tokenA}`);
    expect(created.status).toBe(201);
    expect(created.body.data.gross_salary).toBe('0.00');

    returnModel.updateDraft.mockImplementation(async (id, userId, record) => ({ id, user_id: userId, ...record, status: 'Draft' }));
    const updated = await request(app).put(`/api/returns/${draft.id}`).send({ gross_salary: '30000.00' })
      .set('Authorization', `Bearer ${tokenA}`);
    expect(updated.status).toBe(200);
    expect(updated.body.data.paye_due).toBe('731.25');
  });

  test('submits a valid draft and rejects further edits', async () => {
    returnModel.submitDraft.mockImplementation(async (id, userId, record) => ({
      id,
      user_id: userId,
      ...record,
      status: 'Submitted',
      submitted_at: '2026-12-12T10:00:00.000Z',
    }));

    const submitted = await request(app).post(`/api/returns/${draft.id}/submit`)
      .set('Authorization', `Bearer ${tokenA}`);
    expect(submitted.status).toBe(200);
    expect(submitted.body.data.status).toBe('Submitted');

    returnModel.getById.mockResolvedValue({ ...draft, status: 'Submitted' });
    const updated = await request(app).put(`/api/returns/${draft.id}`).send({ gross_salary: '40000.00' })
      .set('Authorization', `Bearer ${tokenA}`);
    expect(updated.status).toBe(409);
  });

  test('rejects invalid KRA PIN with the documented validation shape', async () => {
    const response = await request(app).post('/api/returns').send({
      full_name: 'Ada Lovelace',
      kra_pin: 'INVALID',
      tax_month: '2026-11',
    }).set('Authorization', `Bearer ${tokenA}`);

    expect(response.status).toBe(400);
    expect(response.body).toEqual({
      success: false,
      error: {
        code: 'VALIDATION_ERROR',
        message: 'KRA PIN must match the format A123456789B',
        field: 'kra_pin',
      },
    });
    expect(returnModel.create).not.toHaveBeenCalled();
  });

  test('calculates without saving and reports a health status', async () => {
    const calculation = await request(app).post('/api/paye/calculate').send({ gross_salary: '20000.00' });
    expect(calculation.status).toBe(200);
    expect(calculation.body.data.paye_due).toBe('0.00');
    const health = await request(app).get('/api/health');
    expect(health.body).toEqual({ status: 'ok' });
  });

  test('rejects unauthenticated return access', async () => {
    const response = await request(app).get('/api/returns');
    expect(response.status).toBe(401);
    expect(returnModel.list).not.toHaveBeenCalled();
  });

  test('caches return lists per user and invalidates after writes', async () => {
    returnModel.list.mockResolvedValue([]);
    await request(app).get('/api/returns').set('Authorization', `Bearer ${tokenA}`);
    await request(app).get('/api/returns').set('Authorization', `Bearer ${tokenA}`);
    expect(returnModel.list).toHaveBeenCalledTimes(1);

    returnModel.create.mockImplementation(async (userId, record) => ({ id: draft.id, user_id: userId, ...record }));
    await request(app).post('/api/returns').send({
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
    }).set('Authorization', `Bearer ${tokenA}`);
    await request(app).get('/api/returns').set('Authorization', `Bearer ${tokenA}`);
    expect(returnModel.list).toHaveBeenCalledTimes(2);
  });

  test('scopes return reads, updates, and deletes to the authenticated user', async () => {
    const otherReturnId = 'c65c8a47-2f66-45a1-8c4c-265d25a59618';
    returnModel.getById.mockImplementation(async (id, userId) =>
      userId === userB.id ? { ...draft, id, user_id: userB.id } : null);
    returnModel.deleteDraft.mockResolvedValue(null);

    const ownerRead = await request(app).get(`/api/returns/${otherReturnId}`).set('Authorization', `Bearer ${tokenB}`);
    const read = await request(app).get(`/api/returns/${otherReturnId}`).set('Authorization', `Bearer ${tokenA}`);
    const update = await request(app).put(`/api/returns/${otherReturnId}`).send({ gross_salary: '40000.00' })
      .set('Authorization', `Bearer ${tokenA}`);
    const remove = await request(app).delete(`/api/returns/${otherReturnId}`).set('Authorization', `Bearer ${tokenA}`);

    expect(ownerRead.status).toBe(200);
    expect(read.status).toBe(404);
    expect(update.status).toBe(404);
    expect(remove.status).toBe(404);
    expect(returnModel.getById).toHaveBeenCalledWith(otherReturnId, userA.id);
    expect(returnModel.getById).toHaveBeenCalledWith(otherReturnId, userB.id);
    expect(returnModel.updateDraft).not.toHaveBeenCalled();
    expect(returnModel.deleteDraft).toHaveBeenCalledWith(otherReturnId, userA.id);
  });

  test('returns encrypted database fields as decrypted API values', async () => {
    const encryptedRow = encryptReturnFields({ ...draft, encrypted_payload: undefined });
    returnModel.getById.mockResolvedValue(decryptReturnFields(encryptedRow));

    const response = await request(app).get(`/api/returns/${draft.id}`).set('Authorization', `Bearer ${tokenA}`);

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
      gross_salary: '30000.00',
    });
    expect(response.body.data).not.toHaveProperty('encrypted_payload');
  });
});