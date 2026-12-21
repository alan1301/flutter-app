import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// 14-day horizontal Gantt / Tape Chart visualizing room occupancy and bookings.
class RoomTimelineView extends StatefulWidget {
  const RoomTimelineView({
    required this.rooms,
    required this.bookings,
    required this.canCheckInOut,
    required this.canCancel,
    required this.canCreateBooking,
    required this.onQuickWalkIn,
    required this.onCheckIn,
    required this.onCancelBooking,
    required this.onOpenCheckout,
    super.key,
  });

  final List<RoomModel> rooms;
  final List<BookingModel> bookings;
  final bool canCheckInOut;
  final bool canCancel;
  final bool canCreateBooking;
  final void Function(RoomModel room) onQuickWalkIn;
  final Future<void> Function(BookingModel booking) onCheckIn;
  final Future<void> Function(BookingModel booking) onCancelBooking;
  final void Function(BookingModel booking) onOpenCheckout;

  @override
  State<RoomTimelineView> createState() => _RoomTimelineViewState();
}

class _RoomTimelineViewState extends State<RoomTimelineView> {
  static const int _windowDays = 14;
  static const double _roomColumnWidth = 112.0;
  static const double _dayColumnWidth = 64.0;
  static const double _laneHeight = 34.0;

  late String _startDateIso;
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _startDateIso = RoomsFilter.formatIsoDate(DateTime.now());
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  String get _todayIso => RoomsFilter.formatIsoDate(DateTime.now());

  void _shiftWindow(int days) {
    setState(() {
      _startDateIso = RoomsFilter.addDaysToIso(_startDateIso, days);
    });
  }

  void _resetToday() {
    setState(() {
      _startDateIso = _todayIso;
    });
  }

  List<_PackedBookingLane> _packBookingsForRoom(
    String roomId,
    String windowEndIso,
  ) {
    final relevant = widget.bookings.where((b) {
      if (b.roomId != roomId) return false;
      final active = b.isHolding || b.isPendingCheckIn || b.isCheckedIn;
      if (!active) return false;
      final effectiveEnd = b.checkOut.compareTo(b.checkIn) > 0
          ? b.checkOut
          : RoomsFilter.addDaysToIso(b.checkIn, 1);
      return effectiveEnd.compareTo(_startDateIso) > 0 &&
          b.checkIn.compareTo(windowEndIso) < 0;
    }).toList()
      ..sort((a, b) {
        final cmp = a.checkIn.compareTo(b.checkIn);
        if (cmp != 0) return cmp;
        return a.checkOut.compareTo(b.checkOut);
      });

    final laneEndOffsets = <int>[];
    final packed = <_PackedBookingLane>[];

    for (final booking in relevant) {
      final rawStart = RoomsFilter.daysBetweenIso(_startDateIso, booking.checkIn);
      final effectiveEndIso = booking.checkOut.compareTo(booking.checkIn) > 0
          ? booking.checkOut
          : RoomsFilter.addDaysToIso(booking.checkIn, 1);
      final rawEnd = RoomsFilter.daysBetweenIso(_startDateIso, effectiveEndIso);

      final clippedStart = math.max(0, rawStart);
      final clippedEnd = math.min(_windowDays, rawEnd);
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
        _PackedBookingLane(
          booking: booking,
          startCol: clippedStart,
          spanCols: clippedEnd - clippedStart,
          laneIndex: assignedLane,
          clippedLeft: rawStart < 0,
          clippedRight: rawEnd > _windowDays,
        ),
      );
    }

