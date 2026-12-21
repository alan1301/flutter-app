import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Architectural Light Luxury customer Explore screen featuring availability search,
/// room category chips, live date-range availability summary, RoomCard list, and Amenities Bento.
class ExploreHomeScreen extends ConsumerStatefulWidget {
  const ExploreHomeScreen({super.key});

  @override
  ConsumerState<ExploreHomeScreen> createState() => _ExploreHomeScreenState();
}

class _ExploreHomeScreenState extends ConsumerState<ExploreHomeScreen> {
  static const List<({String value, String label})> _roomTypeOptions = [
    (value: RoomFilterType.all, label: 'Tất cả hạng phòng'),
    (value: RoomFilterType.standard, label: 'Standard Deluxe'),
    (value: RoomFilterType.superior, label: 'Superior Ocean'),
    (value: RoomFilterType.suite, label: 'Executive Suite'),
    (value: RoomFilterType.villa, label: 'Presidential Villa'),
  ];

  static const List<({int value, String label})> _guestOptions = [
    (value: 1, label: '1 Khách'),
    (value: 2, label: '2 Khách (Cặp đôi)'),
    (value: 4, label: '4 Khách (Gia đình)'),
    (value: 6, label: '6+ Khách'),
  ];

  static const List<({String value, String label})> _chipOptions = [
    (value: RoomFilterType.all, label: 'Tất Cả'),
    (value: RoomFilterType.standard, label: 'Standard'),
    (value: RoomFilterType.superior, label: 'Superior'),
    (value: RoomFilterType.suite, label: 'Suite'),
    (value: RoomFilterType.villa, label: 'Villa'),
  ];

  final GlobalKey _roomsSectionKey = GlobalKey();
  late String _draftCheckIn;
  late String _draftCheckOut;
  late String _draftRoomType;
  late int _draftGuests;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final filter = ref.read(roomsProvider).filter;
    _draftCheckIn = filter.checkIn;
    _draftCheckOut = filter.checkOut;
    _draftRoomType = filter.roomType;
    _draftGuests = filter.guests;

