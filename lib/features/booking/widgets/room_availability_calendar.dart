import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_repository.dart';

/// Interactive per-room occupancy calendar synced with `GET /api/public/rooms/{id}/calendar`.
/// Interactive monthly calendar displaying booked, held, and selected stay dates.
class RoomAvailabilityCalendar extends ConsumerStatefulWidget {
  const RoomAvailabilityCalendar({
    required this.roomId,
    required this.checkIn,
    required this.checkOut,
    required this.onSelectRange,
    this.minDate,
    super.key,
  });

  final String roomId;
  final String checkIn;
  final String checkOut;
  final void Function({required String checkIn, required String checkOut})
      onSelectRange;
  final String? minDate;

  @override
  ConsumerState<RoomAvailabilityCalendar> createState() =>
      _RoomAvailabilityCalendarState();
}

class _RoomAvailabilityCalendarState
    extends ConsumerState<RoomAvailabilityCalendar> {
  static const List<String> _weekdaysVi = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  static const List<String> _weekdaysEn = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late DateTime _viewMonth;
  final Set<String> _bookedDates = <String>{};
  final Set<String> _heldDates = <String>{};
  final Set<String> _loadedMonths = <String>{};
  bool _isLoading = false;
  String? _pendingStart;
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    _viewMonth = _initialViewMonth();
    Future.microtask(_loadCurrentMonth);
  }

  @override
  void didUpdateWidget(covariant RoomAvailabilityCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId) {
      _bookedDates.clear();
      _heldDates.clear();
      _loadedMonths.clear();
      _pendingStart = null;
      _feedbackMessage = null;
      _viewMonth = _initialViewMonth();
      Future.microtask(_loadCurrentMonth);
    }
  }

  DateTime _initialViewMonth() {
    final parsed = DateTime.tryParse(widget.checkIn.trim());
    final refDate = parsed ?? DateFormatter.hotelToday();
    return DateTime.utc(refDate.year, refDate.month, 1);
  }

  String _monthKey(DateTime month) =>
      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

  Future<void> _loadCurrentMonth() async {
    final key = _monthKey(_viewMonth);
    if (_loadedMonths.contains(key) || widget.roomId.trim().isEmpty) return;

    final fromIso = RoomsFilter.formatIsoDate(_viewMonth);
    final nextMonth = DateTime.utc(_viewMonth.year, _viewMonth.month + 1, 1);
    final toIso = RoomsFilter.formatIsoDate(nextMonth);
    final targetRoomId = widget.roomId;

    setState(() => _isLoading = true);
    try {
      final calendar = await ref.read(roomsRepositoryProvider).getRoomCalendar(
            targetRoomId,
            from: fromIso,
            to: toIso,
          );
      if (!mounted || widget.roomId != targetRoomId) return;
      setState(() {
        _bookedDates.addAll(calendar.bookedDates);
        _heldDates.addAll(calendar.heldDates);
        _loadedMonths.add(key);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || widget.roomId != targetRoomId) return;
      setState(() => _isLoading = false);
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _viewMonth = DateTime.utc(_viewMonth.year, _viewMonth.month + delta, 1);
      _feedbackMessage = null;
    });
    _loadCurrentMonth();
  }

  bool get _canGoPrevMonth {
    final min = widget.minDate?.trim();
    if (min == null || min.isEmpty) return true;
    final parsed = DateTime.tryParse(min);
    if (parsed == null) return true;
    final minMonth = DateTime.utc(parsed.year, parsed.month, 1);
    return _viewMonth.isAfter(minMonth);
  }

  bool _isBeforeMinDate(String iso) {
    final min = widget.minDate?.trim();
    if (min == null || min.isEmpty) return false;
    return iso.compareTo(min) < 0;
  }

  void _handleDayTap(String iso) {
    if (_isBeforeMinDate(iso)) return;

    if (_pendingStart == null) {
      if (_bookedDates.contains(iso)) {
        setState(() {
          _feedbackMessage = context.tr(
            'Ngày $iso đã có khách đặt, vui lòng chọn ngày khác.',
            '$iso is already booked. Please choose another date.',
          );
        });
        return;
      }
      setState(() {
        _pendingStart = iso;
        _feedbackMessage = _heldDates.contains(iso)
            ? context.tr(
                'Ngày $iso đang được giữ chỗ tạm thời. Chọn ngày trả phòng.',
                '$iso is temporarily held. Select a check-out date.',
              )
            : context.tr(
                'Đã chọn nhận phòng $iso. Chọn tiếp ngày trả phòng.',
                'Check-in set to $iso. Now select a check-out date.',
              );
      });
      return;
    }

    final start = _pendingStart!;
    if (iso.compareTo(start) <= 0) {
      if (_bookedDates.contains(iso)) {
        setState(() {
          _feedbackMessage = context.tr(
            'Ngày $iso đã có khách đặt, vui lòng chọn ngày khác.',
            '$iso is already booked. Please choose another date.',
          );
        });
        return;
      }
      setState(() {
        _pendingStart = iso;
        _feedbackMessage = context.tr(
          'Đã đổi ngày nhận phòng sang $iso. Chọn ngày trả phòng.',
          'Check-in moved to $iso. Select a check-out date.',
        );
      });
      return;
    }

    // Validate every stay night in [start, iso) is free of CONFIRMED bookings.
    final nights = RoomsFilter.daysBetweenIso(start, iso);
    for (var i = 0; i < nights; i++) {
      final nightIso = RoomsFilter.addDaysToIso(start, i);
      if (_bookedDates.contains(nightIso)) {
        setState(() {
          _feedbackMessage = context.tr(
            'Khoảng ngày chứa đêm $nightIso đã có khách đặt. Hãy chọn khoảng khác.',
            'This range includes booked night $nightIso. Please pick different dates.',
          );
        });
        return;
      }
    }

    setState(() {
      _pendingStart = null;
      _feedbackMessage = null;
    });
    widget.onSelectRange(checkIn: start, checkOut: iso);
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth =
        DateTime.utc(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final firstWeekdayOffset = _viewMonth.weekday - 1; // Mon=0..Sun=6
    final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('room_calendar_prev_month_btn'),
                onPressed: _canGoPrevMonth ? () => _changeMonth(-1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('Tháng trước', 'Previous month'),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.isEn
                          ? '${_monthsEn[_viewMonth.month - 1]} ${_viewMonth.year}'
                          : 'Tháng ${_viewMonth.month}/${_viewMonth.year}',
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_isLoading) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: const Key('room_calendar_next_month_btn'),
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('Tháng sau', 'Next month'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: (context.isEn ? _weekdaysEn : _weekdaysVi)
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: const TextStyle(
                          color: AppColors.onSurfaceSubtle,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - firstWeekdayOffset + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }

              final iso = RoomsFilter.formatIsoDate(
                DateTime.utc(_viewMonth.year, _viewMonth.month, dayNumber),
              );
              final isPast = _isBeforeMinDate(iso);
              final isBooked = _bookedDates.contains(iso);
              final isHeld = !isBooked && _heldDates.contains(iso);

              final isStart = (_pendingStart ?? widget.checkIn) == iso;
              final isEnd = _pendingStart == null && widget.checkOut == iso;
              final isBetween = _pendingStart == null &&
                  widget.checkIn.isNotEmpty &&
                  widget.checkOut.isNotEmpty &&
                  iso.compareTo(widget.checkIn) > 0 &&
                  iso.compareTo(widget.checkOut) < 0;

              final isSelected = isStart || isEnd || isBetween;
              final isConflict = isSelected && (isBooked || isHeld);

              Color bgColor = AppColors.surface;
              Color textColor = AppColors.onSurface;
              Color borderColor = AppColors.hairline;
              double borderWidth = 1.0;
              TextDecoration? decoration;

              if (isConflict) {
                bgColor = AppColors.statusOccupiedBg;
                textColor = AppColors.statusOccupiedText;
                borderColor = isBooked
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFD97706);
                borderWidth = 1.8;
                decoration = TextDecoration.lineThrough;
              } else if (isStart || isEnd) {
                bgColor = AppColors.primary;
                textColor = Colors.white;
                borderColor = AppColors.primary;
              } else if (isBetween) {
                bgColor = AppColors.primarySoft;
                textColor = AppColors.primary;
                borderColor = AppColors.primaryBorder;
              } else if (isBooked) {
                bgColor = AppColors.statusOccupiedBg;
                textColor = AppColors.statusOccupiedText;
                borderColor = const Color(0xFFFCA5A5);
                decoration = TextDecoration.lineThrough;
              } else if (isHeld) {
                bgColor = AppColors.statusPendingBg;
                textColor = AppColors.statusPendingText;
                borderColor = const Color(0xFFFCD34D);
              } else if (isPast) {
                bgColor = AppColors.surfaceRecessed;
                textColor = AppColors.onSurfaceSubtle;
                borderColor = Colors.transparent;
              }

              return InkWell(
                key: Key('room_calendar_day_$iso'),
                onTap: isPast ? null : () => _handleDayTap(iso),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
                  child: Text(
                    '$dayNumber',
                    style: AppTheme.monoStyle(
                      fontSize: 12,
                      color: textColor,
                      fontWeight:
                          (isStart || isEnd) ? FontWeight.w700 : FontWeight.w500,
                      decoration: decoration,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendItem(
                label: context.tr('Còn trống', 'Available'),
                bgColor: AppColors.surface,
                borderColor: AppColors.hairline,
              ),
              _LegendItem(
                label: context.tr('Đang giữ chỗ', 'Held'),
                bgColor: AppColors.statusPendingBg,
                borderColor: const Color(0xFFFCD34D),
              ),
              _LegendItem(
                label: context.tr('Đã đặt', 'Booked'),
                bgColor: AppColors.statusOccupiedBg,
                borderColor: const Color(0xFFFCA5A5),
              ),
              _LegendItem(
                label: context.tr('Đang chọn', 'Selected'),
                bgColor: AppColors.primary,
                borderColor: AppColors.primary,
              ),
            ],
          ),
          if (_feedbackMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Text(
                _feedbackMessage!,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.bgColor,
    required this.borderColor,
  });

  final String label;
  final Color bgColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
