import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';
import 'package:hotel_mobile_app/core/utils/date_formatter.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';

/// Date navigation toolbar and booking status legend for the 14-day room timeline.
class RoomTimelineToolbar extends StatelessWidget {
  const RoomTimelineToolbar({
    super.key,
    required this.startDateIso,
    required this.windowEndIso,
    required this.onShiftWindow,
    required this.onResetToday,
  });

  final String startDateIso;
  final String windowEndIso;
  final ValueChanged<int> onShiftWindow;
  final VoidCallback onResetToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OutlinedButton.icon(
                key: const Key('timeline_prev_7_btn'),
                onPressed: () => onShiftWindow(-7),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: Text(
                  context.tr('7 ngày trước', 'Prev 7d'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                key: const Key('timeline_today_btn'),
                onPressed: onResetToday,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  context.tr('Hôm nay', 'Today'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                key: const Key('timeline_next_7_btn'),
                onPressed: () => onShiftWindow(7),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: Text(
                  context.tr('7 ngày sau', 'Next 7d'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                DateFormatter.formatRange(
                  startDateIso,
                  RoomsFilter.addDaysToIso(windowEndIso, -1),
                ),
                style: AppTheme.monoStyle(
                  fontSize: 11.5,
                  color: AppColors.onSurfaceMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _LegendBadge(
                label: context.tr('Đang giữ chỗ', 'Holding'),
                color: AppColors.statusInfoBg,
                dotColor: AppColors.statusInfoDot,
              ),
              _LegendBadge(
                label: context.tr('Chờ check-in', 'Pending check-in'),
                color: AppColors.statusPendingBg,
                dotColor: AppColors.statusPendingDot,
              ),
              _LegendBadge(
                label: context.tr('Đã check-in', 'Checked in'),
                color: AppColors.statusOccupiedBg,
                dotColor: AppColors.statusOccupiedDot,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendBadge extends StatelessWidget {
  const _LegendBadge({
    required this.label,
    required this.color,
    required this.dotColor,
  });

  final String label;
  final Color color;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
