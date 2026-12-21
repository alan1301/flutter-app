import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Opens a modal bottom sheet to reassign a booking to another eligible room.
Future<BookingModel?> showChangeRoomSheet(
  BuildContext context, {
  required BookingModel booking,
}) {
  return showModalBottomSheet<BookingModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => ChangeRoomSheet(booking: booking),
  );
}

/// Modal sheet matching Web `ChangeRoomModal.jsx` rules and financial preview.
class ChangeRoomSheet extends ConsumerStatefulWidget {
  const ChangeRoomSheet({
    super.key,
    required this.booking,
  });

  final BookingModel booking;

  @override
  ConsumerState<ChangeRoomSheet> createState() => _ChangeRoomSheetState();
}

class _ChangeRoomSheetState extends ConsumerState<ChangeRoomSheet> {
  static const Set<String> _blockingStatuses = {
    BookingStatus.holding,
    BookingStatus.pendingPaymentVerification,
    BookingStatus.pendingCheckIn,
    BookingStatus.checkedIn,
  };

  String? _selectedRoomId;
  bool _isSubmitting = false;

  bool _datesOverlap(
    String startA,
    String endA,
    String startB,
    String endB,
  ) {
    final sA = DateFormatter.tryParseFlexible(startA);
    final eA = DateFormatter.tryParseFlexible(endA);
    final sB = DateFormatter.tryParseFlexible(startB);
    final eB = DateFormatter.tryParseFlexible(endB);
    if (sA == null || eA == null || sB == null || eB == null) {
      return false;
    }
    return sA.isBefore(eB) && sB.isBefore(eA);
  }

  int _statusSortPriority(String status) {
    switch (status) {
      case RoomStatus.available:
        return 0;
      case RoomStatus.cleaning:
        return 1;
      case RoomStatus.reserved:
        return 2;
      default:
        return 3;
    }
  }

