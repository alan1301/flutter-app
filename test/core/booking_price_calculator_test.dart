import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/utils/booking_price_calculator.dart';

void main() {
  group('BookingPriceCalculator.calculateNights', () {
    test('calculates multi-night difference accurately', () {
      expect(
        BookingPriceCalculator.calculateNights(
          checkIn: '2026-10-10',
          checkOut: '2026-10-13',
        ),
        3,
      );
    });

    test('clamps same-day, reversed, or invalid dates to minimum 1 night', () {
      expect(
        BookingPriceCalculator.calculateNights(
          checkIn: '2026-10-10',
          checkOut: '2026-10-10',
        ),
        1,
      );
      expect(
        BookingPriceCalculator.calculateNights(
          checkIn: '2026-10-15',
          checkOut: '2026-10-10',
        ),
        1,
      );
      expect(
        BookingPriceCalculator.calculateNights(
          checkIn: 'invalid',
          checkOut: '2026-10-10',
        ),
        1,
      );
    });
  });

  group('BookingPriceCalculator.calculate', () {
    test('computes room + per-night breakfast + fixed addons + 50% deposit', () {
      final breakdown = BookingPriceCalculator.calculate(
        roomPrice: 2500000,
        checkIn: '2026-10-10',
        checkOut: '2026-10-13', // 3 nights
        breakfast: true, // 200,000 * 3 = 600,000
        pickup: true, // 450,000
        spa: true, // 600,000
        depositPercent: 50,
      );

      expect(breakdown.nights, 3);
      expect(breakdown.roomPriceTotal, 7500000);
      expect(breakdown.addonTotal, 1650000);
      expect(breakdown.grandTotal, 9150000);
      expect(breakdown.depositNeeded, 4575000);
      expect(breakdown.remainingAmount, 4575000);
    });

    test('deduplicates boolean flags if addon keys already present and supports legacy keys + minibar', () {
      final breakdown = BookingPriceCalculator.calculate(
        roomPrice: 1500000,
        checkIn: '2026-10-01',
        checkOut: '2026-10-03', // 2 nights
        addons: const [
          AddonPrices.breakfastMichelin,
          AddonPrices.royalBreakfastLegacy, // 450,000 fixed
          AddonPrices.lotusSpaVipLegacy, // 450,000 fixed
        ],
        breakfast: true, // should not double count
        minibar: 150000,
        depositPercent: 100,
      );

      // Room: 3,000,000; Addons: 400,000 + 450,000 + 450,000 = 1,300,000; Minibar: 150,000
      expect(breakdown.nights, 2);
      expect(breakdown.roomPriceTotal, 3000000);
      expect(breakdown.addonTotal, 1300000);
      expect(breakdown.minibar, 150000);
      expect(breakdown.grandTotal, 4450000);
      expect(breakdown.depositNeeded, 4450000);
      expect(breakdown.remainingAmount, 0);
    });
  });
}
