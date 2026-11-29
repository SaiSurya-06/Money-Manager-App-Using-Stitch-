import 'package:intl/intl.dart';

/// Immutable, authoritative monetary value object representing Indian Rupee (INR) amounts.
///
/// Guaranteed zero floating-point arithmetic:
/// - Authoritative internal storage is in integer paise (1 INR = 100 paise).
/// - Exact string parsing without float multiplication.
/// - Full Indian numbering format (`₹1,23,456.78`).
class Money implements Comparable<Money> {
  final int paise;

  const Money._(this.paise);

  /// Creates a Money instance from integer paise.
  const Money.fromPaise(int paise) : this._(paise);

  /// Zero amount.
  static const Money zero = Money._(0);

  /// Parses a decimal string (e.g. "123.45", "-50.00", "500") into exact integer paise.
  ///
  /// Throws [FormatException] if the format is malformed or exceeds 2 decimal places.
  factory Money.parse(String input) {
    final cleaned = input.replaceAll('₹', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty) {
      throw const FormatException('Empty money string');
    }

    final isNegative = cleaned.startsWith('-');
    final absString = isNegative ? cleaned.substring(1) : cleaned;

    final parts = absString.split('.');
    if (parts.length > 2) {
      throw FormatException('Invalid money format: $input');
    }

    final wholeStr = parts[0];
    final whole = wholeStr.isEmpty ? 0 : int.parse(wholeStr);

    var fraction = 0;
    if (parts.length == 2) {
      final fracStr = parts[1];
      if (fracStr.length > 2) {
        throw FormatException('Exceeded 2 decimal places (paise precision): $input');
      }
      if (fracStr.length == 1) {
        fraction = int.parse(fracStr) * 10;
      } else if (fracStr.length == 2) {
        fraction = int.parse(fracStr);
      }
    }

    final totalPaise = (whole * 100) + fraction;
    return Money._(isNegative ? -totalPaise : totalPaise);
  }

  /// Tries to parse a decimal string, returns null if invalid.
  static Money? tryParse(String? input) {
    if (input == null) return null;
    try {
      return Money.parse(input);
    } catch (_) {
      return null;
    }
  }

  // Operators
  Money operator +(Money other) => Money._(paise + other.paise);
  Money operator -(Money other) => Money._(paise - other.paise);
  Money operator -() => Money._(-paise);

  /// Multiplies by an integer multiplier.
  Money operator *(int multiplier) => Money._(paise * multiplier);

  /// Explicit integer division of paise.
  Money operator ~/(int divisor) => Money._(paise ~/ divisor);

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money abs() => Money._(paise.abs());

  /// Formatted as Indian numbering string, e.g. "₹1,23,456.78".
  String format({bool includeSymbol = true, bool compact = false}) {
    final absPaise = paise.abs();
    final whole = absPaise ~/ 100;
    final fraction = absPaise % 100;

    final formatter = NumberFormat('#,##,###', 'en_IN');
    final formattedWhole = formatter.format(whole);
    final formattedDecimal = fraction.toString().padLeft(2, '0');

    final sign = isNegative ? '-' : '';
    final symbol = includeSymbol ? '₹' : '';

    return '$sign$symbol$formattedWhole.$formattedDecimal';
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => identical(this, other) || other is Money && paise == other.paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();
}
