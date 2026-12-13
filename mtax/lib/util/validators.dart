import 'package:email_validator/email_validator.dart';

class Validators {
  /// KRA PIN regex pattern: Starts with 'A' or 'P', followed by 9 digits, ending with a letter.
  static final RegExp kraPinRegex = RegExp(r'^[AP]\d{9}[A-Z]$');

  /// Validates Taxpayer Name (must not be empty, min 2 chars)
  static String? validateTaxpayerName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Taxpayer name is required';
    }
    if (value.trim().length < 2) {
      return 'Taxpayer name must be at least 2 characters';
    }
    return null;
  }

  /// Validates KRA PIN with inline user-friendly error message
  static String? validateKraPin(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'KRA PIN is required';
    }
    final cleanPin = value.trim().toUpperCase();
    if (!kraPinRegex.hasMatch(cleanPin)) {
      return 'Invalid KRA PIN. Must start with A or P, followed by 9 digits and 1 letter (e.g., A123456789B)';
    }
    return null;
  }

  /// Validates Month selection
  static String? validateMonth(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Return month is required';
    }
    return null;
  }

  /// Validates optional Email
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Email is optional
    }
    if (!EmailValidator.validate(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Validates Monthly Gross Salary
  static String? validateSalary(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Gross salary is required';
    }
    final cleaned = value.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    if (parsed == null) {
      return 'Please enter a valid number';
    }
    if (parsed <= 0) {
      return 'Gross salary must be greater than 0';
    }
    return null;
  }
}
