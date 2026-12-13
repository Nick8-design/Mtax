const Decimal = require('decimal.js');

module.exports = Object.freeze({
  rounding: Decimal.ROUND_HALF_UP,
  decimalPlaces: 2,
  nssf: Object.freeze({
    rate: '0.06',
    cap: '4320.00',
  }),
  shif: Object.freeze({
    rate: '0.0275',
    minimum: '300.00',
  }),
  housingLevy: Object.freeze({
    rate: '0.015',
  }),
  taxBands: Object.freeze([
    Object.freeze({ width: '24000.00', rate: '0.10' }),
    Object.freeze({ width: '8333.00', rate: '0.25' }),
    Object.freeze({ width: '467667.00', rate: '0.30' }),
    Object.freeze({ width: '300000.00', rate: '0.325' }),
    Object.freeze({ width: null, rate: '0.35' }),
  ]),
  personalRelief: '2400.00',
});


