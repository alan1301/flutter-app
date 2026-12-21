import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/booking_price_calculator.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/auth/widgets/cccd_upload_picker.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/booking/widgets/room_availability_calendar.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/booking_conflict_model.dart';
import 'package:hotel_mobile_app/models/booking_model.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/transaction_model.dart';
import 'package:intl/intl.dart';

/// Multi-section booking confirmation screen featuring an interactive per-room
/// calendar, guest count selector, `X-Idempotency-Key`, VietQR 10-minute hold
/// Saga initiation, and HTTP 409 conflict recovery.
class BookingFlowScreen extends ConsumerStatefulWidget {
  const BookingFlowScreen({
    required this.args,
    super.key,
  });

  final BookingFlowArgs args;

  @override
  ConsumerState<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends ConsumerState<BookingFlowScreen> {
  static const List<({int value, String label})> _depositOptions = [
    (value: 50, label: 'Đặt Cọc 50% (Đảm bảo giữ phòng 5 sao)'),
    (value: 100, label: 'Thanh Toán Toàn Bộ 100%'),
    (value: 0, label: 'Không Đặt Cọc – Thanh Toán Khi Trả Phòng (0%)'),
  ];

  static const List<({String value, String label})> _paymentOptions = [
    (value: PaymentMethod.vietQr, label: 'Chuyển Khoản VietQR (Quét mã)'),
    (value: PaymentMethod.creditCard, label: 'Thẻ Tín Dụng (Visa / Mastercard)'),
    (value: PaymentMethod.cash, label: 'Tiền Mặt Khi Check-in'),
  ];

  static const List<({String value, String label})>
      _onlineDepositPaymentOptions = [
    (value: PaymentMethod.vietQr, label: 'Chuyển Khoản VietQR (Quét mã)'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _conflictCardKey = GlobalKey();
  final _customerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cccdController = TextEditingController();
  final _dobController = TextEditingController();
  final _cccdDateController = TextEditingController();
  final _cccdPlaceController = TextEditingController();

  String? _cccdFrontBase64;
  String? _cccdBackBase64;
  String? _selectedRoomId;
  RoomModel? _overrideRoom;
  late String _checkIn;
  late String _checkOut;
  late int _guestCount;
  String? _dateError;

  bool _breakfast = false;
  bool _pickup = false;
  bool _spa = false;
  int _depositPercent = 50;
  String _paymentMethod = PaymentMethod.vietQr;
  bool _isSubmitting = false;

  String _idempotencyKey = generateUniqueBookingCode('IDEMP-');
  String? _conflictMessage;
  BookingConflictPayload? _conflictPayload;

  @override
  void initState() {
    super.initState();
    final roomsState = ref.read(roomsProvider);
    final allRooms = roomsState.rooms;
    final availableRooms = allRooms.where((r) => r.isAvailable).toList();
    _selectedRoomId = widget.args.room?.id ??
        (availableRooms.isNotEmpty
            ? availableRooms.first.id
            : (allRooms.isNotEmpty ? allRooms.first.id : null));

    if (widget.args.isWalkIn && !roomsState.hasLoaded) {
      Future.microtask(() => ref.read(roomsProvider.notifier).loadRooms());
    }

    if (!widget.args.isWalkIn) {
      final user = ref.read(authProvider).user;
      if (user != null) {
        _customerNameController.text = user.displayName.toUpperCase();
        _phoneController.text = user.phone ?? '';
        _cccdController.text = user.cccd ?? '';
        _dobController.text = DateFormatter.formatDate(user.dob, fallback: '');
        _cccdDateController.text =
            DateFormatter.formatDate(user.cccdDate, fallback: '');
        _cccdPlaceController.text = user.cccdPlace ?? '';
        _cccdFrontBase64 = user.cccdFront;
        _cccdBackBase64 = user.cccdBack;
      }
    }

    final defaultFilter = RoomsFilter.initial();
    final providedIn = widget.args.initialCheckIn;
    final providedOut = widget.args.initialCheckOut;
    if (providedIn != null &&
        providedOut != null &&
        RoomsFilter.isValidDateRange(providedIn, providedOut)) {
      _checkIn = providedIn;
      _checkOut = providedOut;
    } else {
      _checkIn = defaultFilter.checkIn;
      _checkOut = defaultFilter.checkOut;
    }

    final activeMax = widget.args.room?.maxGuests ?? 2;
    final requestedGuests = roomsState.filter.guests;
    _guestCount = requestedGuests.clamp(1, activeMax > 0 ? activeMax : 2);
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _phoneController.dispose();
    _cccdController.dispose();
    _dobController.dispose();
    _cccdDateController.dispose();
    _cccdPlaceController.dispose();
    super.dispose();
  }

  void _refreshIdempotencyAndClearConflict() {
    _idempotencyKey = generateUniqueBookingCode('IDEMP-');
    _conflictMessage = null;
    _conflictPayload = null;
  }

  RoomModel? _resolveActiveRoom(List<RoomModel> rooms) {
    if (_overrideRoom != null) return _overrideRoom;
    if (widget.args.isWalkIn) {
      if (_selectedRoomId != null) {
        for (final r in rooms) {
          if (r.id == _selectedRoomId) return r;
        }
      }
      if (widget.args.room != null) return widget.args.room;
      for (final r in rooms) {
        if (r.isAvailable) return r;
      }
      return rooms.isNotEmpty ? rooms.first : null;
    }
    return widget.args.room ?? (rooms.isNotEmpty ? rooms.first : null);
  }

  BookingPriceBreakdown _computeBreakdown(RoomModel room) {
    return BookingPriceCalculator.calculate(
      roomPrice: room.price,
      checkIn: _checkIn,
      checkOut: _checkOut,
      breakfast: _breakfast,
      pickup: _pickup,
      spa: _spa,
      depositPercent: _depositPercent.toDouble(),
    );
  }

  Future<void> _pickStayDate({required bool isCheckIn}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentText = isCheckIn ? _checkIn : _checkOut;
    final parsed = DateTime.tryParse(currentText);
    final firstDate = today;
    final lastDate = today.add(const Duration(days: 730));
    final fallbackInitial =
        isCheckIn ? today : today.add(const Duration(days: 1));
    final initialDate = (parsed != null &&
            !parsed.isBefore(firstDate) &&
            !parsed.isAfter(lastDate))
        ? parsed
        : fallbackInitial;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;
    final formatted = RoomsFilter.formatIsoDate(picked);
    setState(() {
      if (isCheckIn) {
        _checkIn = formatted;
      } else {
        _checkOut = formatted;
      }
      _dateError = RoomsFilter.isValidDateRange(_checkIn, _checkOut)
          ? null
          : 'Ngày trả phòng phải sau ngày nhận phòng.';
      _refreshIdempotencyAndClearConflict();
    });
  }

  Future<void> _pickPersonalDate(
    TextEditingController controller, {
    required DateTime initialDate,
  }) async {
    final now = DateTime.now();
    final firstDate = DateTime(1920, 1, 1);
    final parsed = DateFormatter.tryParseFlexible(controller.text);
    final safeInitial =
        parsed != null && !parsed.isBefore(firstDate) && !parsed.isAfter(now)
            ? parsed
            : initialDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        controller.text = DateFormatter.formatDateObj(picked);
      });
    }
  }

