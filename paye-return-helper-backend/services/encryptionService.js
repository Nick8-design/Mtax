const crypto = require('node:crypto');

const testKey = '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';
const returnStringFields = ['full_name', 'kra_pin', 'email', 'tax_month'];
const financialFields = [
  'gross_salary',
  'nssf',
  'shif',
  'housing_levy',
  'taxable_pay',
  'tax_before_relief',
  'personal_relief',
  'paye_due',
];

function getKey() {
  const configuredKey = process.env.ENCRYPTION_KEY;
  const key = configuredKey || (process.env.NODE_ENV === 'test' ? testKey : null);
  if (!key || !/^[0-9a-fA-F]{64}$/.test(key)) {
    throw new Error('ENCRYPTION_KEY must be configured as exactly 64 hexadecimal characters (32 bytes)');
  }
  return Buffer.from(key, 'hex');
}

function encrypt(plaintext) {
  if (plaintext === null || plaintext === undefined) return null;
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', getKey(), iv);
  const ciphertext = Buffer.concat([cipher.update(String(plaintext), 'utf8'), cipher.final()]);
  return [iv, cipher.getAuthTag(), ciphertext].map((part) => part.toString('base64')).join(':');
}

function decrypt(value) {
  if (value === null || value === undefined) return null;
  const [encodedIv, encodedTag, encodedCiphertext, ...extra] = String(value).split(':');
  if (!encodedIv || !encodedTag || !encodedCiphertext || extra.length) {
    throw new Error('Encrypted value has an invalid format');
  }

  try {
    const decipher = crypto.createDecipheriv('aes-256-gcm', getKey(), Buffer.from(encodedIv, 'base64'));
    decipher.setAuthTag(Buffer.from(encodedTag, 'base64'));
    return Buffer.concat([
      decipher.update(Buffer.from(encodedCiphertext, 'base64')),
      decipher.final(),
    ]).toString('utf8');
  } catch {
    throw new Error('Unable to decrypt data; verify ENCRYPTION_KEY and ciphertext integrity');
  }
}

function isEncrypted(value) {
  return typeof value === 'string' && /^[A-Za-z0-9+/]+=*:[A-Za-z0-9+/]+=*:[A-Za-z0-9+/]+=*$/.test(value);
}

function encryptReturnFields(record) {
  const encrypted = { ...record };
  for (const field of returnStringFields) {
    if (encrypted[field] !== null && encrypted[field] !== undefined && !isEncrypted(encrypted[field])) {
      encrypted[field] = encrypt(encrypted[field]);
    }
  }

  const payload = {};
  for (const field of financialFields) {
    const value = encrypted[field];
    payload[field] = value === null || value === undefined
      ? null
      : (isEncrypted(value) ? decrypt(value) : String(value));
    if (value !== null && value !== undefined && !isEncrypted(value)) {
      encrypted[field] = encrypt(String(value));
    }
  }
  encrypted.encrypted_payload = encrypt(JSON.stringify(payload));
  return encrypted;
}

function decryptReturnFields(row) {
  if (!row) return row;
  const decrypted = { ...row };
  for (const field of returnStringFields) {
    if (isEncrypted(decrypted[field])) decrypted[field] = decrypt(decrypted[field]);
  }
  if (decrypted.encrypted_payload) {
    const payload = JSON.parse(decrypt(decrypted.encrypted_payload));
    for (const field of financialFields) {
      if (payload[field] !== null && payload[field] !== undefined) decrypted[field] = payload[field];
    }
  } else {
    for (const field of financialFields) {
      if (isEncrypted(decrypted[field])) decrypted[field] = decrypt(decrypted[field]);
    }
  }
  delete decrypted.encrypted_payload;
  return decrypted;
}

module.exports = {
  encrypt,
  decrypt,
  encryptReturnFields,
  decryptReturnFields,
  isEncrypted,
  assertEncryptionKey: getKey,
};
