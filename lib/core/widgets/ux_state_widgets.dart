import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:shimmer/shimmer.dart';

/// Card skeleton variants matching each list screen's layout proportions.
enum LuxuryShimmerVariant {
  room,
  booking,
  transaction,
  staff,
  permission,
}

/// Rounded shimmer placeholder block using the Grand Hotel light slate palette.
class LuxuryShimmerBox extends StatelessWidget {
  const LuxuryShimmerBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 8,
  });

  final double height;
  final double? width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Shimmer loading skeleton list used across Admin operational consoles.
class LuxuryListShimmer extends StatelessWidget {
  const LuxuryListShimmer({
    super.key,
    this.itemCount = 4,
    this.variant = LuxuryShimmerVariant.booking,
    this.shrinkWrap = false,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 92),
  });

  final int itemCount;
  final LuxuryShimmerVariant variant;
  final bool shrinkWrap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: shrinkWrap ? EdgeInsets.zero : padding,
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _ShimmerCardItem(variant: variant),
    );
  }
}

class _ShimmerCardItem extends StatelessWidget {
  const _ShimmerCardItem({required this.variant});

  final LuxuryShimmerVariant variant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.borderColor,
        highlightColor: AppColors.backgroundLight,
        child: switch (variant) {
          LuxuryShimmerVariant.room => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LuxuryShimmerBox(height: 68, width: 68, borderRadius: 10),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              LuxuryShimmerBox(height: 22, width: 78),
                              SizedBox(width: 8),
                              LuxuryShimmerBox(
                                height: 22,
                                width: 84,
                                borderRadius: 99,
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          LuxuryShimmerBox(height: 16, width: 165),
                          SizedBox(height: 6),
                          LuxuryShimmerBox(height: 13, width: 130),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                LuxuryShimmerBox(height: 36, width: double.infinity),
                SizedBox(height: 10),
                LuxuryShimmerBox(height: 38, width: double.infinity),
              ],
            ),
          LuxuryShimmerVariant.staff => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LuxuryShimmerBox(height: 40, width: 40, borderRadius: 99),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LuxuryShimmerBox(height: 16, width: 150),
                          SizedBox(height: 6),
                          LuxuryShimmerBox(height: 12, width: 88),
                        ],
                      ),
                    ),
                    LuxuryShimmerBox(height: 24, width: 82, borderRadius: 99),
                  ],
                ),
                SizedBox(height: 12),
                LuxuryShimmerBox(height: 24, width: 140, borderRadius: 99),
                SizedBox(height: 10),
                LuxuryShimmerBox(height: 13, width: double.infinity),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: LuxuryShimmerBox(height: 34)),
                    SizedBox(width: 8),
                    Expanded(child: LuxuryShimmerBox(height: 34)),
                    SizedBox(width: 8),
                    LuxuryShimmerBox(height: 34, width: 38),
                  ],
                ),
              ],
            ),
          LuxuryShimmerVariant.permission => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LuxuryShimmerBox(height: 18, width: 180),
                SizedBox(height: 12),
                LuxuryShimmerBox(height: 44, width: double.infinity),
                SizedBox(height: 10),
                LuxuryShimmerBox(height: 44, width: double.infinity),
                SizedBox(height: 10),
                LuxuryShimmerBox(height: 44, width: double.infinity),
              ],
            ),
          LuxuryShimmerVariant.booking ||
          LuxuryShimmerVariant.transaction =>
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    LuxuryShimmerBox(height: 24, width: 92),
                    LuxuryShimmerBox(height: 22, width: 98, borderRadius: 99),
                  ],
                ),
                SizedBox(height: 10),
                LuxuryShimmerBox(height: 16, width: 175),
                SizedBox(height: 6),
                LuxuryShimmerBox(height: 13, width: 210),
                SizedBox(height: 12),
                LuxuryShimmerBox(
                  height: 68,
                  width: double.infinity,
                  borderRadius: 10,
                ),
              ],
            ),
        },
      ),
    );
  }
}

/// Shimmer loading skeleton matching [AdminDashboardScreen] KPI grids and chart cards.
class LuxuryDashboardShimmer extends StatelessWidget {
  const LuxuryDashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.borderColor,
      highlightColor: AppColors.backgroundLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LuxuryShimmerBox(
            height: 118,
            width: double.infinity,
            borderRadius: 20,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 840 ? 3 : (width >= 340 ? 2 : 1);
              const spacing = 10.0;
              final itemWidth = (width - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: List.generate(
                  4,
                  (_) => SizedBox(
                    width: itemWidth,
                    child: const LuxuryShimmerBox(
                      height: 106,
                      borderRadius: 14,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const LuxuryShimmerBox(
            height: 240,
            width: double.infinity,
            borderRadius: 16,
          ),
        ],
      ),
    );
  }
}

/// Consistent luxury error card with Vietnamese message and retry CTA.
class LuxuryErrorRetryCard extends StatelessWidget {
  const LuxuryErrorRetryCard({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.icon = Icons.wifi_off_rounded,
    this.buttonKey,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final IconData icon;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.dangerLight.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 28, color: AppColors.dangerDark),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          LuxuryButton(
            key: buttonKey,
            label: context.tr('Thử lại', 'Retry'),
            icon: Icons.refresh_rounded,
            variant: LuxuryButtonVariant.gold,
            isSmall: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// Consistent luxury empty state card with optional action CTA.
class LuxuryEmptyState extends StatelessWidget {
  const LuxuryEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.buttonKey,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.backgroundLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 28, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (description != null && description!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            LuxuryButton(
              key: buttonKey,
              label: actionLabel!,
              icon: actionIcon,
              variant: LuxuryButtonVariant.outlineGold,
              isSmall: true,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
