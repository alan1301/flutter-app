import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Semantic badge types matching `.badge-*` styles from `project_fe/src/index.css`.
enum StatusBadgeType {
  available,
  occupied,
  reserved,
  cleaning,
  active,
  locked,
  paid,
  deposit,
  verified,
  neutral,
}

/// Pill-shaped status badge with an optional leading dot or icon.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.type,
    super.key,
    this.showDot = true,
    this.icon,
    this.compact = false,
  });

  /// Creates a [StatusBadge] by mapping Vietnamese or English backend status strings.
  factory StatusBadge.fromStatus(
    String status, {
    Key? key,
    bool showDot = true,
    bool compact = false,
  }) {
    final normalized = status.trim().toLowerCase();
    final StatusBadgeType resolvedType = switch (normalized) {
      'trống' || 'available' || 'ready' => StatusBadgeType.available,
      'đang thuê' ||
      'occupied' ||
      'checked_in' ||
      'checked in' ||
      'đang ở' =>
        StatusBadgeType.occupied,
      'đã check-in' => StatusBadgeType.cleaning,
      'đã đặt' ||
      'reserved' ||
      'pending' ||
      'chờ check-in' ||
      'chờ xác nhận' ||
      'confirmed' ||
      'đã xác nhận' =>
        StatusBadgeType.reserved,
      'đang dọn' || 'cleaning' || 'maintenance' || 'bảo trì' =>
        StatusBadgeType.cleaning,
      'hoạt động' || 'active' || 'online' => StatusBadgeType.active,
      'bị khóa' ||
      'đã khóa' ||
      'locked' ||
      'inactive' ||
      'cancelled' ||
      'đã hủy' ||
      'failed' =>
        StatusBadgeType.locked,
      'đã thanh toán' ||
      'paid' ||
      'completed' ||
      'hoàn thành' ||
      'đã hoàn thành' ||
      'đã hoàn tất' ||
      'thành công' =>
        StatusBadgeType.paid,
      'đặt cọc' || 'deposit' || 'deposited' => StatusBadgeType.deposit,
      'đã xác minh' || 'verified' => StatusBadgeType.verified,
      _ => StatusBadgeType.neutral,
    };

    return StatusBadge(
      key: key,
      label: status,
      type: resolvedType,
      showDot: showDot,
      compact: compact,
    );
  }

  final String label;
  final StatusBadgeType type;
  final bool showDot;
  final IconData? icon;
  final bool compact;

  ({Color background, Color foreground}) get _palette => switch (type) {
        StatusBadgeType.available ||
        StatusBadgeType.active ||
        StatusBadgeType.paid => (
            background: AppColors.successLight,
            foreground: AppColors.successDark,
          ),
        StatusBadgeType.verified => (
            background: AppColors.successLight,
            foreground: AppColors.verifiedDark,
          ),
        StatusBadgeType.occupied || StatusBadgeType.locked => (
            background: AppColors.dangerLight,
            foreground: AppColors.dangerDark,
          ),
        StatusBadgeType.reserved => (
            background: AppColors.warningLight,
            foreground: AppColors.warningDark,
          ),
        StatusBadgeType.cleaning => (
            background: AppColors.infoLight,
            foreground: AppColors.infoDark,
          ),
        StatusBadgeType.deposit => (
            background: AppColors.purpleLight,
            foreground: AppColors.purpleDark,
          ),
        StatusBadgeType.neutral => (
            background: const Color(0xFFF1F5F9),
            foreground: AppColors.textSecondary,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final colors = _palette;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppColors.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 13, color: colors.foreground),
            const SizedBox(width: 5),
          ] else if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: colors.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.foreground,
                fontSize: compact ? 11.5 : 12.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