    Future.microtask(() {
      if (mounted) {
        ref.read(roomsProvider.notifier).loadRooms();
      }
    });
  }

  Future<void> _pickDate({required bool isCheckIn}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentText = isCheckIn ? _draftCheckIn : _draftCheckOut;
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
        _draftCheckIn = formatted;
      } else {
        _draftCheckOut = formatted;
      }
      _dateError = RoomsFilter.isValidDateRange(_draftCheckIn, _draftCheckOut)
          ? null
          : 'Ngày trả phòng phải sau ngày nhận phòng.';
    });
  }

  void _handleSearch() {
    final error = ref.read(roomsProvider.notifier).applySearch(
          checkIn: _draftCheckIn,
          checkOut: _draftCheckOut,
          roomType: _draftRoomType,
          guests: _draftGuests,
        );
    if (error != null) {
      setState(() => _dateError = error);
      ToastHelper.error(context, error, title: 'Ngày không hợp lệ');
      return;
    }

    setState(() => _dateError = null);
    ToastHelper.info(
      context,
      'Đã cập nhật danh sách các phòng khả dụng.',
      title: 'Tìm kiếm thành công',
    );
    final targetContext = _roomsSectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleChipSelected(String roomType) {
    setState(() => _draftRoomType = roomType);
    ref.read(roomsProvider.notifier).setRoomType(roomType);
  }

  Future<void> _handleApplySuggestedDate(String nextDate, int nights) async {
    await ref
        .read(roomsProvider.notifier)
        .applySuggestedDates(nextDate, nights: nights);
    if (!mounted) return;
    final updated = ref.read(roomsProvider).filter;
    setState(() {
      _draftCheckIn = updated.checkIn;
      _draftCheckOut = updated.checkOut;
      _dateError = null;
    });
    ToastHelper.info(
      context,
      'Đã chuyển lịch tìm kiếm sang ${DateFormatter.formatRange(updated.checkIn, updated.checkOut)}.',
      title: 'Đã cập nhật ngày gợi ý',
    );
  }

  bool _isRoomBookable(RoomModel room) {
    final raw = room.availabilityState?.trim().toUpperCase();
    if (raw != null && raw.isNotEmpty) {
      return raw == RoomAvailabilityState.available;
    }
    return room.isAvailable;
  }

  void _handleBookRoom(RoomModel room, {bool allowCalendarInspect = false}) {
    final authState = ref.read(authProvider);
    if (!authState.isAuthenticated) {
      ToastHelper.info(
        context,
        'Vui lòng đăng nhập hoặc đăng ký kèm CCCD để đặt phòng.',
        title: 'Yêu cầu đăng nhập',
      );
      context.push(AppRoutes.login);
      return;
    }

    if (!allowCalendarInspect && !_isRoomBookable(room)) {
      ToastHelper.error(
        context,
        'Phòng này hiện không còn khả dụng trong khoảng ngày đã chọn.',
        title: 'Thông báo',
      );
      return;
    }

    final filter = ref.read(roomsProvider).filter;
    context.push(
      AppRoutes.bookingFlow,
      extra: BookingFlowArgs(
        room: room,
        initialCheckIn: filter.checkIn,
        initialCheckOut: filter.checkOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final roomsState = ref.watch(roomsProvider);
    final user = authState.user;
    final filteredRooms = roomsState.filteredRooms;

    final availableCount = filteredRooms.where(_isRoomBookable).length;
    final nightsCount = RoomsFilter.daysBetweenIso(
      roomsState.filter.checkIn,
      roomsState.filter.checkOut,
    );
    final safeNights = nightsCount > 0 ? nightsCount : 1;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          _buildTopBar(
            context: context,
            authState: authState,
            user: user,
          ),
          Expanded(
            child: LuxuryRefreshIndicator(
              onRefresh: () => ref.read(roomsProvider.notifier).refresh(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeroAndSearch(
                      context: context,
                      authState: authState,
                      user: user,
                    ),
                  ),
            SliverToBoxAdapter(
              child: Padding(
                key: _roomsSectionKey,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'BỘ SƯU TẬP PHÒNG NGHỈ',
                          style: AppTheme.monoStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                        if (roomsState.hasLoaded)
                          Text(
                            '${filteredRooms.length} phòng',
                            style: AppTheme.monoStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Không Gian Nghỉ Dưỡng Hoàn Mỹ',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.onSurface,
                                fontSize: 22,
                              ),
                    ),
                    const SizedBox(height: 10),
                    _buildDateRangeSummaryBar(
                      roomsState: roomsState,
                      nights: safeNights,
                      availableCount: availableCount,
                      totalCount: filteredRooms.length,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _chipOptions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final option = _chipOptions[index];
                    final isSelected =
                        roomsState.filter.roomType == option.value;
                    return ChoiceChip(
                      key: Key('explore_chip_${option.value}'),
                      label: Text(option.label),
                      selected: isSelected,
                      onSelected: (_) => _handleChipSelected(option.value),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.hairline,
                        width: 1,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.onSurface,
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                      ),
                      showCheckmark: false,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ..._buildRoomsContentSlivers(
              context: context,
              roomsState: roomsState,
              filteredRooms: filteredRooms,
            ),
            SliverToBoxAdapter(
              child: _buildAmenitiesBento(context),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeSummaryBar({
    required RoomsState roomsState,
    required int nights,
    required int availableCount,
    required int totalCount,
  }) {
    final filter = roomsState.filter;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.date_range_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '${DateFormatter.formatRange(filter.checkIn, filter.checkOut)} ($nights đêm) · ${filter.guests} khách',
                style: AppTheme.monoStyle(
                  fontSize: 11.5,
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: roomsState.isLoadingAvailability
                  ? AppColors.statusInfoBg
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppColors.radiusFull),
            ),
            child: Text(
              roomsState.isLoadingAvailability
                  ? 'Đang kiểm tra lịch trống...'
                  : '$availableCount/$totalCount phòng còn trống',
              style: TextStyle(
                color: roomsState.isLoadingAvailability
                    ? AppColors.statusInfoText
                    : AppColors.primary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required AuthState authState,
    required UserModel? user,
  }) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            alignment: Alignment.center,
            child: const BrandLogo(width: 24, height: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'GRAND HOTEL & RESORTS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.goldTitleStyle(
                fontSize: 14.5,
                color: AppColors.onSurface,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (!authState.isAuthenticated)
            LuxuryButton(
              key: const Key('explore_login_btn'),
              label: 'Đăng nhập',
              variant: LuxuryButtonVariant.outlineGold,
              isSmall: true,
              onPressed: () => context.push(AppRoutes.login),
            )
          else ...[
            if (authState.hasAdminAccess) ...[
              LuxuryButton(
                key: const Key('explore_admin_switch_btn'),
                label: 'Quản trị',
                icon: Icons.admin_panel_settings_rounded,
                variant: LuxuryButtonVariant.gold,
                isSmall: true,
                onPressed: () => context.go(AppRoutes.admin),
              ),
              const SizedBox(width: 8),
            ],
            _UserAvatarShortcut(
              key: const Key('explore_user_avatar_btn'),
              user: user!,
              onTap: () => context.push(AppRoutes.profile),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroAndSearch({
    required BuildContext context,
    required AuthState authState,
    required UserModel? user,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '01 ĐẠI LỘ HOÀNG GIA · HỆ THỐNG LƯU TRÚ 5 SAO',
                      style: AppTheme.monoStyle(
                        fontSize: 10.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      user != null
                          ? 'Xin chào, ${user.displayName}'
                          : 'Trải Nghiệm Kỳ Nghỉ 5 Sao',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppColors.onSurface,
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                              ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kiểm tra lịch trống theo ngày thực tế, giữ chỗ VietQR tức thì và quản lý hành trình lưu trú chuẩn 5 sao.',
                      style: TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppColors.radiusCard),
                  side: const BorderSide(color: AppColors.hairline),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 290;
                      final checkInField = _DateSelectorField(
                        key: const Key('explore_checkin_field'),
                        label: 'Ngày nhận phòng',
                        value: DateFormatter.formatDate(_draftCheckIn),
                        icon: Icons.event_available_rounded,
                        onTap: () => _pickDate(isCheckIn: true),
                      );
                      final checkOutField = _DateSelectorField(
                        key: const Key('explore_checkout_field'),
                        label: 'Ngày trả phòng',
                        value: DateFormatter.formatDate(_draftCheckOut),
                        icon: Icons.event_busy_rounded,
                        onTap: () => _pickDate(isCheckIn: false),
                      );
                      final roomTypeField = InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Hạng phòng',
                          prefixIcon: Icon(
                            Icons.bed_rounded,
                            color: AppColors.primary,
                            size: 19,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            key: const Key('explore_room_type_dropdown'),
                            value: _draftRoomType,
                            isExpanded: true,
                            isDense: true,
                            items: _roomTypeOptions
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
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _draftRoomType = value);
                              }
                            },
                          ),
                        ),
                      );
                      final guestsField = InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Số khách',
                          prefixIcon: Icon(
                            Icons.group_rounded,
                            color: AppColors.primary,
                            size: 19,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            key: const Key('explore_guests_dropdown'),
                            value: _draftGuests,
                            isExpanded: true,
                            isDense: true,
                            items: _guestOptions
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
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _draftGuests = value);
                              }
                            },
                          ),
                        ),
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isCompact) ...[
                            checkInField,
                            const SizedBox(height: 12),
                            checkOutField,
                          ] else
                            Row(
                              children: [
                                Expanded(child: checkInField),
                                const SizedBox(width: 10),
                                Expanded(child: checkOutField),
                              ],
                            ),
                          const SizedBox(height: 12),
                          if (isCompact) ...[
                            roomTypeField,
                            const SizedBox(height: 12),
                            guestsField,
                          ] else
                            Row(
                              children: [
                                Expanded(child: roomTypeField),
                                const SizedBox(width: 10),
                                Expanded(child: guestsField),
                              ],
                            ),
                          if (_dateError != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.statusOccupiedBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: AppColors.statusOccupiedText,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _dateError!,
                                      style: const TextStyle(
                                        color: AppColors.statusOccupiedText,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          LuxuryButton(
                            key: const Key('explore_search_btn'),
                            label: 'Tìm Phòng',
                            icon: Icons.search_rounded,
                            variant: LuxuryButtonVariant.gold,
                            fullWidth: true,
                            onPressed: _handleSearch,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
  }

  List<Widget> _buildRoomsContentSlivers({
    required BuildContext context,
    required RoomsState roomsState,
    required List<RoomModel> filteredRooms,
  }) {
    if (roomsState.isLoading && !roomsState.hasLoaded) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (_, _) => const RoomShimmerCard(),
          ),
        ),
      ];
    }

    if (roomsState.errorMessage != null && roomsState.rooms.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 38,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không thể tải danh sách phòng',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.onSurface,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      roomsState.errorMessage!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    LuxuryButton(
                      key: const Key('explore_retry_btn'),
                      label: 'Thử lại',
                      icon: Icons.refresh_rounded,
                      variant: LuxuryButtonVariant.gold,
                      isSmall: true,
                      onPressed: () => ref
                          .read(roomsProvider.notifier)
                          .loadRooms(force: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
    }

    if (filteredRooms.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 38,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không tìm thấy phòng phù hợp',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.onSurface,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Vui lòng chọn hạng phòng khác hoặc điều chỉnh số lượng khách.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LuxuryButton(
                      key: const Key('explore_reset_filters_btn'),
                      label: 'Xem tất cả phòng',
                      icon: Icons.restart_alt_rounded,
                      variant: LuxuryButtonVariant.outlineGold,
                      isSmall: true,
                      onPressed: () {
                        ref.read(roomsProvider.notifier).resetFilters();
                        final resetFilter = ref.read(roomsProvider).filter;
                        setState(() {
                          _draftCheckIn = resetFilter.checkIn;
                          _draftCheckOut = resetFilter.checkOut;
                          _draftRoomType = resetFilter.roomType;
                          _draftGuests = resetFilter.guests;
                          _dateError = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList.separated(
          itemCount: filteredRooms.length,
          separatorBuilder: (_, _) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final room = filteredRooms[index];
            return AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: roomsState.isLoadingAvailability ? 0.65 : 1.0,
              child: RoomCard(
                room: room,
                onTap: () => context.push(
                  AppRoutes.roomDetailPath(room.id),
                  extra: room,
                ),
                onBookPressed: () => _handleBookRoom(room),
                onViewCalendarPressed: () => _handleBookRoom(
                  room,
                  allowCalendarInspect: true,
                ),
                onApplySuggestedDate: (nextDate, nights) =>
                    _handleApplySuggestedDate(nextDate, nights),
              ),
            );
          },
        ),
      ),
    ];
  }

  Widget _buildAmenitiesBento(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TIỆN ÍCH ĐẶC QUYỀN',
            style: AppTheme.monoStyle(
              fontSize: 11,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chuẩn Mực Dịch Vụ 5 Sao',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.onSurface,
                  fontSize: 20,
                ),
          ),
          const SizedBox(height: 14),
          _BentoTile(
            icon: Icons.restaurant_rounded,
            title: 'Buffet sáng Michelin & Lotus Spa',
            subtitle:
                'Ẩm thực tinh hoa quốc tế mỗi sáng và liệu trình trị liệu thảo mộc cao cấp tại Lotus Spa.',
            backgroundColor: AppColors.surface,
            borderColor: AppColors.hairline,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.badge_rounded,
            title: 'Định danh CCCD điện tử',
            subtitle:
                'Tải lên CCCD 2 mặt một lần ngay trên hồ sơ để check-in nhanh tại quầy lễ tân.',
            backgroundColor: AppColors.primarySoft,
            borderColor: AppColors.primaryBorder,
            accentColor: AppColors.primary,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.qr_code_2_rounded,
            title: 'Thanh toán VietQR NAPAS 24/7',
            subtitle:
                'Giữ chỗ phòng trong 10 phút và quét mã MB Bank (${BankConfig.accountNo}) đối soát tức thì.',
            backgroundColor: AppColors.surface,
            borderColor: AppColors.hairline,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.airport_shuttle_rounded,
            title: 'Đưa đón sân bay & Check-in 24h',
            subtitle:
                'Xe riêng đón tiễn tận sảnh và đội ngũ lễ tân trực 24/7 hỗ trợ nhận/trả phòng linh hoạt.',
            backgroundColor: AppColors.surfaceRecessed,
            borderColor: AppColors.hairline,
          ),
        ],
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.borderColor,
    this.accentColor = AppColors.primary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final Color borderColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateSelectorField extends StatelessWidget {
  const _DateSelectorField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

class _UserAvatarShortcut extends StatelessWidget {
  const _UserAvatarShortcut({
    required this.user,
    required this.onTap,
    super.key,
  });

  final UserModel user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rawAvatar = user.avatar?.trim() ?? '';
    final isImagePayload = rawAvatar.startsWith('http://') ||
        rawAvatar.startsWith('https://') ||
        rawAvatar.startsWith('data:image/');
    final fallbackInitial = AvatarHelper.getAvatarInitial(
      user.displayName,
      fallback: 'U',
    );
    final textAvatar =
        (!isImagePayload && rawAvatar.isNotEmpty && rawAvatar.length <= 2)
            ? AvatarHelper.getAvatarInitial(rawAvatar, fallback: fallbackInitial)
            : fallbackInitial;

    return Tooltip(
      message: 'Hồ sơ cá nhân',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppColors.radiusFull),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primaryBorder, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: isImagePayload
              ? Base64ImageView(
                  imageSource: rawAvatar,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                )
              : Text(
                  textAvatar,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
