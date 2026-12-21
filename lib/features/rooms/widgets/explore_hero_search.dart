import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/loyalty_tier_badge.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// Hero greeting and availability search card for the customer Explore screen.
class ExploreHeroSearch extends StatelessWidget {
  const ExploreHeroSearch({
    required this.user,
    required this.draftCheckIn,
    required this.draftCheckOut,
    required this.draftRoomType,
    required this.draftGuests,
    required this.dateError,
    required this.onPickCheckIn,
    required this.onPickCheckOut,
    required this.onRoomTypeChanged,
    required this.onGuestsChanged,
    required this.onSearch,
    super.key,
  });

  static const List<({String value, String vi, String en})> _roomTypeOptions = [
    (value: RoomFilterType.all, vi: 'Tất cả hạng phòng', en: 'All Room Types'),
    (value: RoomFilterType.standard, vi: 'Standard Deluxe', en: 'Standard Deluxe'),
    (value: RoomFilterType.superior, vi: 'Superior Ocean', en: 'Superior Ocean'),
    (value: RoomFilterType.suite, vi: 'Executive Suite', en: 'Executive Suite'),
    (value: RoomFilterType.villa, vi: 'Presidential Villa', en: 'Presidential Villa'),
  ];

  static const List<({int value, String vi, String en})> _guestOptions = [
    (value: 1, vi: '1 Khách', en: '1 Guest'),
    (value: 2, vi: '2 Khách (Cặp đôi)', en: '2 Guests (Couple)'),
    (value: 4, vi: '4 Khách (Gia đình)', en: '4 Guests (Family)'),
    (value: 6, vi: '6+ Khách', en: '6+ Guests'),
  ];

  final UserModel? user;
  final String draftCheckIn;
  final String draftCheckOut;
  final String draftRoomType;
  final int draftGuests;
  final String? dateError;
  final VoidCallback onPickCheckIn;
  final VoidCallback onPickCheckOut;
  final ValueChanged<String> onRoomTypeChanged;
  final ValueChanged<int> onGuestsChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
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
                  context.tr(
                    '01 ĐẠI LỘ HOÀNG GIA · HỆ THỐNG LƯU TRÚ 5 SAO',
                    '01 ROYAL BOULEVARD · 5-STAR HOSPITALITY',
                  ),
                  style: AppTheme.monoStyle(
                    fontSize: 10.5,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      user != null
                          ? DomainL10n.customerGreeting(
                              user!,
                              isEn: context.isEn,
                            )
                          : context.tr(
                              'Trải Nghiệm Kỳ Nghỉ 5 Sao',
                              'Five-Star Architectural Stays',
                            ),
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppColors.onSurface,
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                              ),
                    ),
                    if (user != null &&
                        !user!.hasAdminAccess &&
                        user!.loyaltyTier.trim().toUpperCase() != 'NEW')
                      LoyaltyTierBadge(
                        tier: user!.loyaltyTier,
                        short: true,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Kiểm tra lịch trống theo ngày thực tế, giữ chỗ VietQR tức thì và quản lý hành trình lưu trú chuẩn 5 sao.',
                    'Check live date-range availability, hold rooms instantly with VietQR, and manage your stay effortlessly.',
                  ),
                  style: const TextStyle(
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
                    label: context.tr('Ngày nhận phòng', 'Check-in'),
                    value: DateFormatter.formatDate(draftCheckIn),
                    icon: Icons.event_available_rounded,
                    onTap: onPickCheckIn,
                  );
                  final checkOutField = _DateSelectorField(
                    key: const Key('explore_checkout_field'),
                    label: context.tr('Ngày trả phòng', 'Check-out'),
                    value: DateFormatter.formatDate(draftCheckOut),
                    icon: Icons.event_busy_rounded,
                    onTap: onPickCheckOut,
                  );
                  final roomTypeField = InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr('Hạng phòng', 'Room type'),
                      prefixIcon: const Icon(
                        Icons.bed_rounded,
                        color: AppColors.primary,
                        size: 19,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('explore_room_type_dropdown'),
                        value: draftRoomType,
                        isExpanded: true,
                        isDense: true,
                        items: _roomTypeOptions
                            .map(
                              (opt) => DropdownMenuItem<String>(
                                value: opt.value,
                                child: Text(
                                  context.tr(opt.vi, opt.en),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            onRoomTypeChanged(value);
                          }
                        },
                      ),
                    ),
                  );
                  final guestsField = InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr('Số khách', 'Guests'),
                      prefixIcon: const Icon(
                        Icons.group_rounded,
                        color: AppColors.primary,
                        size: 19,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        key: const Key('explore_guests_dropdown'),
                        value: draftGuests,
                        isExpanded: true,
                        isDense: true,
                        items: _guestOptions
                            .map(
                              (opt) => DropdownMenuItem<int>(
                                value: opt.value,
                                child: Text(
                                  context.tr(opt.vi, opt.en),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            onGuestsChanged(value);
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
                      if (dateError != null) ...[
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
                                  dateError!,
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
                        label: context.tr('Tìm Phòng', 'Search Rooms'),
                        icon: Icons.search_rounded,
                        variant: LuxuryButtonVariant.gold,
                        fullWidth: true,
                        onPressed: onSearch,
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