    return packed;
  }

  ({Color bg, Color border, Color text}) _barColors(BookingModel b) {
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

  Future<void> _showBookingActionSheet(BookingModel booking) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.hairline,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      booking.id,
                      style: AppTheme.monoStyle(
                        fontSize: 15,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    StatusBadge.fromStatus(booking.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  booking.customerName,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Phòng ${booking.roomId} • ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)} (${booking.nights} đêm)',
                  style: AppTheme.monoStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
                if (booking.phone != null && booking.phone!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'SĐT: ${booking.phone} · CCCD: ${booking.cccd ?? '---'}',
                      style: const TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                if (booking.isHolding && booking.holdExpiresAt != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.statusInfoBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Giữ đến: ${DateFormatter.formatDateTime(booking.holdExpiresAt)}',
                      style: const TextStyle(
                        color: AppColors.statusInfoText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    children: [
                      _TimelineMoneyRow(
                        label: 'Tổng tiền',
                        value: CurrencyFormatter.formatVND(booking.totalAmount),
                      ),
                      const SizedBox(height: 4),
                      _TimelineMoneyRow(
                        label: 'Đã thanh toán',
                        value: CurrencyFormatter.formatVND(booking.paidAmount),
                      ),
                      const SizedBox(height: 4),
                      _TimelineMoneyRow(
                        label: 'Còn lại',
                        value:
                            CurrencyFormatter.formatVND(booking.remainingAmount),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (booking.isPendingCheckIn && widget.canCheckInOut)
                      LuxuryButton(
                        label: 'Check-in',
                        icon: Icons.check_rounded,
                        variant: LuxuryButtonVariant.blue,
                        isSmall: true,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          widget.onCheckIn(booking);
                        },
                      ),
                    if ((booking.isPendingCheckIn || booking.isHolding) &&
                        widget.canCancel)
                      LuxuryButton(
                        label: booking.isHolding ? 'Hủy giữ chỗ' : 'Hủy đơn',
                        icon: Icons.close_rounded,
                        variant: LuxuryButtonVariant.danger,
                        isSmall: true,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          widget.onCancelBooking(booking);
                        },
                      ),
                    if (booking.isCheckedIn && widget.canCheckInOut)
                      LuxuryButton(
                        label: 'Trả phòng & Bill',
                        icon: Icons.receipt_long_rounded,
                        variant: LuxuryButtonVariant.gold,
                        isSmall: true,
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          widget.onOpenCheckout(booking);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowEndIso = RoomsFilter.addDaysToIso(_startDateIso, _windowDays);
    final days = List<String>.generate(
      _windowDays,
      (i) => RoomsFilter.addDaysToIso(_startDateIso, i),
    );
    final gridWidth = _dayColumnWidth * _windowDays;

    return Column(
      children: [
        // Timeline Toolbar & Legend
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.hairline)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    key: const Key('timeline_prev_7_btn'),
                    onPressed: () => _shiftWindow(-7),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                    label: const Text('7 ngày trước', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    key: const Key('timeline_today_btn'),
                    onPressed: _resetToday,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Hôm nay', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    key: const Key('timeline_next_7_btn'),
                    onPressed: () => _shiftWindow(7),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    label: const Text('7 ngày sau', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    DateFormatter.formatRange(
                      _startDateIso,
                      RoomsFilter.addDaysToIso(windowEndIso, -1),
                    ),
                    style: AppTheme.monoStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const _LegendBadge(
                    label: 'Đang giữ chỗ',
                    color: AppColors.statusInfoBg,
                    dotColor: AppColors.statusInfoDot,
                  ),
                  const _LegendBadge(
                    label: 'Chờ check-in',
                    color: AppColors.statusPendingBg,
                    dotColor: AppColors.statusPendingDot,
                  ),
                  const _LegendBadge(
                    label: 'Đã check-in',
                    color: AppColors.statusOccupiedBg,
                    dotColor: AppColors.statusOccupiedDot,
                  ),
                ],
              ),
            ],
          ),
        ),
        // Scrollable 14-day Grid with Sticky Room Column
        Expanded(
          child: widget.rooms.isEmpty
              ? const Center(
                  child: Text(
                    'Không có phòng nào phù hợp bộ lọc.',
                    style: TextStyle(color: AppColors.onSurfaceMuted),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 84),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sticky Left Room Column
                      SizedBox(
                        width: _roomColumnWidth,
                        child: Column(
                          children: [
                            Container(
                              height: 46,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceRecessed,
                                border: Border(
                                  right: BorderSide(color: AppColors.hairline),
                                  bottom: BorderSide(color: AppColors.hairline),
                                ),
                              ),
                              child: const Text(
                                'PHÒNG',
                                style: TextStyle(
                                  color: AppColors.onSurfaceMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            for (final room in widget.rooms)
                              _buildLeftRoomCell(
                                room,
                                _packBookingsForRoom(room.id, windowEndIso),
                              ),
                          ],
                        ),
                      ),
                      // Horizontally Scrollable 14-day Matrix
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _horizontalScrollController,
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: gridWidth,
                            child: Column(
                              children: [
                                // Day Header Row
                                SizedBox(
                                  height: 46,
                                  child: Row(
                                    children: days.map((iso) {
                                      final isToday = iso == _todayIso;
                                      final parsed = DateTime.tryParse(iso);
                                      final dayLabel = parsed != null
                                          ? '${parsed.day}/${parsed.month}'
                                          : iso;
                                      final weekdayLabel = parsed != null
                                          ? _shortWeekday(parsed.weekday)
                                          : '';
                                      return Container(
                                        width: _dayColumnWidth,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isToday
                                              ? AppColors.primarySoft
                                              : AppColors.surfaceRecessed,
                                          border: Border(
                                            right: const BorderSide(
                                              color: AppColors.hairline,
                                            ),
                                            bottom: BorderSide(
                                              color: isToday
                                                  ? AppColors.primary
                                                  : AppColors.hairline,
                                              width: isToday ? 2 : 1,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              weekdayLabel,
                                              style: TextStyle(
                                                color: isToday
                                                    ? AppColors.primary
                                                    : AppColors.onSurfaceSubtle,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              dayLabel,
                                              style: AppTheme.monoStyle(
                                                fontSize: 11.5,
                                                color: isToday
                                                    ? AppColors.primary
                                                    : AppColors.onSurface,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                // Room Rows
                                for (final room in widget.rooms)
                                  _buildRoomTimelineRow(
                                    room: room,
                                    days: days,
                                    packed: _packBookingsForRoom(
                                      room.id,
                                      windowEndIso,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  String _shortWeekday(int weekday) {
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

  double _rowHeightForPacked(List<_PackedBookingLane> packed) {
    var maxLane = 0;
    for (final p in packed) {
      if (p.laneIndex + 1 > maxLane) {
        maxLane = p.laneIndex + 1;
      }
    }
    return math.max(58.0, maxLane * _laneHeight + 14.0);
  }

  Widget _buildLeftRoomCell(
    RoomModel room,
    List<_PackedBookingLane> packed,
  ) {
    final rowHeight = _rowHeightForPacked(packed);
    return Container(
      height: rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          right: BorderSide(color: AppColors.hairline),
          bottom: BorderSide(color: AppColors.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'P.${room.id}',
            style: AppTheme.monoStyle(
              fontSize: 12,
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            room.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomTimelineRow({
    required RoomModel room,
    required List<String> days,
    required List<_PackedBookingLane> packed,
  }) {
    final rowHeight = _rowHeightForPacked(packed);
    return SizedBox(
      height: rowHeight,
      width: _dayColumnWidth * _windowDays,
      child: Stack(
        children: [
          // Background night grid cells
          Row(
            children: days.map((iso) {
              final isToday = iso == _todayIso;
              return InkWell(
                onTap: widget.canCreateBooking
                    ? () => widget.onQuickWalkIn(room)
                    : null,
                child: Container(
                  width: _dayColumnWidth,
                  height: rowHeight,
                  decoration: BoxDecoration(
                    color: isToday
                        ? AppColors.primarySoft.withValues(alpha: 0.45)
                        : AppColors.surface,
                    border: const Border(
                      right: BorderSide(color: AppColors.hairline),
                      bottom: BorderSide(color: AppColors.hairline),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          // Booking Gantt Bars
          for (final item in packed) _buildBookingBar(item),
        ],
      ),
    );
  }

  Widget _buildBookingBar(_PackedBookingLane item) {
    final colors = _barColors(item.booking);
    final left = item.startCol * _dayColumnWidth + (item.clippedLeft ? 0 : 4);
    final width = item.spanCols * _dayColumnWidth -
        (item.clippedLeft ? 0 : 4) -
        (item.clippedRight ? 0 : 4);
    final top = 6.0 + item.laneIndex * _laneHeight;

    return Positioned(
      left: left,
      top: top,
      width: math.max(24.0, width),
      height: _laneHeight - 6,
      child: Material(
        color: colors.bg,
        borderRadius: BorderRadius.horizontal(
          left: item.clippedLeft ? Radius.zero : const Radius.circular(6),
          right: item.clippedRight ? Radius.zero : const Radius.circular(6),
        ),
        child: InkWell(
          key: Key('timeline_bar_${item.booking.id}'),
          onTap: () => _showBookingActionSheet(item.booking),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              border: Border.all(color: colors.border, width: 1),
              borderRadius: BorderRadius.horizontal(
                left: item.clippedLeft ? Radius.zero : const Radius.circular(6),
                right:
                    item.clippedRight ? Radius.zero : const Radius.circular(6),
              ),
            ),
            alignment: Alignment.centerLeft,
            child: Text(
              '${item.booking.customerName} (${item.booking.id})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.text,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PackedBookingLane {
  const _PackedBookingLane({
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

class _LegendBadge extends StatelessWidget {
  const _LegendBadge({
    required this.label,
    required this.color,
    required this.dotColor,
  });

  final String label;
  final Color color;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineMoneyRow extends StatelessWidget {
  const _TimelineMoneyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 12.5,
          ),
        ),
        Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: 13,
            color: AppColors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