  void _applyConflictSuggestedDate(String nextAvailableDate, int currentNights) {
    final nights = currentNights > 0 ? currentNights : 1;
    final nextCheckOut = RoomsFilter.addDaysToIso(nextAvailableDate, nights);
    setState(() {
      _checkIn = nextAvailableDate;
      _checkOut = nextCheckOut;
      _dateError = null;
      _refreshIdempotencyAndClearConflict();
    });
    ToastHelper.info(
      context,
      'Đã chuyển ngày sang ${DateFormatter.formatRange(nextAvailableDate, nextCheckOut)} ($nights đêm).',
      title: 'Cập nhật ngày nhận phòng',
    );
  }

  void _selectAlternativeRoom(RoomModel altRoom) {
    setState(() {
      _overrideRoom = altRoom;
      _selectedRoomId = altRoom.id;
      final maxG = altRoom.maxGuests > 0 ? altRoom.maxGuests : 2;
      if (_guestCount > maxG) {
        _guestCount = maxG;
      }
      _refreshIdempotencyAndClearConflict();
    });
    ToastHelper.info(
      context,
      'Đã chuyển sang Phòng ${altRoom.id} - ${altRoom.name}.',
      title: 'Đã chọn phòng thay thế',
    );
  }

  Future<void> _submitBooking(RoomModel room) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (!RoomsFilter.isValidDateRange(_checkIn, _checkOut)) {
      const errorMsg = 'Ngày trả phòng phải sau ngày nhận phòng.';
      setState(() => _dateError = errorMsg);
      ToastHelper.error(context, errorMsg, title: 'Ngày không hợp lệ');
      return;
    }

