import '../data/model/paye_return.dart';

class PayePreviewCalculator {
  /// Calculates live preview of PAYE statutory breakdown based on Kenya PAYE rules.
  static PayeBreakdown calculate(double grossSalary) {
    if (grossSalary <= 0) {
      return const PayeBreakdown(
        grossSalary: 0.0,
        nssf: 0.0,
        shif: 0.0,
        housingLevy: 0.0,
        taxablePay: 0.0,
        taxBeforeRelief: 0.0,
        personalRelief: 0.0,
        payeDue: 0.0,
      );
    }

    // 1. NSSF Deduction (Tier I & II, capped at KES 2,160)
    double nssf = 0.0;
    if (grossSalary > 0) {
      final tier1 = (grossSalary > 7000 ? 7000 : grossSalary) * 0.06;
      final tier2 = grossSalary > 7000
          ? ((grossSalary > 36000 ? 36000 : grossSalary) - 7000) * 0.06
          : 0.0;
      nssf = tier1 + tier2;
      if (nssf > 2160.0) nssf = 2160.0;
    }

    // 2. SHIF (2.75% of Gross, min KES 300 if gross > 0)
    final rawShif = grossSalary * 0.0275;
    final shif = grossSalary > 0 ? (rawShif < 300.0 ? 300.0 : rawShif) : 0.0;

    // 3. Affordable Housing Levy (1.5% of Gross)
    final housingLevy = grossSalary * 0.015;

    // 4. Taxable Pay (Gross minus allowable statutory deductions)
    final allowableDeductions = nssf + shif + housingLevy;
    final taxablePay = grossSalary > allowableDeductions
        ? grossSalary - allowableDeductions
        : 0.0;

    // 5. Tax Before Relief (Gross Tax calculation according to Kenya monthly tax bands)
    double taxBeforeRelief = 0.0;
    double rem = taxablePay;

    // Band 1: Up to KES 24,000 @ 10%
    if (rem > 0) {
      final b1 = rem > 24000 ? 24000.0 : rem;
      taxBeforeRelief += b1 * 0.10;
      rem -= b1;
    }
    // Band 2: Next KES 8,333 (24,001 to 32,333) @ 25%
    if (rem > 0) {
      final b2 = rem > 8333 ? 8333.0 : rem;
      taxBeforeRelief += b2 * 0.25;
      rem -= b2;
    }
    // Band 3: Next KES 467,667 (32,334 to 500,000) @ 30%
    if (rem > 0) {
      final b3 = rem > 467667 ? 467667.0 : rem;
      taxBeforeRelief += b3 * 0.30;
      rem -= b3;
    }
    // Band 4: Next KES 300,000 (500,001 to 800,000) @ 32.5%
    if (rem > 0) {
      final b4 = rem > 300000 ? 300000.0 : rem;
      taxBeforeRelief += b4 * 0.325;
      rem -= b4;
    }
    // Band 5: Above KES 800,000 @ 35%
    if (rem > 0) {
      taxBeforeRelief += rem * 0.35;
    }

    // 6. Personal Relief (KES 2,400 monthly entitlement if gross > 0)
    // Dynamic relief offset: cannot exceed tax before relief
    final personalRelief = taxBeforeRelief > 0
        ? (taxBeforeRelief < 2400.0 ? taxBeforeRelief : 2400.0)
        : 0.0;

    // 7. PAYE Due (Tax Before Relief minus Personal Relief)
    final payeDue = (taxBeforeRelief > personalRelief)
        ? taxBeforeRelief - personalRelief
        : 0.0;

    return PayeBreakdown(
      grossSalary: grossSalary,
      nssf: nssf,
      shif: shif,
      housingLevy: housingLevy,
      taxablePay: taxablePay,
      taxBeforeRelief: taxBeforeRelief,
      personalRelief: personalRelief,
      payeDue: payeDue,
    );
  }
}
