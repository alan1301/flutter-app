import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Semantic badge types for room, booking, and transaction states.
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

/// Pill-shaped status badge with a leading semantic dot or icon.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.type,
    super.key,
    this.rawStatus,
    this.showDot = true,
    this.icon,
    this.compact = false,
  });

  /// Maps raw backend status keys to localized Vietnamese or English UI labels.
  static String localizeStatus(String status, {bool? isEn}) {
    return DomainL10n.status(status, isEn: isEn);
  }

  /// Creates a [StatusBadge] by mapping Vietnamese or English backend status strings.
  factory StatusBadge.fromStatus(
    String status, {
    Key? key,
    bool showDot = true,
    bool compact = false,
  }) {
    final normalized = status.trim().toLowerCase();
    final StatusBadgeType resolvedType = switch (normalized) {
      'trống' || 'còn trống' || 'available' || 'ready' => StatusBadgeType.available,
      'đang thuê' ||
      'occupied' ||
      'checked_in' ||
      'checked in' ||
      'đang ở' ||
      'đã check-in' ||
      'đã kín lịch' ||
      'đã kín ngày này' ||
      'booked' =>
        StatusBadgeType.occupied,
      'đã đặt' ||
      'reserved' ||
      'pending' ||
      'chờ check-in' ||
      'chờ xác nhận' ||
      'confirmed' ||
      'đã xác nhận' ||
      'held' ||
      'compensated' ||
      'compensating' ||
      'thẻ tín dụng' =>
        StatusBadgeType.reserved,
      'đang dọn' ||
      'cleaning' ||
      'đang giữ chỗ' ||
      'awaiting_payment' ||
      'started' ||
      'vietqr' =>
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
      'thành công' ||
      'tiền mặt' =>
        StatusBadgeType.paid,
      'đặt cọc' || 'deposit' || 'deposited' => StatusBadgeType.deposit,
      'đã xác minh' || 'verified' => StatusBadgeType.verified,
      'bảo trì' || 'maintenance' || 'hết hạn giữ chỗ' => StatusBadgeType.neutral,
      _ => StatusBadgeType.neutral,
    };

    return StatusBadge(
      key: key,
      rawStatus: status,
      label: localizeStatus(status, isEn: false),
      type: resolvedType,
      showDot: showDot,
      compact: compact,
    );
  }

  final String? rawStatus;
  final String label;
  final StatusBadgeType type;
  final bool showDot;
  final IconData? icon;
  final bool compact;

  ({Color background, Color foreground, Color dot}) get _palette => switch (type) {
        StatusBadgeType.available ||
        StatusBadgeType.active ||
        StatusBadgeType.paid ||
        StatusBadgeType.verified => (
            background: AppColors.statusAvailableBg,
            foreground: AppColors.statusAvailableText,
            dot: AppColors.statusAvailableDot,
          ),
        StatusBadgeType.occupied || StatusBadgeType.locked => (
            background: AppColors.statusOccupiedBg,
            foreground: AppColors.statusOccupiedText,
            dot: AppColors.statusOccupiedDot,
          ),
        StatusBadgeType.reserved => (
            background: AppColors.statusPendingBg,
            foreground: AppColors.statusPendingText,
            dot: AppColors.statusPendingDot,
          ),
        StatusBadgeType.cleaning => (
            background: AppColors.statusInfoBg,
            foreground: AppColors.statusInfoText,
            dot: AppColors.statusInfoDot,
          ),
        StatusBadgeType.deposit => (
            background: AppColors.primarySoft,
            foreground: AppColors.primary,
            dot: AppColors.primary,
          ),
        StatusBadgeType.neutral => (
            background: AppColors.statusNeutralBg,
            foreground: AppColors.statusNeutralText,
            dot: AppColors.statusNeutralDot,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final colors = _palette;
    final displayLabel = rawStatus != null
        ? localizeStatus(rawStatus!, isEn: context.isEn)
        : label;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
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
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.dot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              displayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.foreground,
                fontSize: compact ? 11.0 : 12.0,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
