import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter.formatVND', () {
    test('formats zero, null, integers, rounded decimals, and negative amounts', () {
      expect(CurrencyFormatter.formatVND(0), '0 ₫');
      expect(CurrencyFormatter.formatVND(null), '0 ₫');
      expect(CurrencyFormatter.formatVND(200000), '200.000 ₫');
      expect(CurrencyFormatter.formatVND(1500000), '1.500.000 ₫');
      expect(CurrencyFormatter.formatVND(12500000.6), '12.500.001 ₫');
      expect(CurrencyFormatter.formatVND(-500000), '-500.000 ₫');
    });

    test('handles NaN and Infinity safely without throwing UnsupportedError', () {
      expect(CurrencyFormatter.formatVND(double.nan), '0 ₫');
      expect(CurrencyFormatter.formatVND(double.infinity), '0 ₫');
      expect(CurrencyFormatter.formatVND(double.negativeInfinity), '0 ₫');
      expect(CurrencyFormatter.formatNumber(double.nan), '0');
      expect(CurrencyFormatter.formatNumber(double.infinity), '0');
      expect(CurrencyFormatter.formatNumber(double.negativeInfinity), '0');
      expect(CurrencyFormatter.formatCompactVND(double.nan), '0 ₫');
      expect(CurrencyFormatter.formatCompactVND(double.infinity), '0 ₫');
      expect(
        CurrencyFormatter.formatCompactVND(double.negativeInfinity),
        '0 ₫',
      );
    });

    test('formatCompactVND formats millions and billions cleanly', () {
      expect(CurrencyFormatter.formatCompactVND(1500000), '1.5Tr');
      expect(CurrencyFormatter.formatCompactVND(2000000000), '2Tỷ');
      expect(CurrencyFormatter.formatCompactVND(500000), '500K');
    });
  });
}
