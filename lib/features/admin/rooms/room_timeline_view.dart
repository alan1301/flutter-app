import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/features/admin/rooms/utils/room_timeline_packer.dart';
import 'package:hotel_mobile_app/features/admin/rooms/widgets/room_timeline_toolbar.dart';
import 'package:hotel_mobile_app/features/admin/rooms/widgets/timeline_booking_sheet.dart';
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
  static const int _windowDays = RoomTimelinePacker.windowDays;
  static const double _roomColumnWidth = 112.0;
  static const double _dayColumnWidth = 64.0;
  static const double _laneHeight = RoomTimelinePacker.laneHeight;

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

  List<PackedBookingLane> _packBookingsForRoom(
    String roomId,
    String windowEndIso,
  ) =>
      RoomTimelinePacker.packBookingsForRoom(
        bookings: widget.bookings,
        roomId: roomId,
        startDateIso: _startDateIso,
        windowEndIso: windowEndIso,
        windowDays: _windowDays,
      );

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
        RoomTimelineToolbar(
          startDateIso: _startDateIso,
          windowEndIso: windowEndIso,
          onShiftWindow: _shiftWindow,
          onResetToday: _resetToday,
        ),
        // Scrollable 14-day Grid with Sticky Room Column
        Expanded(
          child: widget.rooms.isEmpty
              ? Center(
                  child: Text(
                    context.tr(
                      'Không có phòng nào phù hợp bộ lọc.',
                      'No rooms match your filters.',
                    ),
                    style: const TextStyle(color: AppColors.onSurfaceMuted),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceRecessed,
                                border: Border(
                                  right: BorderSide(color: AppColors.hairline),
                                  bottom: BorderSide(color: AppColors.hairline),
                                ),
                              ),
                              child: Text(
                                context.tr('PHÒNG', 'ROOM'),
                                style: const TextStyle(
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
                                          ? RoomTimelinePacker.shortWeekday(
                                              parsed.weekday,
                                              isEn: context.isEn,
                                            )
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

  Widget _buildLeftRoomCell(
    RoomModel room,
    List<PackedBookingLane> packed,
  ) {
    final rowHeight = RoomTimelinePacker.rowHeightForPacked(
      packed,
      laneHeight: _laneHeight,
    );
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
    required List<PackedBookingLane> packed,
  }) {
    final rowHeight = RoomTimelinePacker.rowHeightForPacked(
      packed,
      laneHeight: _laneHeight,
    );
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

  Widget _buildBookingBar(PackedBookingLane item) {
    final colors = RoomTimelinePacker.barColors(item.booking);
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
          onTap: () => showTimelineBookingSheet(
            context,
            booking: item.booking,
            canCheckInOut: widget.canCheckInOut,
            canCancel: widget.canCancel,
            onCheckIn: widget.onCheckIn,
            onCancelBooking: widget.onCancelBooking,
            onOpenCheckout: widget.onOpenCheckout,
          ),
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