  int _compareRoomIdNatural(String a, String b) {
    final numA = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), ''));
    final numB = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), ''));
    if (numA != null && numB != null && numA != numB) {
      return numA.compareTo(numB);
    }
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  List<RoomModel> _computeCandidates(
    List<RoomModel> rooms,
    List<BookingModel> bookings,
  ) {
    final target = widget.booking;
    final guestCount = target.guestCount ?? 0;

    final conflictingRoomIds = <String>{};
    for (final other in bookings) {
      if (other.id == target.id) continue;
      if (!_blockingStatuses.contains(other.status)) continue;
      if (_datesOverlap(
        target.checkIn,
        target.checkOut,
        other.checkIn,
        other.checkOut,
      )) {
        conflictingRoomIds.add(other.roomId);
      }
    }

    final candidates = rooms.where((room) {
      if (room.id == target.roomId) return false;
      if (room.status == RoomStatus.maintenance ||
          room.status == RoomStatus.occupied) {
        return false;
      }
      if (conflictingRoomIds.contains(room.id)) return false;
      if (guestCount > 0 && room.maxGuests > 0 && room.maxGuests < guestCount) {
        return false;
      }
      return true;
    }).toList();

    candidates.sort((a, b) {
      final pDiff =
          _statusSortPriority(a.status).compareTo(_statusSortPriority(b.status));
      if (pDiff != 0) return pDiff;
      return _compareRoomIdNatural(a.id, b.id);
    });

    return candidates;
  }

  Future<void> _submit(RoomModel selectedRoom) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final updated = await ref
        .read(bookingsProvider.notifier)
        .changeBookingRoom(widget.booking.id, selectedRoom.id);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (updated != null) {
      ToastHelper.success(
        context,
        context.tr(
          'Đã chuyển đơn ${widget.booking.id} từ Phòng ${widget.booking.roomId} sang Phòng ${selectedRoom.id}.',
          'Moved booking ${widget.booking.id} from Room ${widget.booking.roomId} to Room ${selectedRoom.id}.',
        ),
        title: context.tr('Đổi phòng thành công', 'Room changed'),
      );
      Navigator.of(context).pop(updated);
    } else {
      final err = ref.read(bookingsProvider).errorMessage ??
          context.tr(
            'Không thể đổi phòng lúc này.',
            'Unable to change room right now.',
          );
      ToastHelper.error(
        context,
        err,
        title: context.tr('Đổi phòng thất bại', 'Room change failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final rooms = ref.watch(roomsProvider.select((s) => s.rooms));
    final bookings = ref.watch(bookingsProvider.select((s) => s.bookings));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final candidates = _computeCandidates(rooms, bookings);
    final vacantCount =
        candidates.where((r) => r.status == RoomStatus.available).length;

    RoomModel? currentRoom;
    for (final r in rooms) {
      if (r.id == booking.roomId) {
        currentRoom = r;
        break;
      }
    }

    final validSelectedId = candidates.any((r) => r.id == _selectedRoomId)
        ? _selectedRoomId
        : (candidates.isNotEmpty ? candidates.first.id : null);

    RoomModel? selectedRoom;
    if (validSelectedId != null) {
      for (final r in candidates) {
        if (r.id == validSelectedId) {
          selectedRoom = r;
          break;
        }
      }
    }

    final nights = booking.nights > 0 ? booking.nights : 1;
    final currentRate = currentRoom != null
        ? currentRoom.price
        : (booking.totalAmount > 0 ? booking.totalAmount / nights : 0.0);
    final paidAmount = booking.paidAmount > 0 ? booking.paidAmount : 0.0;
    final rateDiff = selectedRoom != null
        ? (selectedRoom.price - currentRate) * nights
        : 0.0;
    final estimatedNewTotal = math.max(0.0, booking.totalAmount + rateDiff);
    final estimatedRemaining = math.max(0.0, estimatedNewTotal - paidAmount);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'Đổi Phòng Cho Đơn ${booking.id}',
                          'Change Room — ${booking.id}',
                        ),
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        context.tr(
                          '${booking.customerName} • Phòng hiện tại: ${booking.roomId} ($nights đêm)',
                          '${booking.customerName} • Current room: ${booking.roomId} ($nights ${nights == 1 ? 'night' : 'nights'})',
                        ),
                        style: const TextStyle(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Đóng', 'Close'),
                  onPressed:
                      _isSubmitting ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (candidates.isEmpty)
              Container(
                key: const Key('change_room_empty_notice'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  context.tr(
                    'Không có phòng phù hợp khả dụng trong khoảng ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)}.',
                    'No eligible rooms are available for ${DateFormatter.formatRange(booking.checkIn, booking.checkOut)}.',
                  ),
                  style: const TextStyle(
                    color: AppColors.warningDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                key: const Key('change_room_dropdown'),
                initialValue: validSelectedId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Chọn phòng mới *',
                    'Select new room *',
                  ),
                  prefixIcon: const Icon(
                    Icons.king_bed_outlined,
                    color: AppColors.primary,
                  ),
                ),
                items: candidates.map((room) {
                  final statusLabel = context.isEn
                      ? DomainL10n.status(room.status, isEn: true)
                      : room.status;
                  return DropdownMenuItem<String>(
                    value: room.id,
                    child: Text(
                      'P.${room.id} • ${room.name} ($statusLabel) — ${CurrencyFormatter.formatVND(room.price)}/đêm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(growable: false),
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _selectedRoomId = val),
              ),
              const SizedBox(height: 8),
              Text(
                vacantCount > 0
                    ? context.tr(
                        'Có $vacantCount phòng đang trống sẵn sàng (tổng ${candidates.length} phòng không trùng lịch).',
                        '$vacantCount vacant rooms ready (${candidates.length} total non-overlapping rooms).',
                      )
                    : context.tr(
                        'Lưu ý: Không có phòng trống ngay; các phòng hiển thị đang dọn hoặc đã đặt nhưng không trùng lịch lưu trú này.',
                        'Note: No rooms are currently vacant; listed rooms are cleaning or reserved without overlapping dates.',
                      ),
                style: TextStyle(
                  color: vacantCount > 0
                      ? AppColors.statusAvailableText
                      : AppColors.warningDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (selectedRoom != null) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('change_room_preview_box'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'Dự tính chênh lệch chi phí',
                          'Estimated price adjustment',
                        ),
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _PreviewRow(
                        label: context.tr('Tổng hiện tại', 'Current total'),
                        value: CurrencyFormatter.formatVND(booking.totalAmount),
                      ),
                      const SizedBox(height: 4),
                      _PreviewRow(
                        label: context.tr(
                          'Chênh lệch giá phòng ($nights đêm)',
                          'Rate difference ($nights ${nights == 1 ? 'night' : 'nights'})',
                        ),
                        value:
                            '${rateDiff > 0 ? '+' : ''}${CurrencyFormatter.formatVND(rateDiff)}',
                        valueColor: rateDiff > 0
                            ? AppColors.dangerDark
                            : (rateDiff < 0
                                ? AppColors.successDark
                                : AppColors.onSurface),
                      ),
                      const SizedBox(height: 4),
                      _PreviewRow(
                        label: context.tr('Đã thu giữ nguyên', 'Paid amount kept'),
                        value: CurrencyFormatter.formatVND(paidAmount),
                        valueColor: AppColors.primary,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Divider(height: 1),
                      ),
                      _PreviewRow(
                        label: context.tr('Tổng dự kiến mới', 'New est. total'),
                        value: CurrencyFormatter.formatVND(estimatedNewTotal),
                        isBold: true,
                      ),
                      const SizedBox(height: 4),
                      _PreviewRow(
                        label: context.tr('Còn phải thu', 'Est. balance due'),
                        value: CurrencyFormatter.formatVND(estimatedRemaining),
                        valueColor: estimatedRemaining > 0
                            ? AppColors.statusOccupiedText
                            : AppColors.statusAvailableText,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 18),
            LuxuryButton(
              key: const Key('change_room_submit_btn'),
              label: context.tr('Xác Nhận Đổi Phòng', 'Confirm Room Change'),
              icon: Icons.swap_horiz_rounded,
              variant: LuxuryButtonVariant.gold,
              fullWidth: true,
              isLoading: _isSubmitting,
              onPressed: selectedRoom == null
                  ? null
                  : () => _submit(selectedRoom!),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.onSurface,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: isBold ? 13.5 : 12.5,
            color: valueColor,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
