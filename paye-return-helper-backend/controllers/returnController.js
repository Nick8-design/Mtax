const returnModel = require('../models/returnModel');
const { calculatePaye } = require('../services/payeCalculator');
const { sendSubmissionReceipt } = require('../services/emailService');
const cacheService = require('../services/cacheService');
const {
  validationError,
  validateKraPin,
  validateSalary,
  validateTaxMonth,
  validateReturnBody,
} = require('../middleware/validate');

const editableFields = ['full_name', 'kra_pin', 'tax_month', 'email', 'gross_salary'];

function fail(status, code, message) {
  const error = new Error(message);
  error.status = status;
  error.code = code;
  return error;
}

function returnData(record, salary) {
  return { ...record, ...calculatePaye(salary) };
}

function validateSubmission(record) {
  if (!record.full_name) throw validationError('full_name is required to submit', 'full_name');
  validateKraPin(record.kra_pin, { required: true });
  validateTaxMonth(record.tax_month, { required: true });
  validateSalary(record.gross_salary, { required: true, mustBePositive: true });
}

async function list(req, res) {
  const query = { status: req.query.status || '', search: req.query.search || '' };
  const cacheKey = `${req.user.id}:list:${JSON.stringify(query)}`;
  const cached = cacheService.get(cacheKey);
  if (cached !== undefined) return res.json({ success: true, data: cached });
  const records = await returnModel.list(req.user.id, query);
  cacheService.set(cacheKey, records);
  res.json({ success: true, data: records });
}

async function get(req, res) {
  const cacheKey = `${req.user.id}:return:${req.params.id}`;
  const cached = cacheService.get(cacheKey);
  if (cached !== undefined) return res.json({ success: true, data: cached });
  const record = await returnModel.getById(req.params.id, req.user.id);
  if (!record) throw fail(404, 'NOT_FOUND', 'PAYE return not found');
  cacheService.set(cacheKey, record);
  res.json({ success: true, data: record });
}

async function create(req, res) {
  validateReturnBody(req.body, { required: true });
  const salary = req.body.gross_salary ?? '0.00';
  const record = await returnModel.create(req.user.id, {
    ...returnData({}, salary),
    full_name: req.body.full_name.trim(),
    kra_pin: req.body.kra_pin,
    tax_month: req.body.tax_month,
    email: req.body.email || null,
    status: 'Draft',
  });
  cacheService.invalidateUser(req.user.id);
  res.status(201).json({ success: true, data: record });
}

async function update(req, res) {
  const current = await returnModel.getById(req.params.id, req.user.id);
  if (!current) throw fail(404, 'NOT_FOUND', 'PAYE return not found');
  if (current.status === 'Submitted') {
    throw fail(409, 'CONFLICT', 'Submitted PAYE returns cannot be edited');
  }

  const changes = Object.fromEntries(
    Object.entries(req.body).filter(([field]) => editableFields.includes(field)),
  );
  const merged = { ...current, ...changes };
  validateReturnBody(merged, { required: true });
  const updated = await returnModel.updateDraft(
    req.params.id,
    req.user.id,
    {
      ...returnData(merged, merged.gross_salary ?? '0.00'),
      full_name: merged.full_name.trim(),
      kra_pin: merged.kra_pin,
      tax_month: merged.tax_month,
      email: merged.email || null,
    },
  );
  if (!updated) throw fail(409, 'CONFLICT', 'PAYE return is no longer a draft');
  cacheService.invalidateUser(req.user.id);
  res.json({ success: true, data: updated });
}

async function remove(req, res) {
  const record = await returnModel.deleteDraft(req.params.id, req.user.id);
  if (record) {
    cacheService.invalidateUser(req.user.id);
    return res.json({ success: true, data: record });
  }

  const existing = await returnModel.getById(req.params.id, req.user.id);
  if (!existing) throw fail(404, 'NOT_FOUND', 'PAYE return not found');
  throw fail(409, 'CONFLICT', 'Submitted PAYE returns cannot be deleted');
}

async function submit(req, res) {
  const current = await returnModel.getById(req.params.id, req.user.id);
  if (!current) throw fail(404, 'NOT_FOUND', 'PAYE return not found');
  if (current.status === 'Submitted') {
    throw fail(409, 'CONFLICT', 'PAYE return has already been submitted');
  }
  validateSubmission(current);

  const submitted = await returnModel.submitDraft(
    req.params.id,
    req.user.id,
    returnData(current, current.gross_salary),
  );
  if (!submitted) throw fail(409, 'CONFLICT', 'PAYE return is no longer a draft');
  cacheService.invalidateUser(req.user.id);

  if (submitted.email && process.env.RESEND_API_KEY) {
    void sendSubmissionReceipt(submitted).catch((error) => {
      console.error('Unable to send PAYE submission receipt:', error.message);
    });
  }

  res.json({ success: true, data: submitted });
}

module.exports = { list, get, create, update, remove, submit };