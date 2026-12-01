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

    test('formatCompactVND formats millions and billions cleanly', () {
      expect(CurrencyFormatter.formatCompactVND(1500000), '1.5Tr');
      expect(CurrencyFormatter.formatCompactVND(2000000000), '2Tỷ');
      expect(CurrencyFormatter.formatCompactVND(500000), '500K');
    });
  });
}
