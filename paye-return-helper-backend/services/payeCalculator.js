const Decimal = require('decimal.js');
const taxRules = require('../config/taxRules');

const money = (value) => value.toDecimalPlaces(taxRules.decimalPlaces, taxRules.rounding);
const serializeMoney = (value) => money(value).toFixed(taxRules.decimalPlaces);

function calculateTax(taxablePay) {
  let remainingPay = new Decimal(taxablePay);
  let taxBeforeRelief = new Decimal(0);

  for (const band of taxRules.taxBands) {
    if (remainingPay.isZero()) break;

    const bandPay = band.width === null
      ? remainingPay
      : Decimal.min(remainingPay, new Decimal(band.width));
    taxBeforeRelief = taxBeforeRelief.plus(bandPay.mul(band.rate));
    remainingPay = remainingPay.minus(bandPay);
  }

  return money(taxBeforeRelief);
}

function calculatePaye(grossSalary) {
  let gross;

  try {
    gross = new Decimal(grossSalary);
  } catch {
    throw new TypeError('gross_salary must be a valid decimal amount');
  }

  if (!gross.isFinite() || gross.isNegative()) {
    throw new RangeError('gross_salary must be a finite amount greater than or equal to zero');
  }

  const nssf = Decimal.min(
    money(gross.mul(taxRules.nssf.rate)),
    new Decimal(taxRules.nssf.cap),
  );
  const shif = Decimal.max(
    money(gross.mul(taxRules.shif.rate)),
    new Decimal(taxRules.shif.minimum),
  );
  const housingLevy = money(gross.mul(taxRules.housingLevy.rate));
  const taxablePay = Decimal.max(
    money(gross.minus(nssf).minus(shif).minus(housingLevy)),
    new Decimal(0),
  );

  const taxBeforeRelief = calculateTax(taxablePay);
  const personalRelief = new Decimal(taxRules.personalRelief);
  const payeDue = money(Decimal.max(taxBeforeRelief.minus(personalRelief), new Decimal(0)));

  return {
    gross_salary: serializeMoney(gross),
    nssf: serializeMoney(nssf),
    shif: serializeMoney(shif),
    housing_levy: serializeMoney(housingLevy),
    taxable_pay: serializeMoney(taxablePay),
    tax_before_relief: serializeMoney(taxBeforeRelief),
    personal_relief: serializeMoney(personalRelief),
    paye_due: serializeMoney(payeDue),
  };
}

module.exports = { calculatePaye, calculateTax };