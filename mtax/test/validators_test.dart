import 'package:flutter_test/flutter_test.dart';
import 'package:mtax/util/paye_preview_calculator.dart';
import 'package:mtax/util/validators.dart';

void main() {
  group('KRA PIN Validation Tests', () {
    test('Valid KRA PIN starting with A and 9 digits ending with letter', () {
      expect(Validators.validateKraPin('A123456789B'), isNull);
      expect(Validators.validateKraPin('a123456789b'), isNull);
    });

    test('Valid KRA PIN starting with P and 9 digits ending with letter', () {
      expect(Validators.validateKraPin('P987654321Z'), isNull);
      expect(Validators.validateKraPin('p987654321z'), isNull);
    });

    test('Invalid KRA PINs', () {
      // Wrong prefix
      expect(Validators.validateKraPin('B123456789C'), isNotNull);
      // Not enough digits
      expect(Validators.validateKraPin('A12345678B'), isNotNull);
      // Ends with a digit instead of letter
      expect(Validators.validateKraPin('A1234567890'), isNotNull);
      // Empty string
      expect(Validators.validateKraPin(''), isNotNull);
    });
  });

  group('Taxpayer Details Validation Tests', () {
    test('Taxpayer Name Validation', () {
      expect(Validators.validateTaxpayerName('John Doe'), isNull);
      expect(Validators.validateTaxpayerName(''), isNotNull);
      expect(Validators.validateTaxpayerName('A'), isNotNull);
    });

    test('Gross Salary Validation', () {
      expect(Validators.validateSalary('50000'), isNull);
      expect(Validators.validateSalary('150,000.50'), isNull);
      expect(Validators.validateSalary('0'), isNotNull);
      expect(Validators.validateSalary('-1000'), isNotNull);
      expect(Validators.validateSalary('abc'), isNotNull);
    });

    test('Optional Email Validation', () {
      expect(Validators.validateEmail(''), isNull);
      expect(Validators.validateEmail(null), isNull);
      expect(Validators.validateEmail('user@domain.com'), isNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
    });
  });

  group('Local PAYE Preview Calculator Tests', () {
    test('Zero gross salary returns zero deductions and PAYE', () {
      final breakdown = PayePreviewCalculator.calculate(0);
      expect(breakdown.grossSalary, 0.0);
      expect(breakdown.payeDue, 0.0);
    });

    test('Salary KES 50,000 calculates positive statutory deductions and PAYE', () {
      final breakdown = PayePreviewCalculator.calculate(50000);
      expect(breakdown.grossSalary, 50000.0);
      expect(breakdown.nssf, greaterThan(0));
      expect(breakdown.shif, greaterThan(0));
      expect(breakdown.housingLevy, 50000 * 0.015);
      expect(breakdown.taxablePay, lessThan(50000));
      expect(breakdown.payeDue, greaterThan(0));
    });
  });
}
