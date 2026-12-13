class CurrencyFormatter {
  /// Formats a numeric amount to KES currency format: e.g. KES 15,503.60
  static String formatKES(double? amount) {
    if (amount == null) return 'KES 0.00';
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final parts = absAmount.toStringAsFixed(2).split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];

    final buffer = StringBuffer();
    for (int i = 0; i < integerPart.length; i++) {
      if (i > 0 && (integerPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(integerPart[i]);
    }

    final formatted = 'KES ${buffer.toString()}.$decimalPart';
    return isNegative ? '-$formatted' : formatted;
  }

  /// Parses input string to double safely
  static double parseDouble(String? text) {
    if (text == null || text.trim().isEmpty) return 0.0;
    final cleanText = text.replaceAll('KES', '').replaceAll(',', '').trim();
    return double.tryParse(cleanText) ?? 0.0;
  }
}
