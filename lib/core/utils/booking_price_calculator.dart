import 'package:hotel_mobile_app/core/constants/addon_prices.dart';

/// Breakdown of calculated stay, add-ons, minibar, and deposit amounts.
class BookingPriceBreakdown {
  const BookingPriceBreakdown({
    required this.nights,
    required this.roomPriceTotal,
    required this.addonTotal,
    required this.minibar,
    this.loyaltyDiscountPercent = 0,
    this.loyaltyDiscountAmount = 0.0,
    required this.grandTotal,
    required this.depositNeeded,
    required this.remainingAmount,
  });

  final int nights;
  final double roomPriceTotal;
  final double addonTotal;
  final double minibar;
  final int loyaltyDiscountPercent;
  final double loyaltyDiscountAmount;
  final double grandTotal;
  final double depositNeeded;
  final double remainingAmount;
}

/// Stay duration, add-on, deposit, and total booking price calculator.
abstract final class BookingPriceCalculator {
  /// Calculates number of nights between ISO `YYYY-MM-DD` dates, clamping to at least 1 night.
  static int calculateNights({
    required String checkIn,
    required String checkOut,
  }) {
    final parsedIn = DateTime.tryParse(checkIn.trim());
    final parsedOut = DateTime.tryParse(checkOut.trim());
    if (parsedIn == null || parsedOut == null) return 1;

    final inUtc = DateTime.utc(parsedIn.year, parsedIn.month, parsedIn.day);
    final outUtc = DateTime.utc(parsedOut.year, parsedOut.month, parsedOut.day);
    final diff = outUtc.difference(inUtc).inDays;
    return diff > 0 ? diff : 1;
  }

  /// Calculates total add-on price for [addons] and stay duration [nights].
  static double calculateAddonsTotal({
    required List<String> addons,
    required int nights,
  }) {
    var total = 0.0;
    for (final addon in addons) {
      total += AddonPrices.priceFor(addon, nights: nights);
    }
    return total;
  }

  /// Computes full booking pricing breakdown.
  static BookingPriceBreakdown calculate({
    required double roomPrice,
    required String checkIn,
    required String checkOut,
    List<String> addons = const [],
    bool breakfast = false,
    bool pickup = false,
    bool spa = false,
    double minibar = 0.0,
    double depositPercent = 0.0,
    int loyaltyDiscountPercent = 0,
  }) {
    final nights = calculateNights(checkIn: checkIn, checkOut: checkOut);
    final mergedAddons = <String>[...addons];
    if (breakfast && !mergedAddons.contains(AddonPrices.breakfastMichelin)) {
      mergedAddons.add(AddonPrices.breakfastMichelin);
    }
    if (pickup && !mergedAddons.contains(AddonPrices.airportPickup)) {
      mergedAddons.add(AddonPrices.airportPickup);
    }
    if (spa && !mergedAddons.contains(AddonPrices.lotusSpa)) {
      mergedAddons.add(AddonPrices.lotusSpa);
    }

    final safeRoomPrice = roomPrice > 0 ? roomPrice : 0.0;
    final roomPriceTotal = safeRoomPrice * nights;
    final safeLoyaltyPercent = loyaltyDiscountPercent.clamp(0, 100);
    final loyaltyDiscountAmount = safeLoyaltyPercent > 0
        ? (roomPriceTotal * (safeLoyaltyPercent / 100.0)).roundToDouble()
        : 0.0;
    final addonTotal = calculateAddonsTotal(
      addons: mergedAddons,
      nights: nights,
    );
    final safeMinibar = minibar > 0 ? minibar : 0.0;
    final grandTotal =
        (roomPriceTotal - loyaltyDiscountAmount) + addonTotal + safeMinibar;

    final clampedDepositPercent = depositPercent.clamp(0.0, 100.0);
    final depositNeeded =
        ((grandTotal * clampedDepositPercent) / 100.0).roundToDouble();
    final remaining = grandTotal - depositNeeded;

    return BookingPriceBreakdown(
      nights: nights,
      roomPriceTotal: roomPriceTotal,
      addonTotal: addonTotal,
      minibar: safeMinibar,
      loyaltyDiscountPercent: safeLoyaltyPercent,
      loyaltyDiscountAmount: loyaltyDiscountAmount,
      grandTotal: grandTotal < 0 ? 0.0 : grandTotal,
      depositNeeded: depositNeeded,
      remainingAmount: remaining < 0 ? 0.0 : remaining,
    );
  }
}
