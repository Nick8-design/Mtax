const { pool } = require('../database/db');
const { encryptReturnFields, decryptReturnFields } = require('../services/encryptionService');

const returnFields = [
  'full_name',
  'kra_pin',
  'tax_month',
  'email',
  'gross_salary',
  'nssf',
  'shif',
  'housing_levy',
  'taxable_pay',
  'tax_before_relief',
  'personal_relief',
  'paye_due',
  'encrypted_payload',
];

async function create(userId, record) {
  const encrypted = encryptReturnFields(record);
  const columns = ['user_id', ...returnFields, 'status'];
  const values = [userId, ...columns.slice(1, -1).map((field) => encrypted[field] ?? null), 'Draft'];
  const placeholders = values.map((_, index) => `$${index + 1}`).join(', ');
  const result = await pool.query(
    `INSERT INTO paye_returns (${columns.join(', ')}) VALUES (${placeholders}) RETURNING *`,
    values,
  );
  return decryptReturnFields(result.rows[0]);
}

async function list(userId, { status, search }) {
  const conditions = [];
  const values = [userId];
  conditions.push('user_id = $1');

  if (status) {
    values.push(status);
    conditions.push(`status = $${values.length}`);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const result = await pool.query(
    `SELECT * FROM paye_returns ${where} ORDER BY updated_at DESC`,
    values,
  );
  const decrypted = result.rows.map(decryptReturnFields);
  if (!search) return decrypted;
  const needle = search.toLocaleLowerCase();
  return decrypted.filter((row) =>
    String(row.full_name || '').toLocaleLowerCase().includes(needle)
    || String(row.kra_pin || '').toLocaleLowerCase().includes(needle));
}

async function getById(id, userId) {
  const result = await pool.query('SELECT * FROM paye_returns WHERE id = $1 AND user_id = $2', [id, userId]);
  return decryptReturnFields(result.rows[0]) || null;
}

async function updateDraft(id, userId, record) {
  const encrypted = encryptReturnFields(record);
  const values = [...returnFields.map((field) => encrypted[field] ?? null), id, userId];
  const assignments = returnFields.map((field, index) => `${field} = $${index + 1}`).join(', ');
  const result = await pool.query(
    `UPDATE paye_returns SET ${assignments}, updated_at = NOW() WHERE id = $${values.length - 1} AND user_id = $${values.length} AND status = 'Draft' RETURNING *`,
    values,
  );
  return decryptReturnFields(result.rows[0]) || null;
}

async function deleteDraft(id, userId) {
  const result = await pool.query(
    "DELETE FROM paye_returns WHERE id = $1 AND user_id = $2 AND status = 'Draft' RETURNING *",
    [id, userId],
  );
  return decryptReturnFields(result.rows[0]) || null;
}

async function submitDraft(id, userId, record) {
  const encrypted = encryptReturnFields(record);
  const values = [...returnFields.map((field) => encrypted[field] ?? null), id, userId];
  const assignments = returnFields.map((field, index) => `${field} = $${index + 1}`).join(', ');
  const result = await pool.query(
    `UPDATE paye_returns SET ${assignments}, status = 'Submitted', submitted_at = NOW(), updated_at = NOW() WHERE id = $${values.length - 1} AND user_id = $${values.length} AND status = 'Draft' RETURNING *`,
    values,
  );
  return decryptReturnFields(result.rows[0]) || null;
}

module.exports = { create, list, getById, updateDraft, deleteDraft, submitDraft };