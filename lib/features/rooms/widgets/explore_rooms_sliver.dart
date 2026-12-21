import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/features/rooms/widgets/room_card.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

const List<({String value, String vi, String en})> _exploreChipOptions = [
  (value: RoomFilterType.all, vi: 'Tất Cả', en: 'All'),
  (value: RoomFilterType.standard, vi: 'Standard', en: 'Standard'),
  (value: RoomFilterType.superior, vi: 'Superior', en: 'Superior'),
  (value: RoomFilterType.suite, vi: 'Suite', en: 'Suite'),
  (value: RoomFilterType.villa, vi: 'Villa', en: 'Villa'),
];

/// Builds the rooms collection header, date-range summary, category chips, and content slivers.
List<Widget> buildExploreRoomsSlivers({
  required BuildContext context,
  required GlobalKey roomsSectionKey,
  required RoomsState roomsState,
  required List<RoomModel> filteredRooms,
  required int nights,
  required int availableCount,
  required ValueChanged<String> onChipSelected,
  required VoidCallback onRetry,
  required VoidCallback onResetFilters,
  required ValueChanged<RoomModel> onRoomTap,
  required ValueChanged<RoomModel> onBookRoom,
  required ValueChanged<RoomModel> onViewCalendar,
  required void Function(String nextDate, int nights) onApplySuggestedDate,
}) {
  return [
    SliverToBoxAdapter(
      child: Padding(
        key: roomsSectionKey,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tr('BỘ SƯU TẬP PHÒNG NGHỈ', 'ROOM COLLECTION'),
                  style: AppTheme.monoStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                if (roomsState.hasLoaded)
                  Text(
                    context.tr(
                      '${filteredRooms.length} phòng',
                      '${filteredRooms.length} rooms',
                    ),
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
              context.tr(
                'Không Gian Nghỉ Dưỡng Hoàn Mỹ',
                'Curated Suites & Villas',
              ),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 22,
                  ),
            ),
            const SizedBox(height: 10),
            ExploreDateRangeSummaryBar(
              roomsState: roomsState,
              nights: nights,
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
          itemCount: _exploreChipOptions.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final option = _exploreChipOptions[index];
            final isSelected = roomsState.filter.roomType == option.value;
            return ChoiceChip(
              key: Key('explore_chip_${option.value}'),
              label: Text(context.tr(option.vi, option.en)),
              selected: isSelected,
              onSelected: (_) => onChipSelected(option.value),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.hairline,
                width: 1,
              ),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.onSurface,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
              showCheckmark: false,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppColors.radiusFull),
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
      onRetry: onRetry,
      onResetFilters: onResetFilters,
      onRoomTap: onRoomTap,
      onBookRoom: onBookRoom,
      onViewCalendar: onViewCalendar,
      onApplySuggestedDate: onApplySuggestedDate,
    ),
  ];
}

List<Widget> _buildRoomsContentSlivers({
  required BuildContext context,
  required RoomsState roomsState,
  required List<RoomModel> filteredRooms,
  required VoidCallback onRetry,
  required VoidCallback onResetFilters,
  required ValueChanged<RoomModel> onRoomTap,
  required ValueChanged<RoomModel> onBookRoom,
  required ValueChanged<RoomModel> onViewCalendar,
  required void Function(String nextDate, int nights) onApplySuggestedDate,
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
                    context.tr(
                      'Không thể tải danh sách phòng',
                      'Unable to load rooms',
                    ),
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
                    label: context.tr('Thử lại', 'Retry'),
                    icon: Icons.refresh_rounded,
                    variant: LuxuryButtonVariant.gold,
                    isSmall: true,
                    onPressed: onRetry,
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
                    context.tr(
                      'Không tìm thấy phòng phù hợp',
                      'No matching rooms',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.onSurface,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'Vui lòng chọn hạng phòng khác hoặc điều chỉnh số lượng khách.',
                      'Try another room type or adjust the guest count.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.onSurfaceMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LuxuryButton(
                    key: const Key('explore_reset_filters_btn'),
                    label: context.tr('Xem tất cả phòng', 'View all rooms'),
                    icon: Icons.restart_alt_rounded,
                    variant: LuxuryButtonVariant.outlineGold,
                    isSmall: true,
                    onPressed: onResetFilters,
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
              onTap: () => onRoomTap(room),
              onBookPressed: () => onBookRoom(room),
              onViewCalendarPressed: () => onViewCalendar(room),
              onApplySuggestedDate: onApplySuggestedDate,
            ),
          );
        },
      ),
    ),
  ];
}

/// Summary banner displaying the active date range, nights, guests, and live availability count.
class ExploreDateRangeSummaryBar extends StatelessWidget {
  const ExploreDateRangeSummaryBar({
    required this.roomsState,
    required this.nights,
    required this.availableCount,
    required this.totalCount,
    super.key,
  });

  final RoomsState roomsState;
  final int nights;
  final int availableCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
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
                context.tr(
                  '${DateFormatter.formatRange(filter.checkIn, filter.checkOut)} ($nights đêm) · ${filter.guests} khách',
                  '${DateFormatter.formatRange(filter.checkIn, filter.checkOut)} ($nights nights) · ${filter.guests} guests',
                ),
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
                  ? context.tr(
                      'Đang kiểm tra lịch trống...',
                      'Checking availability...',
                    )
                  : context.tr(
                      '$availableCount/$totalCount phòng còn trống',
                      '$availableCount/$totalCount available',
                    ),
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
}
