import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Visual style variants for [LuxuryButton] mirroring the web CSS `.btn-*` classes.
enum LuxuryButtonVariant {
  gold,
  outlineGold,
  dark,
  blue,
  emerald,
  danger,
}

/// 5-star luxury button supporting gold gradients, outlined gold, and semantic actions.
class LuxuryButton extends StatelessWidget {
  const LuxuryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = LuxuryButtonVariant.gold,
    this.icon,
    this.isLoading = false,
    this.isSmall = false,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final LuxuryButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isSmall;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;
    final borderRadius = BorderRadius.circular(isSmall ? 8.0 : AppColors.radiusMd);
    final padding = isSmall
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 22, vertical: 13);
    final fontSize = isSmall ? 13.0 : 14.5;

    final foregroundColor = switch (variant) {
      LuxuryButtonVariant.gold => AppColors.textOnGold,
      LuxuryButtonVariant.outlineGold => AppColors.goldPrimary,
      LuxuryButtonVariant.dark ||
      LuxuryButtonVariant.blue ||
      LuxuryButtonVariant.emerald ||
      LuxuryButtonVariant.danger =>
        Colors.white,
    };

    final decoration = switch (variant) {
      LuxuryButtonVariant.gold => BoxDecoration(
          gradient: AppColors.goldGradient,
          borderRadius: borderRadius,
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: AppColors.goldPrimary.withValues(alpha: 0.30),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
      LuxuryButtonVariant.outlineGold => BoxDecoration(
          color: Colors.transparent,
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.goldPrimary, width: 1.5),
        ),
      LuxuryButtonVariant.dark => BoxDecoration(
          color: AppColors.navyDark,
          borderRadius: borderRadius,
        ),
      LuxuryButtonVariant.blue => BoxDecoration(
          color: AppColors.blueAction,
          borderRadius: borderRadius,
        ),
      LuxuryButtonVariant.emerald => BoxDecoration(
          color: AppColors.emeraldAction,
          borderRadius: borderRadius,
        ),
      LuxuryButtonVariant.danger => BoxDecoration(
          color: AppColors.danger,
          borderRadius: borderRadius,
        ),
    };

    final childContent = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: isSmall ? 15 : 18, color: foregroundColor),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foregroundColor,
              fontSize: fontSize,
              fontWeight: variant == LuxuryButtonVariant.gold
                  ? FontWeight.w700
                  : FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isEnabled ? 1.0 : 0.55,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: Ink(
          width: fullWidth ? double.infinity : null,
          decoration: decoration,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: isEnabled ? onPressed : null,
            child: Padding(
              padding: padding,
              child: childContent,
            ),
          ),
        ),
      ),
    );
  }
}
