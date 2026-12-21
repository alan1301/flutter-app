import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/utils/loyalty_utils.dart';

/// Compact pill displaying a customer's loyalty tier (`Hạng Priority`, `Vàng`, ...).
/// Compact header badges should keep [showDiscount] set to `false`.
class LoyaltyTierBadge extends StatelessWidget {
  const LoyaltyTierBadge({
    super.key,
    required this.tier,
    this.short = false,
    this.showDiscount = false,
    this.staysCount,
    this.compact = false,
  });

  final String? tier;
  final bool short;
  final bool showDiscount;
  final int? staysCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final meta = getLoyaltyTierMeta(tier, isEn: isEn);
    final iconData = switch (meta.code) {
      'VIP' => Icons.workspace_premium_rounded,
      'GOLD' => Icons.star_rounded,
      'SILVER' => Icons.verified_rounded,
      'MEMBER' => Icons.favorite_rounded,
      _ => Icons.person_outline_rounded,
    };

    final labelParts = <String>[
      short ? meta.shortLabel : meta.label,
      if (showDiscount && meta.discountPercent > 0) '-${meta.discountPercent}%',
      if (staysCount != null)
        isEn ? '$staysCount stays' : '$staysCount lượt',
    ];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: meta.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: meta.borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            iconData,
            size: compact ? 13 : 14,
            color: meta.foregroundColor,
          ),
          const SizedBox(width: 4),
          Text(
            labelParts.join(' · '),
            style: TextStyle(
              color: meta.foregroundColor,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill displaying customer attention flag (`VIP_ATTENTION`, `WATCHLIST`).
class CustomerFlagBadge extends StatelessWidget {
  const CustomerFlagBadge({
    super.key,
    required this.flagStatus,
  });

  final String? flagStatus;

  @override
  Widget build(BuildContext context) {
    final meta = getCustomerFlagMeta(flagStatus, isEn: context.isEn);
    if (meta.code == 'NORMAL' || meta.code == 'NONE') {
      return const SizedBox.shrink();
    }

    final isWatchlist = meta.code == 'WATCHLIST';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: meta.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: meta.borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isWatchlist ? Icons.warning_amber_rounded : Icons.flag_rounded,
            size: 13,
            color: meta.foregroundColor,
          ),
          const SizedBox(width: 4),
          Text(
            meta.label,
            style: TextStyle(
              color: meta.foregroundColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
