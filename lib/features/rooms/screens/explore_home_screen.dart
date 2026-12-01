import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Luxury customer Explore screen featuring hero search card, room category chips,
/// room list with Pull-to-Refresh, and Shimmer loading states.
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
                  primary: AppColors.navyDark,
                  onPrimary: AppColors.goldPrimary,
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

  void _handleBookRoom(RoomModel room) {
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

    if (!room.isAvailable) {
      ToastHelper.error(
        context,
        'Phòng này hiện không còn khả dụng.',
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

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: RefreshIndicator(
        color: AppColors.goldDark,
        backgroundColor: AppColors.surfaceWhite,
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
                        const Text(
                          'BỘ SƯU TẬP PHÒNG NGHỈ',
                          style: TextStyle(
                            color: AppColors.goldDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                        if (roomsState.hasLoaded)
                          Text(
                            '${filteredRooms.length} phòng',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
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
                                color: AppColors.navyDark,
                                fontSize: 22,
                              ),
                    ),
                    const SizedBox(height: 14),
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
                      selectedColor: AppColors.navyDark,
                      backgroundColor: AppColors.surfaceWhite,
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.goldPrimary
                            : AppColors.borderColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? AppColors.goldLight
                            : AppColors.textMain,
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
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
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroAndSearch({
    required BuildContext context,
    required AuthState authState,
    required UserModel? user,
  }) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 72,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.navyDark, AppColors.navyCard],
              ),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.goldPrimary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, topPadding + 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const FaIcon(
                          FontAwesomeIcons.crown,
                          color: AppColors.goldPrimary,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'GRAND HOTEL & RESORTS',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.goldTitleStyle(
                              fontSize: 15,
                              letterSpacing: 1.4,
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
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldPrimary.withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.diamond_outlined,
                            size: 14,
                            color: AppColors.goldPrimary,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Đỉnh Cao Nghỉ Dưỡng Thượng Lưu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user != null
                          ? 'Xin chào, ${user.displayName}'
                          : 'Trải Nghiệm Kỳ Nghỉ 5 Sao',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontSize: 24,
                              ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Khám phá không gian xa hoa, ẩm thực thượng hạng và dịch vụ chuẩn mực hoàng gia ngay giữa lòng thành phố biển.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 8,
                shadowColor: AppColors.navyDark.withValues(alpha: 0.14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppColors.radiusLg),
                  side: BorderSide(
                    color: AppColors.goldPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 290;
                      final checkInField = _DateSelectorField(
                        key: const Key('explore_checkin_field'),
                        label: 'Ngày nhận phòng',
                        value: _draftCheckIn,
                        icon: Icons.event_available_rounded,
                        onTap: () => _pickDate(isCheckIn: true),
                      );
                      final checkOutField = _DateSelectorField(
                        key: const Key('explore_checkout_field'),
                        label: 'Ngày trả phòng',
                        value: _draftCheckOut,
                        icon: Icons.event_busy_rounded,
                        onTap: () => _pickDate(isCheckIn: false),
                      );
                      final roomTypeField = InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Hạng phòng',
                          prefixIcon: Icon(
                            Icons.bed_rounded,
                            color: AppColors.goldDark,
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
                            color: AppColors.goldDark,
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
                                color: AppColors.dangerLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 16,
                                    color: AppColors.dangerDark,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _dateError!,
                                      style: const TextStyle(
                                        color: AppColors.dangerDark,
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
        ),
      ],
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
                      color: AppColors.goldDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không thể tải danh sách phòng',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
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
                      color: AppColors.goldDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Không tìm thấy phòng phù hợp',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.navyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Vui lòng chọn hạng phòng khác hoặc điều chỉnh số lượng khách.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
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
            return RoomCard(
              room: room,
              onTap: () => context.push(
                AppRoutes.roomDetailPath(room.id),
                extra: room,
              ),
              onBookPressed: () => _handleBookRoom(room),
            );
          },
        ),
      ),
    ];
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
      borderRadius: BorderRadius.circular(AppColors.radiusMd),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.goldDark, size: 18),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.navyDark,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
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
    final fallbackInitial = user.displayName.trim().isNotEmpty
        ? user.displayName.trim().substring(0, 1).toUpperCase()
        : 'U';
    final textAvatar =
        (!isImagePayload && rawAvatar.isNotEmpty && rawAvatar.length <= 2)
            ? rawAvatar.toUpperCase()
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
            color: AppColors.navyCard,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.goldPrimary, width: 1.5),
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
                    color: AppColors.goldLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
}
