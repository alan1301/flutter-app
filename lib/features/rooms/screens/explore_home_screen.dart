import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/router/app_router.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/language_switcher.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_refresh_indicator.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/auth/auth_provider.dart';
import 'package:hotel_mobile_app/features/booking/booking_args.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/explore_amenities_bento.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/explore_hero_search.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/explore_rooms_sliver.dart';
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
          : context.tr(
              'Ngày trả phòng phải sau ngày nhận phòng.',
              'Check-out must be after check-in.',
            );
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
      ToastHelper.error(
        context,
        error,
        title: context.tr('Ngày không hợp lệ', 'Invalid dates'),
      );
      return;
    }

    setState(() => _dateError = null);
    ToastHelper.info(
      context,
      context.tr(
        'Đã cập nhật danh sách các phòng khả dụng.',
        'Updated available rooms list.',
      ),
      title: context.tr('Tìm kiếm thành công', 'Search complete'),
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

  void _handleResetFilters() {
    ref.read(roomsProvider.notifier).resetFilters();
    final resetFilter = ref.read(roomsProvider).filter;
    setState(() {
      _draftCheckIn = resetFilter.checkIn;
      _draftCheckOut = resetFilter.checkOut;
      _draftRoomType = resetFilter.roomType;
      _draftGuests = resetFilter.guests;
      _dateError = null;
    });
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
      context.tr(
        'Đã chuyển lịch tìm kiếm sang ${DateFormatter.formatRange(updated.checkIn, updated.checkOut)}.',
        'Updated search dates to ${DateFormatter.formatRange(updated.checkIn, updated.checkOut)}.',
      ),
      title: context.tr('Đã cập nhật ngày gợi ý', 'Suggested dates applied'),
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
        context.tr(
          'Vui lòng đăng nhập hoặc đăng ký kèm CCCD để đặt phòng.',
          'Please sign in or register with your ID to book a room.',
        ),
        title: context.tr('Yêu cầu đăng nhập', 'Sign in required'),
      );
      context.push(AppRoutes.login);
      return;
    }

    if (!allowCalendarInspect && !_isRoomBookable(room)) {
      ToastHelper.error(
        context,
        context.tr(
          'Phòng này hiện không còn khả dụng trong khoảng ngày đã chọn.',
          'This room is no longer available for the selected dates.',
        ),
        title: context.tr('Thông báo', 'Notice'),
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
                    child: ExploreHeroSearch(
                      user: user,
                      draftCheckIn: _draftCheckIn,
                      draftCheckOut: _draftCheckOut,
                      draftRoomType: _draftRoomType,
                      draftGuests: _draftGuests,
                      dateError: _dateError,
                      onPickCheckIn: () => _pickDate(isCheckIn: true),
                      onPickCheckOut: () => _pickDate(isCheckIn: false),
                      onRoomTypeChanged: (value) =>
                          setState(() => _draftRoomType = value),
                      onGuestsChanged: (value) =>
                          setState(() => _draftGuests = value),
                      onSearch: _handleSearch,
                    ),
                  ),
                  ...buildExploreRoomsSlivers(
                    context: context,
                    roomsSectionKey: _roomsSectionKey,
                    roomsState: roomsState,
                    filteredRooms: filteredRooms,
                    nights: safeNights,
                    availableCount: availableCount,
                    onChipSelected: _handleChipSelected,
                    onRetry: () => ref
                        .read(roomsProvider.notifier)
                        .loadRooms(force: true),
                    onResetFilters: _handleResetFilters,
                    onRoomTap: (room) => context.push(
                      AppRoutes.roomDetailPath(room.id),
                      extra: room,
                    ),
                    onBookRoom: _handleBookRoom,
                    onViewCalendar: (room) => _handleBookRoom(
                      room,
                      allowCalendarInspect: true,
                    ),
                    onApplySuggestedDate: (nextDate, nights) =>
                        _handleApplySuggestedDate(nextDate, nights),
                  ),
                  const SliverToBoxAdapter(
                    child: ExploreAmenitiesBento(),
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

  Widget _buildTopBar({
    required BuildContext context,
    required AuthState authState,
    required UserModel? user,
  }) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final isNarrow = MediaQuery.sizeOf(context).width < 380;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 10 : 16,
        topPadding + 10,
        isNarrow ? 10 : 16,
        10,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: isNarrow ? 30 : 34,
            height: isNarrow ? 30 : 34,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            alignment: Alignment.center,
            child: BrandLogo(
              width: isNarrow ? 20 : 24,
              height: isNarrow ? 18 : 20,
            ),
          ),
          SizedBox(width: isNarrow ? 6 : 10),
          Expanded(
            child: Text(
              'GRAND HOTEL & RESORTS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.goldTitleStyle(
                fontSize: isNarrow ? 12.5 : 14.5,
                color: AppColors.onSurface,
                letterSpacing: 0.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          const LanguageSwitcher(dense: true),
          const SizedBox(width: 6),
          if (!authState.isAuthenticated)
            LuxuryButton(
              key: const Key('explore_login_btn'),
              label: context.tr('Đăng nhập', 'Sign in'),
              variant: LuxuryButtonVariant.outlineGold,
              isSmall: true,
              onPressed: () => context.push(AppRoutes.login),
            )
          else ...[
            if (authState.hasAdminAccess) ...[
              LuxuryButton(
                key: const Key('explore_admin_switch_btn'),
                label: context.tr('Quản trị', 'Admin'),
                icon: isNarrow ? null : Icons.admin_panel_settings_rounded,
                variant: LuxuryButtonVariant.gold,
                isSmall: true,
                onPressed: () => context.go(AppRoutes.admin),
              ),
              const SizedBox(width: 6),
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
      message:
          '${DomainL10n.customerGreeting(user, isEn: context.isEn)} · ${context.tr('Hồ sơ cá nhân', 'Profile')}',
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
