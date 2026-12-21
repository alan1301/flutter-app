import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Single itemized charge line in [CheckoutBillSummary].
@immutable
class CheckoutAddonLine {
  const CheckoutAddonLine({
    required this.name,
    required this.detail,
    required this.lineTotal,
    this.isPerNight = false,
    this.unitPrice = 0.0,
  });

  final String name;
  final String detail;
  final double lineTotal;
  final bool isPerNight;
  final double unitPrice;
}

/// Pure billing calculation helper for checkout totals, deposits, and remaining balance.
@immutable
class CheckoutBillSummary {
  const CheckoutBillSummary({
    required this.nights,
    required this.roomTotal,
    required this.addonLines,
    required this.addonsTotal,
    required this.minibar,
    this.loyaltyDiscountPercent = 0,
    this.loyaltyDiscountAmount = 0.0,
    required this.grandTotal,
    required this.depositPaid,
    required this.pendingDeposit,
    required this.remaining,
  });

  factory CheckoutBillSummary.compute({
    required RoomModel room,
    BookingModel? booking,
    double? minibarOverride,
  }) {
    final nights = (booking != null && booking.nights > 0) ? booking.nights : 1;
    final roomTotal = (room.price > 0 ? room.price : 0.0) * nights;

    final addonLines = <CheckoutAddonLine>[];
    var addonsTotal = 0.0;
    for (final addon in booking?.addons ?? const <String>[]) {
      final isPerNight = AddonPrices.isPerNight(addon);
      final unitPrice = AddonPrices.allPrices[addon] ??
          AddonPrices.priceFor(addon, nights: 1);
      final lineTotal = AddonPrices.priceFor(addon, nights: nights);
      addonsTotal += lineTotal;
      addonLines.add(
        CheckoutAddonLine(
          name: addon,
          detail: isPerNight
              ? '$nights ngày x ${CurrencyFormatter.formatVND(unitPrice)}'
              : 'Gói dịch vụ theo đơn',
          lineTotal: lineTotal,
          isPerNight: isPerNight,
          unitPrice: unitPrice,
        ),
      );
    }

    final existingMinibar = (booking != null && booking.minibar > 0)
        ? booking.minibar
        : 0.0;
    final loyaltyDiscountPercent =
        booking != null ? booking.loyaltyDiscountPercent : 0;
    final loyaltyDiscountAmount =
        (booking != null && booking.loyaltyDiscountAmount > 0)
            ? booking.loyaltyDiscountAmount
            : 0.0;
    final minibar = minibarOverride != null
        ? (minibarOverride >= 0 ? minibarOverride : 0.0)
        : existingMinibar;

    final double grandTotal;
    if (booking != null && booking.totalAmount > 0) {
      if (minibarOverride != null) {
        final baseTotal = math.max(0.0, booking.totalAmount - existingMinibar);
        grandTotal = baseTotal + minibar;
      } else if (minibar > 0 &&
          (booking.totalAmount - (roomTotal - loyaltyDiscountAmount + addonsTotal))
                  .abs() <
              1.0) {
        grandTotal = booking.totalAmount + minibar;
      } else {
        grandTotal = booking.totalAmount;
      }
    } else {
      grandTotal = math.max(0.0, roomTotal - loyaltyDiscountAmount) +
          addonsTotal +
          minibar;
    }

    final depositPaid = (booking != null && booking.paidAmount > 0)
        ? booking.paidAmount
        : 0.0;
    final pendingDeposit = (booking != null &&
            booking.depositAmount > depositPaid &&
            !booking.isCancelled &&
            !booking.isCompleted)
        ? (booking.depositAmount - depositPaid)
        : 0.0;
    final remaining = math.max(0.0, grandTotal - depositPaid);

    return CheckoutBillSummary(
      nights: nights,
      roomTotal: roomTotal,
      addonLines: List<CheckoutAddonLine>.unmodifiable(addonLines),
      addonsTotal: addonsTotal,
      minibar: minibar,
      loyaltyDiscountPercent: loyaltyDiscountPercent,
      loyaltyDiscountAmount: loyaltyDiscountAmount,
      grandTotal: grandTotal,
      depositPaid: depositPaid,
      pendingDeposit: pendingDeposit,
      remaining: remaining,
    );
  }

  final int nights;
  final double roomTotal;
  final List<CheckoutAddonLine> addonLines;
  final double addonsTotal;
  final double minibar;
  final int loyaltyDiscountPercent;
  final double loyaltyDiscountAmount;
  final double grandTotal;
  final double depositPaid;
  final double pendingDeposit;
  final double remaining;
}
