/// Booking add-on keys and pricing rules matching `PublicApiController.java` and `BookingModel.js`.
abstract final class AddonPrices {
  static const String breakfastMichelin = 'Buffet Sáng Michelin';
  static const String airportPickup = 'Đưa Đón Sân Bay';
  static const String lotusSpa = 'Lotus Spa';

  // Legacy add-on keys supported by backend ADDON_FIXED_PRICES
  static const String royalBreakfastLegacy = 'Buffet Ăn Sáng Hoàng Gia';
  static const String roundTripPickupLegacy = 'Đưa Đón Sân Bay Khứ Hồi';
  static const String lotusSpaVipLegacy = 'Lotus Spa VIP';

  static const Set<String> perNightAddons = {
    breakfastMichelin,
  };

  static const Map<String, double> fixedPrices = {
    royalBreakfastLegacy: 450000.0,
    airportPickup: 450000.0,
    roundTripPickupLegacy: 450000.0,
    lotusSpa: 600000.0,
    lotusSpaVipLegacy: 450000.0,
  };

  static const Map<String, double> allPrices = {
    breakfastMichelin: 200000.0,
    ...fixedPrices,
  };

  /// Returns whether [addon] is charged per night rather than as a fixed fee.
  static bool isPerNight(String addon) => perNightAddons.contains(addon);

  /// Computes the price for [addon] given stay duration [nights].
  static double priceFor(String addon, {int nights = 1}) {
    final effectiveNights = nights > 0 ? nights : 1;
    if (addon == breakfastMichelin) {
      return 200000.0 * effectiveNights;
    }
    return fixedPrices[addon] ?? 0.0;
  }
}
