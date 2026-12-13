const Decimal = require('decimal.js');

const KRA_PIN_PATTERN = /^[AP]\d{9}[A-Z]$/;
const ALLOWED_STATUSES = ['Draft', 'Submitted'];
const MAX_SALARY = new Decimal('9999999999.99');

function validationError(message, field) {
  const error = new Error(message);
  error.status = 400;
  error.code = 'VALIDATION_ERROR';
  error.field = field;
  return error;
}

function validateKraPin(pin, { required = false } = {}) {
  if (pin === undefined || pin === null || pin === '') {
    if (required) throw validationError('KRA PIN is required', 'kra_pin');
    return;
  }
  if (typeof pin !== 'string' || !KRA_PIN_PATTERN.test(pin)) {
    throw validationError('KRA PIN must match the format A123456789B', 'kra_pin');
  }
}

function validateSalary(salary, { required = false, mustBePositive = false } = {}) {
  if (salary === undefined || salary === null || salary === '') {
    if (required) throw validationError('gross_salary is required', 'gross_salary');
    return;
  }
  if (typeof salary !== 'number' && typeof salary !== 'string') {
    throw validationError('gross_salary must be a non-negative decimal amount', 'gross_salary');
  }

  let amount;
  try {
    if (!/^\d+(\.\d{1,2})?$/.test(String(salary))) throw new Error('invalid format');
    amount = new Decimal(salary);
  } catch {
    throw validationError('gross_salary must be a non-negative decimal amount with at most two decimal places', 'gross_salary');
  }
  if (!amount.isFinite() || amount.isNegative() || amount.greaterThan(MAX_SALARY)) {
    throw validationError('gross_salary is outside the supported range', 'gross_salary');
  }
  if (mustBePositive && amount.isZero()) {
    throw validationError('gross_salary must be greater than zero to submit', 'gross_salary');
  }
}

function validateTaxMonth(month, { required = false } = {}) {
  if (month === undefined || month === null || month === '') {
    if (required) throw validationError('tax_month is required', 'tax_month');
    return;
  }
  if (typeof month !== 'string' || !/^\d{4}-(0[1-9]|1[0-2])$/.test(month)) {
    throw validationError('tax_month must be a valid month in YYYY-MM format', 'tax_month');
  }
}

function validateStatus(status) {
  if (status !== undefined && !ALLOWED_STATUSES.includes(status)) {
    throw validationError('status must be Draft or Submitted', 'status');
  }
}

function validateEmail(email) {
  if (email === undefined || email === null || email === '') return;
  if (typeof email !== 'string' || email.length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw validationError('email must be a valid email address of at most 150 characters', 'email');
  }
}

function validateName(name, { required = false } = {}) {
  if (name === undefined || name === null || name === '') {
    if (required) throw validationError('full_name is required', 'full_name');
    return;
  }
  if (typeof name !== 'string' || !name.trim() || name.length > 150) {
    throw validationError('full_name must be a non-empty string of at most 150 characters', 'full_name');
  }
}

function validateReturnBody(body, { required = false } = {}) {
  validateName(body.full_name, { required });
  validateKraPin(body.kra_pin, { required });
  validateTaxMonth(body.tax_month, { required });
  validateEmail(body.email);
  validateSalary(body.gross_salary, { required: required && body.gross_salary !== undefined });
}

function validateCalculateBody(req, res, next) {
  try {
    validateSalary(req.body?.gross_salary, { required: true });
    next();
  } catch (error) {
    next(error);
  }
}

function validateListQuery(req, res, next) {
  try {
    validateStatus(req.query.status);
    next();
  } catch (error) {
    next(error);
  }
}

module.exports = {
  validationError,
  validateKraPin,
  validateSalary,
  validateTaxMonth,
  validateStatus,
  validateReturnBody,
  validateCalculateBody,
  validateListQuery,
};