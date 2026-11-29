import 'package:flutter_test/flutter_test.dart';
import 'package:money_manager/core/currency/currency_formatter.dart';

void main() {
  group('CurrencyFormatter (INR Paise Precision)', () {
    test('formats positive paise to Indian Rupee string with correct grouping',
        () {
      expect(CurrencyFormatter.formatPaise(12345678), '₹1,23,456.78');
      expect(CurrencyFormatter.formatPaise(10050), '₹100.50');
      expect(CurrencyFormatter.formatPaise(100), '₹1.00');
      expect(CurrencyFormatter.formatPaise(0), '₹0.00');
    });

    test('formats with positive sign prefix when requested', () {
      expect(CurrencyFormatter.formatPaise(50000, showSign: true), '+₹500.00');
      expect(CurrencyFormatter.formatPaise(0, showSign: true), '₹0.00');
    });

    test('formats negative paise correctly', () {
      expect(CurrencyFormatter.formatPaise(-25000), '-₹250.00');
      expect(CurrencyFormatter.formatPaise(-12345678), '-₹1,23,456.78');
    });

    test('converts decimal rupees to paise without floating-point drift', () {
      expect(CurrencyFormatter.rupeesToPaise(100.50), 10050);
      expect(CurrencyFormatter.rupeesToPaise(0.99), 99);
      expect(CurrencyFormatter.rupeesToPaise(1234.56), 123456);
    });

    test('parses rupee strings to integer paise', () {
      expect(CurrencyFormatter.parseToPaise('₹1,234.50'), 123450);
      expect(CurrencyFormatter.parseToPaise('500'), 50000);
      expect(CurrencyFormatter.parseToPaise('invalid'), isNull);
    });
  });
}
