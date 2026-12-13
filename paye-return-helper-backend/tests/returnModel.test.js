jest.mock('../database/db', () => ({
  pool: { query: jest.fn() },
}));

const { pool } = require('../database/db');
const returnModel = require('../models/returnModel');
const { encryptReturnFields } = require('../services/encryptionService');

describe('returnModel.create', () => {
  beforeEach(() => jest.clearAllMocks());

  test('inserts one value for every column', async () => {
    const record = {
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
      email: null,
      gross_salary: '30000.00',
      nssf: '1800.00',
      shif: '825.00',
      housing_levy: '450.00',
      taxable_pay: '26925.00',
      tax_before_relief: '3131.25',
      personal_relief: '2400.00',
      paye_due: '731.25',
      status: 'Draft',
    };
    const encryptedRecord = encryptReturnFields(record);
    pool.query.mockResolvedValue({ rows: [{ id: '98b6f318-1056-4e16-9bd1-e6d86a740006', user_id: '36a449c4-0885-489d-ae20-5ba143fc9e23', ...encryptedRecord }] });

    const returned = await returnModel.create('36a449c4-0885-489d-ae20-5ba143fc9e23', record);

    const [query, values] = pool.query.mock.calls[0];
    expect(query).toContain('INSERT INTO paye_returns');
    expect(query.match(/\$\d+/g)).toHaveLength(15);
    expect(values).toHaveLength(15);
    expect(values.at(-1)).toBe('Draft');
    expect(values[0]).toBe('36a449c4-0885-489d-ae20-5ba143fc9e23');
    expect(values[1]).not.toBe(record.full_name);
    expect(values[2]).not.toBe(record.kra_pin);
    expect(values[5]).not.toBe(record.gross_salary);
    expect(values[13]).toBeTruthy();
    expect(returned).toMatchObject(record);
  });
});

describe('returnModel.list', () => {
  beforeEach(() => jest.clearAllMocks());

  test('scopes database reads by owner and searches decrypted names in memory', async () => {
    const userId = '36a449c4-0885-489d-ae20-5ba143fc9e23';
    const encryptedAda = encryptReturnFields({
      full_name: 'Ada Lovelace',
      kra_pin: 'A123456789B',
      tax_month: '2026-11',
      email: null,
      gross_salary: '30000.00',
      status: 'Draft',
    });
    const encryptedGrace = encryptReturnFields({
      full_name: 'Grace Hopper',
      kra_pin: 'P987654321A',
      tax_month: '2026-11',
      email: null,
      gross_salary: '40000.00',
      status: 'Draft',
    });
    pool.query.mockResolvedValue({ rows: [encryptedAda, encryptedGrace] });

    const results = await returnModel.list(userId, { status: 'Draft', search: 'ada' });

    const [query, values] = pool.query.mock.calls[0];
    expect(query).toContain('user_id = $1');
    expect(query).toContain('status = $2');
    expect(query).not.toContain('ILIKE');
    expect(values).toEqual([userId, 'Draft']);
    expect(results).toHaveLength(1);
    expect(results[0].full_name).toBe('Ada Lovelace');
  });
});