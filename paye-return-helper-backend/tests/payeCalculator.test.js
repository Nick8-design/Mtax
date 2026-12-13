const { calculatePaye, calculateTax } = require('../services/payeCalculator');

describe('calculatePaye', () => {
  test.each([
    ['20000.00', '1200.00', '550.00', '300.00', '17950.00', '1795.00', '0.00'],
    ['30000.00', '1800.00', '825.00', '450.00', '26925.00', '3131.25', '731.25'],
    ['85000.00', '4320.00', '2337.50', '1275.00', '77067.50', '17903.60', '15503.60'],
    ['1000000.00', '4320.00', '27500.00', '15000.00', '953180.00', '295896.35', '293496.35'],
  ])(
    'calculates gross salary %s exactly to cents',
    (gross, nssf, shif, levy, taxable, tax, paye) => {
      expect(calculatePaye(gross)).toEqual({
        gross_salary: gross,
        nssf,
        shif,
        housing_levy: levy,
        taxable_pay: taxable,
        tax_before_relief: tax,
        personal_relief: '2400.00',
        paye_due: paye,
      });
    },
  );

  test.each([
    ['23999.99', '2400.00'],
    ['24000.00', '2400.00'],
    ['24000.01', '2400.00'],
    ['32333.00', '4483.25'],
    ['500000.00', '144783.35'],
    ['800000.00', '242283.35'],
  ])('handles band boundary taxable pay %s', (salary, expectedTax) => {
    expect(calculateTax(salary).toFixed(2)).toBe(expectedTax);
  });

  test('applies the SHIF minimum and never returns negative taxable pay or PAYE', () => {
    expect(calculatePaye('0').shif).toBe('300.00');
    expect(calculatePaye('0').taxable_pay).toBe('0.00');
    expect(calculatePaye('0').paye_due).toBe('0.00');
  });

  test('rejects invalid and negative salaries', () => {
    expect(() => calculatePaye('not-money')).toThrow(TypeError);
    expect(() => calculatePaye('-1.00')).toThrow(RangeError);
  });
});