import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/addon_prices.dart';
import 'package:hotel_mobile_app/core/network/api_exception.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/booking_price_calculator.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/core/widgets/ux_state_widgets.dart';
import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';
import 'package:hotel_mobile_app/features/admin/shell/admin_context_provider.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/booking/bookings_provider.dart';
import 'package:hotel_mobile_app/features/booking/bookings_repository.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_conflict_recovery_card.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_guest_and_stay_section.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_payment_and_summary.dart';
import 'package:hotel_mobile_app/features/booking/widgets/booking_room_header_and_selector.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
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
              BookingRoomsErrorBanner(
                errorMessage: roomsState.errorMessage!,
                isLoading: roomsState.isLoading,
                onRetry: () =>
                    ref.read(roomsProvider.notifier).loadRooms(force: true),
              ),
              const SizedBox(height: 12),
            ],
            if (_conflictMessage != null) ...[
              BookingConflictRecoveryCard(
                key: _conflictCardKey,
                conflictMessage: _conflictMessage!,
                conflictPayload: _conflictPayload,
                currentNights: breakdown.nights,
                onApplySuggestedDate: _applyConflictSuggestedDate,
                onSelectAlternativeRoom: _selectAlternativeRoom,
              ),
              const SizedBox(height: 16),
            ],
            if (isWalkIn) ...[
              BookingWalkInRoomSelectorCard(
                allRooms: allRooms,
                activeRoom: room,
                isSubmitting: _isSubmitting,
                onRoomSelected: (val) => setState(() {
                  _overrideRoom = null;
                  _selectedRoomId = val;
                  _refreshIdempotencyAndClearConflict();
                }),
              ),
              const SizedBox(height: 16),
            ],
            BookingSelectedRoomHeader(room: room),
            const SizedBox(height: 16),
            BookingGuestInfoSection(
              customerNameController: _customerNameController,
              phoneController: _phoneController,
              cccdController: _cccdController,
              dobController: _dobController,
              cccdFrontBase64: _cccdFrontBase64,
              cccdBackBase64: _cccdBackBase64,
              isWalkIn: isWalkIn,
              isSubmitting: _isSubmitting,
              onPickDob: () => _pickPersonalDate(
                _dobController,
                initialDate: DateTime(1995, 1, 1),
              ),
              onCccdFrontChanged: (val) =>
                  setState(() => _cccdFrontBase64 = val),
              onCccdBackChanged: (val) =>
                  setState(() => _cccdBackBase64 = val),
            ),
            const SizedBox(height: 16),
            BookingStayAndCalendarSection(
              roomId: room.id,
              checkIn: _checkIn,
              checkOut: _checkOut,
              nights: breakdown.nights,
              maxGuests: maxGuests,
              guestCount: safeGuestCount,
              dateError: _dateError,
              isSubmitting: _isSubmitting,
              minDate: isWalkIn ? null : todayIso,
              onPickCheckIn: () => _pickStayDate(isCheckIn: true),
              onPickCheckOut: () => _pickStayDate(isCheckIn: false),
              onGuestCountChanged: (val) => setState(() => _guestCount = val),
              onSelectCalendarRange: ({required checkIn, required checkOut}) {
                setState(() {
                  _checkIn = checkIn;
                  _checkOut = checkOut;
                  _dateError = null;
                  _refreshIdempotencyAndClearConflict();
                });
              },
            ),
            const SizedBox(height: 16),
            BookingAddonsSection(
              breakfast: _breakfast,
              pickup: _pickup,
              spa: _spa,
              isSubmitting: _isSubmitting,
              onBreakfastChanged: (val) => setState(() => _breakfast = val),
              onPickupChanged: (val) => setState(() => _pickup = val),
              onSpaChanged: (val) => setState(() => _spa = val),
            ),
            const SizedBox(height: 16),
            BookingPaymentPlanSection(
              isWalkIn: isWalkIn,
              isOnlineNoDeposit: isOnlineNoDeposit,
              depositPercent: _depositPercent,
              paymentMethod: _paymentMethod,
              isSubmitting: _isSubmitting,
              onDepositPercentChanged: (val) => setState(() {
                _depositPercent = val;
                if (!isWalkIn && val > 0) {
                  _paymentMethod = PaymentMethod.vietQr;
                }
              }),
              onPaymentMethodChanged: (val) =>
                  setState(() => _paymentMethod = val),
            ),
            const SizedBox(height: 16),
            BookingCostSummaryCard(breakdown: breakdown),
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
}
