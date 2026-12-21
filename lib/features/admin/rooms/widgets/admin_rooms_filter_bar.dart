import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Search field, list/timeline mode switcher, and status/type filter bar for admin rooms.
class AdminRoomsFilterBar extends StatelessWidget {
  const AdminRoomsFilterBar({
    super.key,
    required this.allRooms,
    required this.viewMode,
    required this.searchController,
    required this.searchQuery,
    required this.statusFilter,
    required this.typeFilter,
    required this.onViewModeChanged,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onStatusFilterChanged,
    required this.onTypeFilterChanged,
  });

  static const List<({String value, String label})> _statusChips = [
    (value: 'ALL', label: 'Tất cả'),
    (value: RoomStatus.available, label: 'Trống'),
    (value: RoomStatus.occupied, label: 'Đang thuê'),
    (value: RoomStatus.reserved, label: 'Đã đặt'),
    (value: RoomStatus.cleaning, label: 'Đang dọn'),
    (value: RoomStatus.maintenance, label: 'Bảo trì'),
  ];

  static const List<({String value, String label})> _typeChips = [
    (value: 'ALL', label: 'Tất cả hạng'),
    (value: RoomFilterType.standard, label: 'Standard'),
    (value: RoomFilterType.superior, label: 'Superior'),
    (value: RoomFilterType.suite, label: 'Suite'),
    (value: RoomFilterType.villa, label: 'Villa'),
  ];

  final List<RoomModel> allRooms;
  final String viewMode;
  final TextEditingController searchController;
  final String searchQuery;
  final String statusFilter;
  final String typeFilter;
  final ValueChanged<String> onViewModeChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onStatusFilterChanged;
  final ValueChanged<String> onTypeFilterChanged;

  int _countForStatus(String statusValue) {
    if (statusValue == 'ALL') return allRooms.length;
    return allRooms.where((r) => r.status == statusValue).length;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('admin_rooms_mode_list'),
                  selected: viewMode == 'list',
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  side: BorderSide(
                    color: viewMode == 'list'
                        ? AppColors.primary
                        : AppColors.hairline,
                  ),
                  showCheckmark: false,
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      context.tr('Danh sách phòng', 'Room list'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: viewMode == 'list'
                            ? Colors.white
                            : AppColors.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onSelected: (_) => onViewModeChanged('list'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('admin_rooms_mode_timeline'),
                  selected: viewMode == 'timeline',
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  side: BorderSide(
                    color: viewMode == 'timeline'
                        ? AppColors.primary
                        : AppColors.hairline,
                  ),
                  showCheckmark: false,
                  label: SizedBox(
                    width: double.infinity,
                    child: Text(
                      context.tr('Lịch 14 ngày', '14-day timeline'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: viewMode == 'timeline'
                            ? Colors.white
                            : AppColors.onSurface,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onSelected: (_) => onViewModeChanged('timeline'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('admin_rooms_search_field'),
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: context.tr(
                'Tìm số phòng, tên phòng hoặc hạng phòng...',
                'Search room number, name, or category...',
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: context.tr('Xóa từ khóa', 'Clear search'),
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: onClearSearch,
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _statusChips) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('admin_rooms_filter_${chip.value}'),
                      selected: statusFilter == chip.value,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: statusFilter == chip.value
                            ? AppColors.primary
                            : AppColors.hairline,
                      ),
                      showCheckmark: false,
                      label: Text(
                        '${context.isEn ? DomainL10n.status(chip.label, isEn: true) : chip.label} (${_countForStatus(chip.value)})',
                        style: TextStyle(
                          color: statusFilter == chip.value
                              ? Colors.white
                              : AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) => onStatusFilterChanged(chip.value),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in _typeChips) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('admin_rooms_type_filter_${chip.value}'),
                      selected: typeFilter == chip.value,
                      selectedColor: AppColors.goldPrimary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: typeFilter == chip.value
                            ? AppColors.goldPrimary
                            : AppColors.hairline,
                      ),
                      showCheckmark: false,
                      label: Text(
                        chip.value == 'ALL'
                            ? context.tr('Tất cả hạng', 'All types')
                            : DomainL10n.roomType(
                                chip.label,
                                isEn: context.isEn,
                              ),
                        style: TextStyle(
                          color: typeFilter == chip.value
                              ? AppColors.textOnGold
                              : AppColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onSelected: (_) => onTypeFilterChanged(chip.value),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
