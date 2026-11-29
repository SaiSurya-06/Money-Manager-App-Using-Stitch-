import 'package:intl/intl.dart';

/// Authoritative Currency Formatter for Indian Rupees (INR) using integer minor units (paise).
abstract final class CurrencyFormatter {
  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// Converts integer paise into formatted INR string.
  /// Example: `12345678` -> `₹1,23,456.78`
  static String formatPaise(int paise, {bool showSign = false}) {
    final rupees = paise / 100.0;
    if (showSign && paise > 0) {
      return '+${_inrFormat.format(rupees)}';
    }
    return _inrFormat.format(rupees);
  }

  /// Converts a rupee decimal input into integer minor units (paise).
  /// Example: `100.50` -> `10050`
  static int rupeesToPaise(double rupees) {
    return (rupees * 100).round();
  }

  /// Converts a formatted string or user input into paise.
  static int? parseToPaise(String input) {
    final clean = input.replaceAll('₹', '').replaceAll(',', '').trim();
    final value = double.tryParse(clean);
    if (value == null) return null;
    return rupeesToPaise(value);
  }
}
