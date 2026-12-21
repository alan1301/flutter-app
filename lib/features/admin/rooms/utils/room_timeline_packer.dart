import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';

/// Positioned booking span within the 14-day room timeline matrix.
@immutable
class PackedBookingLane {
  const PackedBookingLane({
    required this.booking,
    required this.startCol,
    required this.spanCols,
    required this.laneIndex,
    required this.clippedLeft,
    required this.clippedRight,
  });

  final BookingModel booking;
  final int startCol;
  final int spanCols;
  final int laneIndex;
  final bool clippedLeft;
  final bool clippedRight;
}

/// Packing, layout metrics, color mapping, and date helpers for the 14-day timeline.
abstract final class RoomTimelinePacker {
  static const int windowDays = 14;
  static const double laneHeight = 34.0;

  /// Greedily packs overlapping bookings for [roomId] into non-colliding horizontal lanes.
  static List<PackedBookingLane> packBookingsForRoom({
    required List<BookingModel> bookings,
    required String roomId,
    required String startDateIso,
    required String windowEndIso,
    int windowDays = RoomTimelinePacker.windowDays,
  }) {
    final relevant = bookings.where((b) {
      if (b.roomId != roomId) return false;
      final active = b.isHolding || b.isPendingCheckIn || b.isCheckedIn;
      if (!active) return false;
      final effectiveEnd = b.checkOut.compareTo(b.checkIn) > 0
          ? b.checkOut
          : RoomsFilter.addDaysToIso(b.checkIn, 1);
      return effectiveEnd.compareTo(startDateIso) > 0 &&
          b.checkIn.compareTo(windowEndIso) < 0;
    }).toList()
      ..sort((a, b) {
        final cmp = a.checkIn.compareTo(b.checkIn);
        if (cmp != 0) return cmp;
        return a.checkOut.compareTo(b.checkOut);
      });

    final laneEndOffsets = <int>[];
    final packed = <PackedBookingLane>[];

    for (final booking in relevant) {
      final rawStart = RoomsFilter.daysBetweenIso(startDateIso, booking.checkIn);
      final effectiveEndIso = booking.checkOut.compareTo(booking.checkIn) > 0
          ? booking.checkOut
          : RoomsFilter.addDaysToIso(booking.checkIn, 1);
      final rawEnd = RoomsFilter.daysBetweenIso(startDateIso, effectiveEndIso);

      final clippedStart = math.max(0, rawStart);
      final clippedEnd = math.min(windowDays, rawEnd);
      if (clippedEnd <= clippedStart) continue;

      var assignedLane = -1;
      for (var i = 0; i < laneEndOffsets.length; i++) {
        if (laneEndOffsets[i] <= clippedStart) {
          assignedLane = i;
          laneEndOffsets[i] = clippedEnd;
          break;
        }
      }
      if (assignedLane == -1) {
        assignedLane = laneEndOffsets.length;
        laneEndOffsets.add(clippedEnd);
      }

      packed.add(
        PackedBookingLane(
          booking: booking,
          startCol: clippedStart,
          spanCols: clippedEnd - clippedStart,
          laneIndex: assignedLane,
          clippedLeft: rawStart < 0,
          clippedRight: rawEnd > windowDays,
        ),
      );
    }

    return packed;
  }

  /// Computes the rendered pixel height needed to fit all packed lanes in a room row.
  static double rowHeightForPacked(
    List<PackedBookingLane> packed, {
    double laneHeight = RoomTimelinePacker.laneHeight,
  }) {
    var maxLane = 0;
    for (final p in packed) {
      if (p.laneIndex + 1 > maxLane) {
        maxLane = p.laneIndex + 1;
      }
    }
    return math.max(58.0, maxLane * laneHeight + 14.0);
  }

  /// Returns status colors for a booking bar inside the timeline matrix.
  static ({Color bg, Color border, Color text}) barColors(BookingModel b) {
    if (b.isHolding) {
      return (
        bg: AppColors.statusInfoBg,
        border: AppColors.statusInfoDot,
        text: AppColors.statusInfoText,
      );
    }
    if (b.isCheckedIn) {
      return (
        bg: AppColors.statusOccupiedBg,
        border: AppColors.statusOccupiedDot,
        text: AppColors.statusOccupiedText,
      );
    }
    return (
      bg: AppColors.statusPendingBg,
      border: AppColors.statusPendingDot,
      text: AppColors.statusPendingText,
    );
  }

  /// Short weekday label (`T2`..`T7`, `CN` in VI; `Mon`..`Sun` in EN).
  static String shortWeekday(int weekday, {bool? isEn}) {
    final useEn = isEn ?? AppL10n.isEn;
    if (useEn) {
      return switch (weekday) {
        DateTime.monday => 'Mon',
        DateTime.tuesday => 'Tue',
        DateTime.wednesday => 'Wed',
        DateTime.thursday => 'Thu',
        DateTime.friday => 'Fri',
        DateTime.saturday => 'Sat',
        _ => 'Sun',
      };
    }
    return switch (weekday) {
      DateTime.monday => 'T2',
      DateTime.tuesday => 'T3',
      DateTime.wednesday => 'T4',
      DateTime.thursday => 'T5',
      DateTime.friday => 'T6',
      DateTime.saturday => 'T7',
      _ => 'CN',
    };
  }
}