    final currentUser = ref.read(authProvider).user;
    final breakdown = _computeBreakdown(room);
    final selectedAddons = <String>[
      if (_breakfast) AddonPrices.breakfastMichelin,
      if (_pickup) AddonPrices.airportPickup,
      if (_spa) AddonPrices.lotusSpa,
    ];

    final now = DateTime.now();
    final bookingId = generateUniqueBookingCode('BK-');
    final isWalkIn = widget.args.isWalkIn;
    final isOnlineNoDeposit = !isWalkIn && _depositPercent == 0;
    final resolvedPaymentPlan = _depositPercent == 0
        ? 'PAY_AT_HOTEL'
        : (_depositPercent == 100 ? 'PREPAID_100' : 'DEPOSIT_50');
    final resolvedDepositMethod = isWalkIn
        ? _paymentMethod
        : (isOnlineNoDeposit ? PaymentMethod.payAtHotel : PaymentMethod.vietQr);
    final resolvedDepositAmount =
        isOnlineNoDeposit ? 0.0 : breakdown.depositNeeded;
    final initialPaidAmount = isWalkIn ? breakdown.depositNeeded : 0.0;
    final initialRemainingAmount = isWalkIn
        ? math.max(0.0, breakdown.grandTotal - initialPaidAmount)
        : breakdown.grandTotal;

    final booking = BookingModel(
      id: bookingId,
      userId: isWalkIn ? null : currentUser?.id,
      username: isWalkIn ? null : currentUser?.username,
      customerName: _customerNameController.text.trim().toUpperCase(),
      phone: _phoneController.text.trim(),
      cccd: _cccdController.text.trim(),
      cccdDate: DateFormatter.toIsoDate(_cccdDateController.text),
      cccdPlace: _cccdPlaceController.text.trim(),
      dob: DateFormatter.toIsoDate(_dobController.text),
      cccdFront: _cccdFrontBase64,
      cccdBack: _cccdBackBase64,
      roomId: room.id,
      roomName: room.name,
      checkIn: _checkIn,
      checkOut: _checkOut,
      nights: breakdown.nights,
      addons: selectedAddons,
      minibar: 0.0,
      totalAmount: breakdown.grandTotal,
      depositAmount: resolvedDepositAmount,
      depositMethod: resolvedDepositMethod,
      paymentPlan: resolvedPaymentPlan,
      paidAmount: initialPaidAmount,
      remainingAmount: initialRemainingAmount,
      status: isWalkIn ? BookingStatus.checkedIn : BookingStatus.pendingCheckIn,
      createdAt: DateFormat('dd/MM/yyyy HH:mm').format(now),
      createdAtInstant: now.toUtc(),
      guestCount: _guestCount,
    );

