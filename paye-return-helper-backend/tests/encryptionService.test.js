const {
  encrypt,
  decrypt,
  encryptReturnFields,
  decryptReturnFields,
} = require('../services/encryptionService');

const sampleReturn = {
  full_name: 'Ada Lovelace',
  kra_pin: 'A123456789B',
  tax_month: '2026-11',
  email: 'ada@example.com',
  gross_salary: '30000.00',
  nssf: '1800.00',
  shif: '825.00',
  housing_levy: '450.00',
  taxable_pay: '26925.00',
  tax_before_relief: '3131.25',
  personal_relief: '2400.00',
  paye_due: '731.25',
};

describe('encryptionService', () => {
  test('encrypts and decrypts strings', () => {
    expect(decrypt(encrypt('private taxpayer data'))).toBe('private taxpayer data');
  });

  test('uses a unique IV for every encryption call', () => {
    const first = encrypt('same value');
    const second = encrypt('same value');
    expect(first).not.toBe(second);
    expect(first.split(':')[0]).not.toBe(second.split(':')[0]);
  });

  test('detects ciphertext tampering', () => {
    const ciphertext = encrypt('integrity protected');
    const [iv, authTag, encryptedText] = ciphertext.split(':');
    const alteredTag = `${authTag[0] === 'A' ? 'B' : 'A'}${authTag.slice(1)}`;
    expect(() => decrypt([iv, alteredTag, encryptedText].join(':'))).toThrow(/Unable to decrypt/);
  });

  test('encrypts stored return fields and decrypts them for API use', () => {
    const encrypted = encryptReturnFields(sampleReturn);
    expect(encrypted.full_name).not.toBe(sampleReturn.full_name);
    expect(encrypted.kra_pin).not.toBe(sampleReturn.kra_pin);
    expect(encrypted.email).not.toBe(sampleReturn.email);
    expect(encrypted.gross_salary).not.toBe(sampleReturn.gross_salary);
    expect(encrypted.encrypted_payload).toBeTruthy();
    const decrypted = decryptReturnFields(encrypted);
    expect(decrypted).toMatchObject(sampleReturn);
    expect(decrypted).not.toHaveProperty('encrypted_payload');
  });
});
