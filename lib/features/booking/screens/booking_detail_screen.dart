import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_detail_hero_card.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_detail_sections.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_detail_vietqr_sheet.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';

/// Full booking detail view in Architectural Light Luxury displaying guest identity,
/// room & stay dates, hold expiry countdown/resume QR, add-ons, payment summary, and cancellation.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({
    required this.bookingId,
    this.initialBooking,
    super.key,
  });

  final String bookingId;
  final BookingModel? initialBooking;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ToastHelper.success(
      context,
      context.tr('Đã sao chép $label: $text', 'Copied $label: $text'),
      title: context.tr('Đã sao chép', 'Copied'),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      final hasLoaded = ref.read(bookingsProvider).hasLoaded;
      if (isAuthenticated && !hasLoaded) {
        ref.read(bookingsProvider.notifier).loadBookings();
      }
    });
  }

  void _openHoldQrFlow(BookingModel booking) {
    final room = ref.read(roomsProvider).findById(booking.roomId) ??
        RoomModel(
          id: booking.roomId,
          name: booking.roomName ?? 'Phòng ${booking.roomId}',
          type: 'Standard',
          price: booking.totalAmount,
        );
    context.push(
      AppRoutes.vietQrPayment,
      extra: PendingVietQrBooking(booking: booking, room: room),
    );
  }

  Future<void> _openVietQrSheet(
    BookingModel booking,
    double pendingDeposit,
  ) {
    return showBookingDetailVietQrSheet(
      context: context,
      booking: booking,
      pendingDeposit: pendingDeposit,
      onCopyText: _copyText,
    );
  }

  Future<void> _confirmAndCancelBooking(BookingModel booking) async {
    final isHold = booking.isHolding;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('cancel_booking_confirm_dialog'),
          title: Text(
            isHold
                ? context.tr('Xác Nhận Hủy Giữ Chỗ', 'Confirm Hold Cancellation')
                : context.tr('Xác Nhận Hủy Đơn', 'Confirm Cancellation'),
          ),
          content: Text(
            context.tr(
              'Quý khách có chắc chắn muốn hủy đơn đặt phòng ${booking.id} (Phòng ${booking.roomId})? Thao tác này không thể hoàn tác.',
              'Are you sure you want to cancel booking ${booking.id} (Room ${booking.roomId})? This action cannot be undone.',
            ),
          ),
          actions: [
            TextButton(
              key: const Key('cancel_dialog_dismiss_btn'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('Quay lại', 'Back')),
            ),
            ElevatedButton(
              key: const Key('cancel_dialog_confirm_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.tr('Xác nhận hủy', 'Confirm cancel')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final updated = await ref
        .read(bookingsProvider.notifier)
        .cancelMyBooking(booking.id);
    if (!mounted) return;

    if (updated != null) {
      ToastHelper.success(
        context,
        context.tr(
          'Đã hủy đơn đặt phòng ${booking.id} thành công.',
          'Booking ${booking.id} has been cancelled.',
        ),
        title: context.tr('Đã hủy đơn', 'Booking cancelled'),
      );
    } else {
      final errMsg = ref.read(bookingsProvider).errorMessage ??
          context.tr(
            'Không thể hủy đơn đặt phòng lúc này.',
            'Unable to cancel this booking right now.',
          );
      ToastHelper.error(
        context,
        errMsg,
        title: context.tr('Hủy đơn thất bại', 'Cancellation failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsState = ref.watch(bookingsProvider);
    final booking =
        bookingsState.findById(widget.bookingId) ?? widget.initialBooking;

    if (booking == null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          title: Text(
            context.tr('CHI TIẾT ĐƠN ĐẶT PHÒNG', 'BOOKING DETAILS'),
          ),
        ),
        body: Center(
          child: bookingsState.isLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 42,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr(
                              'Không tìm thấy thông tin đơn đặt phòng',
                              'Booking not found',
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.onSurface),
                          ),
                          const SizedBox(height: 16),
                          LuxuryButton(
                            label: context.tr('Quay lại', 'Back'),
                            variant: LuxuryButtonVariant.outlineGold,
                            isSmall: true,
                            onPressed: () => context.pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      );
    }

    final paidAmount = booking.paidAmount < 0 ? 0.0 : booking.paidAmount;
    final pendingDeposit =
        (booking.depositAmount - paidAmount).clamp(0.0, double.infinity);
    final isTerminal =
        booking.isCancelled || booking.isExpiredHold || booking.isCompleted;
    final hasPendingDeposit = booking.depositAmount > paidAmount && !isTerminal;
    final showDepositWarning =
        booking.depositAmount > paidAmount && booking.isPendingCheckIn;
    final canViewVietQr =
        (booking.isPendingCheckIn || booking.isPendingPaymentVerification) &&
            booking.depositAmount > paidAmount &&
            booking.depositMethod == PaymentMethod.vietQr;
    final canCancel = booking.isHolding ||
        booking.isPendingPaymentVerification ||
        booking.isPendingCheckIn;
    final isCancelling = bookingsState.isUpdating &&
        bookingsState.cancellingBookingId == booking.id;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(context.tr('CHI TIẾT ĐƠN ĐẶT PHÒNG', 'BOOKING DETAILS')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          BookingDetailHeroCard(
            booking: booking,
            showDepositWarning: showDepositWarning,
            pendingDeposit: pendingDeposit,
          ),
          const SizedBox(height: 16),
          BookingDetailSections(
            booking: booking,
            paidAmount: paidAmount,
            pendingDeposit: pendingDeposit,
            hasPendingDeposit: hasPendingDeposit,
          ),
          if (booking.isHolding) ...[
            const SizedBox(height: 22),
            LuxuryButton(
              key: const Key('booking_detail_resume_qr_btn'),
              label: context.tr(
                'Quét QR ngay để giữ phòng',
                'Scan QR now to keep room',
              ),
              icon: Icons.qr_code_2_rounded,
              variant: LuxuryButtonVariant.gold,
              fullWidth: true,
              onPressed: isCancelling ? null : () => _openHoldQrFlow(booking),
            ),
            const SizedBox(height: 12),
          ] else if (canViewVietQr) ...[
            const SizedBox(height: 22),
            LuxuryButton(
              key: const Key('booking_detail_view_vietqr_btn'),
              label: context.tr('Xem lại mã VietQR', 'View VietQR code'),
              icon: Icons.qr_code_2_rounded,
              variant: LuxuryButtonVariant.gold,
              fullWidth: true,
              onPressed: isCancelling
                  ? null
                  : () => _openVietQrSheet(booking, pendingDeposit),
            ),
            const SizedBox(height: 12),
          ] else if (canCancel) ...[
            const SizedBox(height: 22),
          ],
          if (canCancel)
            LuxuryButton(
              key: const Key('booking_detail_cancel_btn'),
              label: booking.isHolding
                  ? context.tr('Hủy Giữ Chỗ', 'Cancel Hold')
                  : context.tr('Hủy Đơn Đặt Phòng', 'Cancel Booking'),
              icon: Icons.cancel_outlined,
              variant: LuxuryButtonVariant.danger,
              isLoading: isCancelling,
              fullWidth: true,
              onPressed: () => _confirmAndCancelBooking(booking),
            ),
        ],
      ),
    );
  }
}