    setState(() {
      _isSubmitting = true;
      _conflictMessage = null;
      _conflictPayload = null;
    });

    try {
      final bookingsRepo = ref.read(bookingsRepositoryProvider);
      final savedBooking = await bookingsRepo.createBooking(
        booking,
        idempotencyKey: _idempotencyKey,
      );

      if (isWalkIn && breakdown.depositNeeded > 0) {
        final effectiveDeposit = savedBooking.depositAmount > 0
            ? savedBooking.depositAmount
            : breakdown.depositNeeded;
        final staffName =
            ref.read(adminContextProvider).effectiveStaff?.displayName ??
                currentUser?.displayName ??
                'Nhân viên lễ tân';
        final tx = TransactionModel(
          id: generateUniqueBookingCode('TX-'),
          bookingId: savedBooking.id,
          customerName: savedBooking.customerName,
          type: 'Thu cọc trực tiếp phòng ${room.id}',
          method: _paymentMethod,
          amount: effectiveDeposit,
          date: DateFormat('dd/MM/yyyy HH:mm').format(now),
          year: now.year,
          month: now.month,
          staff: staffName,
          status: TransactionStatus.completed,
          createdAtInstant: now.toUtc(),
        );
        await bookingsRepo.createTransaction(tx);
      }

      final hasAdminAccess = ref.read(authProvider).hasAdminAccess;
      await Future.wait([
        ref.read(roomsProvider.notifier).refresh().catchError((_) {}),
        ref.read(bookingsProvider.notifier).refresh().catchError((_) {}),
        if (hasAdminAccess)
          ref
              .read(transactionsProvider.notifier)
              .refresh()
              .catchError((_) {}),
      ]);
      if (!mounted) return;

      if (savedBooking.isHolding && savedBooking.depositAmount > 0) {
        ToastHelper.info(
          context,
          'Đã giữ chỗ Phòng ${room.id} trong 10 phút (${savedBooking.id}). Vui lòng quét mã VietQR để hoàn tất.',
          title: 'Đang giữ chỗ VietQR',
        );
        context.push(
          AppRoutes.vietQrPayment,
          extra: PendingVietQrBooking(booking: savedBooking, room: room),
        );
      } else if (isWalkIn) {
        ToastHelper.success(
          context,
          'Check-in Walk-in hoàn tất! Mã đơn: ${savedBooking.id} (Phòng ${room.id}).',
          title: 'Walk-in ${savedBooking.id}',
        );
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          if (router.canPop()) {
            router.pop(savedBooking);
          } else {
            router.go(AppRoutes.admin);
          }
        } else if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(savedBooking);
        }
      } else {
        ToastHelper.success(
          context,
          'Đặt phòng thành công! Mã đơn của quý khách: ${savedBooking.id}.',
          title: 'Đặt phòng ${savedBooking.id}',
        );
        context.go(AppRoutes.myBookings);
      }
    } on BookingConflictApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _conflictMessage = e.message;
        _conflictPayload = e.conflict;
      });
      ToastHelper.error(context, e.message, title: 'Trùng lịch đặt phòng');
      ref.read(roomsProvider.notifier).loadAvailability();
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        final ctx = _conflictCardKey.currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ToastHelper.error(context, e.message, title: 'Đặt phòng thất bại');
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        'Không thể hoàn tất đặt phòng lúc này. Vui lòng thử lại.',
        title: 'Đặt phòng thất bại',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomsState = ref.watch(roomsProvider);
    final allRooms = roomsState.rooms;
    final room = _resolveActiveRoom(allRooms);
    if (room == null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          title: Text(
            widget.args.isWalkIn ? 'ĐẶT PHÒNG WALK-IN' : 'XÁC NHẬN ĐẶT PHÒNG',
          ),
        ),
        body: Center(
          child: roomsState.isLoading && !roomsState.hasLoaded
              ? const CircularProgressIndicator(color: AppColors.primary)
              : roomsState.errorMessage != null
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: LuxuryErrorRetryCard(
                        key: const Key('booking_flow_rooms_error'),
                        buttonKey: const Key('booking_flow_rooms_retry_btn'),
                        title: 'Không thể tải danh sách phòng',
                        message: roomsState.errorMessage!,
                        onRetry: () => ref
                            .read(roomsProvider.notifier)
                            .loadRooms(force: true),
                      ),
                    )
                  : const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Hiện chưa có phòng khả dụng để thực hiện đặt phòng.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 15,
                        ),
                      ),
                    ),
        ),
      );
    }

    final breakdown = _computeBreakdown(room);
    final isWalkIn = widget.args.isWalkIn;
    final isOnlineNoDeposit = !isWalkIn && _depositPercent == 0;
    final needsVietQr =
        !isWalkIn && _depositPercent > 0 && breakdown.depositNeeded > 0;
    final availablePaymentOptions =
        isWalkIn ? _paymentOptions : _onlineDepositPaymentOptions;
    final dropdownPaymentMethod =
        availablePaymentOptions.any((opt) => opt.value == _paymentMethod)
            ? _paymentMethod
            : availablePaymentOptions.first.value;
    final maxGuests = room.maxGuests > 0 ? room.maxGuests : 2;
    final safeGuestCount = _guestCount.clamp(1, maxGuests);
    final todayIso = RoomsFilter.formatIsoDate(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(isWalkIn ? 'ĐẶT PHÒNG WALK-IN' : 'XÁC NHẬN ĐẶT PHÒNG'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            if (roomsState.errorMessage != null) ...[
              Container(
                key: const Key('booking_flow_rooms_error_banner'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 18,
                      color: AppColors.dangerDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        roomsState.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.dangerDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('booking_flow_rooms_banner_retry_btn'),
                      onPressed: roomsState.isLoading
                          ? null
                          : () => ref
                              .read(roomsProvider.notifier)
                              .loadRooms(force: true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.dangerDark,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_conflictMessage != null) ...[
              _buildConflictRecoveryCard(
                context: context,
                currentNights: breakdown.nights,
              ),
              const SizedBox(height: 16),
            ],
            if (isWalkIn) ...[
              _buildWalkInRoomSelectorCard(allRooms, room),
              const SizedBox(height: 16),
            ],
            _buildSelectedRoomHeader(context, room),
            const SizedBox(height: 16),
            _buildSectionCard(
              title: '1. Thông Tin Khách Hàng & Định Danh CCCD',
              icon: Icons.badge_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    key: const Key('booking_customer_name_field'),
                    controller: _customerNameController,
                    enabled: !_isSubmitting,
                    inputFormatters: [UpperCaseTextFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Tên quý khách (In hoa như CCCD) *',
                      prefixIcon: Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập họ tên khách hàng.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('booking_phone_field'),
                    controller: _phoneController,
                    enabled: !_isSubmitting,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại liên hệ *',
                      prefixIcon: Icon(
                        Icons.phone_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    validator: (v) =>
                        FormValidators.validateVnPhone(v, required: true),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('booking_cccd_field'),
                          controller: _cccdController,
                          enabled: !_isSubmitting,
                          decoration: const InputDecoration(
                            labelText: 'Số CCCD / Hộ chiếu *',
                            prefixIcon: Icon(
                              Icons.credit_card_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          validator: (v) =>
                              FormValidators.validateCccd(v, required: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          key: const Key('booking_dob_field'),
                          controller: _dobController,
                          readOnly: true,
                          enabled: !_isSubmitting,
                          onTap: () => _pickPersonalDate(
                            _dobController,
                            initialDate: DateTime(1995, 1, 1),
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Ngày sinh',
                            hintText: 'dd/MM/yyyy',
                            prefixIcon: Icon(
                              Icons.cake_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isWalkIn
                        ? 'Ảnh chụp CCCD đối chiếu (tùy chọn khi nhận phòng trực tiếp):'
                        : 'Ảnh chụp CCCD đối chiếu (tự động đồng bộ từ hồ sơ):',
                    style: const TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: CccdUploadPicker(
                          key: const Key('booking_cccd_front_picker'),
                          label: 'CCCD Mặt Trước',
                          imageBase64: _cccdFrontBase64,
                          enabled: !_isSubmitting,
                          onImageChanged: (val) =>
                              setState(() => _cccdFrontBase64 = val),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CccdUploadPicker(
                          key: const Key('booking_cccd_back_picker'),
                          label: 'CCCD Mặt Sau',
                          imageBase64: _cccdBackBase64,
                          enabled: !_isSubmitting,
                          onImageChanged: (val) =>
                              setState(() => _cccdBackBase64 = val),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildSectionCard(
              title: '2. Thời Gian Lưu Trú & Lịch Phòng Trống',
              icon: Icons.calendar_month_rounded,
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppColors.radiusFull),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: Text(
                  '${breakdown.nights} đêm',
                  style: AppTheme.monoStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StayDateTile(
                          key: const Key('booking_checkin_field'),
                          label: 'Ngày nhận phòng',
                          value: DateFormatter.formatDate(_checkIn),
                          icon: Icons.event_available_rounded,
                          onTap: _isSubmitting
                              ? null
                              : () => _pickStayDate(isCheckIn: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StayDateTile(
                          key: const Key('booking_checkout_field'),
                          label: 'Ngày trả phòng',
                          value: DateFormatter.formatDate(_checkOut),
                          icon: Icons.event_busy_rounded,
                          onTap: _isSubmitting
                              ? null
                              : () => _pickStayDate(isCheckIn: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    key: const Key('booking_guest_count_selector'),
                    initialValue: safeGuestCount,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Số khách lưu trú (tối đa $maxGuests khách)',
                      prefixIcon: const Icon(
                        Icons.group_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    items: List.generate(maxGuests, (idx) => idx + 1)
                        .map(
                          (count) => DropdownMenuItem<int>(
                            value: count,
                            child: Text(
                              '$count khách',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _guestCount = val);
                            }
                          },
                  ),
                  if (_dateError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _dateError!,
                      style: const TextStyle(
                        color: AppColors.statusOccupiedText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  RoomAvailabilityCalendar(
                    roomId: room.id,
                    checkIn: _checkIn,
                    checkOut: _checkOut,
                    minDate: isWalkIn ? null : todayIso,
                    onSelectRange: ({required checkIn, required checkOut}) {
                      setState(() {
                        _checkIn = checkIn;
                        _checkOut = checkOut;
                        _dateError = null;
                        _refreshIdempotencyAndClearConflict();
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildSectionCard(
              title: '3. Dịch Vụ Gia Tăng 5 Sao',
              icon: Icons.room_service_rounded,
              child: Column(
                children: [
                  _AddonCheckboxTile(
                    key: const Key('booking_addon_breakfast'),
                    title: AddonPrices.breakfastMichelin,
                    subtitle: '+200.000 ₫ / đêm',
                    value: _breakfast,
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _breakfast = v ?? false),
                  ),
                  const Divider(),
                  _AddonCheckboxTile(
                    key: const Key('booking_addon_pickup'),
                    title: AddonPrices.airportPickup,
                    subtitle: '+450.000 ₫ (trọn gói)',
                    value: _pickup,
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _pickup = v ?? false),
                  ),
                  const Divider(),
                  _AddonCheckboxTile(
                    key: const Key('booking_addon_spa'),
                    title: AddonPrices.lotusSpa,
                    subtitle: '+600.000 ₫ (trọn gói)',
                    value: _spa,
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _spa = v ?? false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildSectionCard(
              title: '4. Mức Cọc & Phương Thức Thanh Toán',
              icon: Icons.payments_rounded,
              borderColor: AppColors.primaryBorder,
              child: Column(
                children: [
                  DropdownButtonFormField<int>(
                    key: const Key('booking_deposit_selector'),
                    initialValue: _depositPercent,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Mức đặt cọc',
                      prefixIcon: Icon(
                        Icons.percent_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    items: _depositOptions
                        .map(
                          (opt) => DropdownMenuItem<int>(
                            value: opt.value,
                            child: Text(
                              opt.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() {
                                _depositPercent = val;
                                if (!isWalkIn && val > 0) {
                                  _paymentMethod = PaymentMethod.vietQr;
                                }
                              });
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  if (isOnlineNoDeposit)
                    Container(
                      key: const Key('booking_pay_at_hotel_notice'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(
                          AppColors.radiusControl,
                        ),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Thanh toán 0 ₫ hôm nay — thanh toán toàn bộ khi trả phòng tại khách sạn',
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      key: const Key('booking_payment_method_selector'),
                      initialValue: dropdownPaymentMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Phương thức thanh toán cọc',
                        prefixIcon: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      items: availablePaymentOptions
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt.value,
                              child: Text(
                                opt.label,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _isSubmitting
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _paymentMethod = val);
                              }
                            },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildSummaryCard(breakdown),
            const SizedBox(height: 20),
            LuxuryButton(
              key: const Key('booking_submit_btn'),
              label: isWalkIn
                  ? 'Xác Nhận Walk-in & Check-in Ngay'
                  : (needsVietQr
                      ? 'Tiến hành đặt phòng & Nhận mã QR'
                      : 'Xác Nhận Đặt Phòng'),
              icon: isWalkIn
                  ? Icons.how_to_reg_rounded
                  : (needsVietQr
                      ? Icons.qr_code_2_rounded
                      : Icons.check_circle_rounded),
              variant: LuxuryButtonVariant.gold,
              isLoading: _isSubmitting,
              fullWidth: true,
              onPressed: () => _submitBooking(room),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConflictRecoveryCard({
    required BuildContext context,
    required int currentNights,
  }) {
    final conflict = _conflictPayload;
    final altRooms = (conflict?.alternativeRooms ?? const <RoomModel>[])
        .take(3)
        .toList(growable: false);

    return Container(
      key: _conflictCardKey,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusOccupiedBg,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: const Color(0xFFFCA5A5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_busy_rounded,
                color: AppColors.statusOccupiedText,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Phòng bị trùng lịch đặt phòng',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.statusOccupiedText,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _conflictMessage!,
            style: const TextStyle(
              color: AppColors.statusOccupiedText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (conflict != null && conflict.conflictingDates.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: conflict.conflictingDates
                  .map(
                    (d) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        DateFormatter.formatDate(d),
                        style: AppTheme.monoStyle(
                          fontSize: 11,
                          color: AppColors.statusOccupiedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (conflict?.nextAvailableDate != null) ...[
            const SizedBox(height: 12),
            LuxuryButton(
              key: const Key('booking_conflict_apply_date_btn'),
              label:
                  'Đổi sang ngày trống gần nhất (${DateFormatter.formatDate(conflict!.nextAvailableDate)})',
              icon: Icons.event_repeat_rounded,
              variant: LuxuryButtonVariant.gold,
              isSmall: true,
              fullWidth: true,
              onPressed: () => _applyConflictSuggestedDate(
                conflict.nextAvailableDate!,
                currentNights,
              ),
            ),
          ],
          if (altRooms.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Phòng trống thay thế cùng thời gian:',
              style: TextStyle(
                color: AppColors.onSurface,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final alt in altRooms)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Phòng ${alt.id} • ${alt.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${alt.type} · ${CurrencyFormatter.formatVND(alt.price)}/đêm',
                            style: AppTheme.monoStyle(
                              fontSize: 11.5,
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    LuxuryButton(
                      key: Key('booking_conflict_alt_room_${alt.id}'),
                      label: 'Chọn phòng này',
                      variant: LuxuryButtonVariant.outlineGold,
                      isSmall: true,
                      onPressed: () => _selectAlternativeRoom(alt),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildWalkInRoomSelectorCard(
    List<RoomModel> allRooms,
    RoomModel activeRoom,
  ) {
    final availableRooms = allRooms.where((r) => r.isAvailable).toList();
    final baseList = availableRooms.isNotEmpty ? availableRooms : allRooms;
    final options = <RoomModel>[
      if (!baseList.any((r) => r.id == activeRoom.id)) activeRoom,
      ...baseList,
    ];

    return _buildSectionCard(
      title: 'Chọn Phòng Walk-in Cho Khách',
      icon: Icons.meeting_room_rounded,
      borderColor: AppColors.primaryBorder,
      child: DropdownButtonFormField<String>(
        key: const Key('walkin_room_selector'),
        initialValue: activeRoom.id,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Phòng lưu trú',
          prefixIcon: Icon(
            Icons.vpn_key_rounded,
            color: AppColors.primary,
          ),
        ),
        items: options
            .map(
              (r) => DropdownMenuItem<String>(
                value: r.id,
                child: Text(
                  'Phòng ${r.id} - ${r.name} (${CurrencyFormatter.formatVND(r.price)}/đêm)${!r.isAvailable ? ' [${r.status}]' : ''}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            )
            .toList(growable: false),
        onChanged: _isSubmitting
            ? null
            : (val) {
                if (val != null) {
                  setState(() {
                    _overrideRoom = null;
                    _selectedRoomId = val;
                    _refreshIdempotencyAndClearConflict();
                  });
                }
              },
      ),
    );
  }

  Widget _buildSelectedRoomHeader(BuildContext context, RoomModel room) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: RoomImageView(
                imageSource: room.image,
                width: 96,
                height: 76,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.type.toUpperCase(),
                    style: AppTheme.monoStyle(
                      fontSize: 11,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${room.name} (Phòng ${room.id})',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${CurrencyFormatter.formatVND(room.price)} / đêm',
                    style: AppTheme.monoStyle(
                      fontSize: 13.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
    Color? borderColor,
  }) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        side: BorderSide(color: borderColor ?? AppColors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BookingPriceBreakdown breakdown) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Tóm Tắt Chi Phí Dự Kiến',
                  style: TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SummaryRow(
              label: 'Thời gian lưu trú',
              value: '${breakdown.nights} đêm',
              isStrong: true,
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Tiền phòng gốc',
              value: CurrencyFormatter.formatVND(breakdown.roomPriceTotal),
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Phí dịch vụ gia tăng',
              value: CurrencyFormatter.formatVND(breakdown.addonTotal),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            _SummaryRow(
              label: 'Tổng giá trị đơn phòng',
              value: CurrencyFormatter.formatVND(breakdown.grandTotal),
              isStrong: true,
              valueColor: AppColors.onSurface,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppColors.radiusControl),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Số Tiền Cần Đặt Cọc Ngay:',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.formatVND(breakdown.depositNeeded),
                    key: const Key('booking_deposit_amount_text'),
                    style: AppTheme.monoStyle(
                      fontSize: 17,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _SummaryRow(
              label: 'Còn lại thanh toán khi trả phòng',
              value: CurrencyFormatter.formatVND(breakdown.remainingAmount),
            ),
          ],
        ),
      ),
    );
  }
}

class _StayDateTile extends StatelessWidget {
  const _StayDateTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppColors.radiusControl),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.primary, size: 18),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: 13,
            color: AppColors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AddonCheckboxTile extends StatelessWidget {
  const _AddonCheckboxTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.primary,
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.onSurface,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.monoStyle(
          fontSize: 12,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isStrong = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isStrong;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 13.5,
          ),
        ),
        Text(
          value,
          style: AppTheme.monoStyle(
            fontSize: isStrong ? 14.5 : 13.5,
            color: valueColor ?? AppColors.onSurface,
            fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
