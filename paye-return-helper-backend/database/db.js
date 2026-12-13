const dns = require('dns');
const path = require('path');

const originalLookup = dns.lookup;
dns.lookup = function (hostname, options, callback) {
  if (typeof options === 'function') {
    callback = options;
    options = {};
  }
  options = typeof options === 'number' ? { family: options } : { ...options };
  if (!options.family) {
    options.family = 4;
  }
  return originalLookup(hostname, options, callback);
};
dns.setDefaultResultOrder('ipv4first');

require('dotenv').config({ path: path.resolve(__dirname, '../.env') });
const { neon } = require('@neondatabase/serverless');
const { encryptReturnFields } = require('../services/encryptionService');

const sql = neon(process.env.DATABASE_URL);

// Drop-in replacement for pg Pool.query()
const pool = {
  async query(text, params = []) {
    const rows = await sql.query(text, params);
    return { rows };
  },
};

async function initializeSchema() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      full_name VARCHAR(150) NOT NULL,
      email VARCHAR(150) UNIQUE NOT NULL,
      password_hash VARCHAR(255) NOT NULL,
      created_at TIMESTAMP DEFAULT NOW()
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS paye_returns (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      full_name TEXT NOT NULL,
      kra_pin TEXT NOT NULL,
      tax_month TEXT NOT NULL,
      email TEXT,
      gross_salary TEXT NOT NULL DEFAULT '0.00',
      nssf TEXT NOT NULL DEFAULT '0.00',
      shif TEXT NOT NULL DEFAULT '0.00',
      housing_levy TEXT NOT NULL DEFAULT '0.00',
      taxable_pay TEXT NOT NULL DEFAULT '0.00',
      tax_before_relief TEXT NOT NULL DEFAULT '0.00',
      personal_relief TEXT NOT NULL DEFAULT '2400.00',
      paye_due TEXT NOT NULL DEFAULT '0.00',
      encrypted_payload TEXT,
      status VARCHAR(20) NOT NULL DEFAULT 'Draft'
        CHECK (status IN ('Draft', 'Submitted')),
      submitted_at TIMESTAMP NULL,
      created_at TIMESTAMP DEFAULT NOW(),
      updated_at TIMESTAMP DEFAULT NOW()
    )
  `);

  await pool.query('ALTER TABLE paye_returns ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES users(id) ON DELETE CASCADE');
  await pool.query('ALTER TABLE paye_returns ADD COLUMN IF NOT EXISTS encrypted_payload TEXT');

  for (const column of ['full_name', 'kra_pin', 'tax_month', 'email']) {
    await pool.query(`ALTER TABLE paye_returns ALTER COLUMN ${column} TYPE TEXT USING ${column}::TEXT`);
  }
  const financialDefaults = {
    gross_salary: '0.00',
    nssf: '0.00',
    shif: '0.00',
    housing_levy: '0.00',
    taxable_pay: '0.00',
    tax_before_relief: '0.00',
    personal_relief: '2400.00',
    paye_due: '0.00',
  };
  for (const [column, defaultValue] of Object.entries(financialDefaults)) {
    await pool.query(`ALTER TABLE paye_returns ALTER COLUMN ${column} DROP DEFAULT`);
    await pool.query(`ALTER TABLE paye_returns ALTER COLUMN ${column} TYPE TEXT USING ${column}::TEXT`);
    await pool.query(`ALTER TABLE paye_returns ALTER COLUMN ${column} SET DEFAULT '${defaultValue}'`);
  }

  const legacyRows = await pool.query('SELECT * FROM paye_returns WHERE encrypted_payload IS NULL OR encrypted_payload = \'\'');
  for (const row of legacyRows.rows) {
    const encrypted = encryptReturnFields(row);
    await pool.query(
      `UPDATE paye_returns SET full_name = $1, kra_pin = $2, tax_month = $3, email = $4,
        gross_salary = $5, nssf = $6, shif = $7, housing_levy = $8, taxable_pay = $9,
        tax_before_relief = $10, personal_relief = $11, paye_due = $12, encrypted_payload = $13
        WHERE id = $14`,
      [
        encrypted.full_name,
        encrypted.kra_pin,
        encrypted.tax_month,
        encrypted.email,
        encrypted.gross_salary,
        encrypted.nssf,
        encrypted.shif,
        encrypted.housing_levy,
        encrypted.taxable_pay,
        encrypted.tax_before_relief,
        encrypted.personal_relief,
        encrypted.paye_due,
        encrypted.encrypted_payload,
        row.id,
      ],
    );
  }
}

module.exports = { pool, initializeSchema };