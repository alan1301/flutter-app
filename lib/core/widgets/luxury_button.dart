import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Visual style variants for [LuxuryButton] aligned with `project_fe/src/components/ui/Button.jsx`.
enum LuxuryButtonVariant {
  gold,
  outlineGold,
  dark,
  blue,
  emerald,
  danger,
}

/// Architectural action button supporting Emerald primary, outlined, dark, and semantic actions.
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
    final borderRadius = BorderRadius.circular(AppColors.radiusControl);
    final padding = isSmall
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 12);
    final minHeight = isSmall ? 36.0 : 44.0;
    final fontSize = isSmall ? 13.0 : 14.0;

    final foregroundColor = switch (variant) {
      LuxuryButtonVariant.gold ||
      LuxuryButtonVariant.dark ||
      LuxuryButtonVariant.blue ||
      LuxuryButtonVariant.emerald ||
      LuxuryButtonVariant.danger =>
        Colors.white,
      LuxuryButtonVariant.outlineGold => AppColors.primary,
    };

    final decoration = switch (variant) {
      LuxuryButtonVariant.gold || LuxuryButtonVariant.emerald => BoxDecoration(
          color: AppColors.primary,
          borderRadius: borderRadius,
        ),
      LuxuryButtonVariant.outlineGold => BoxDecoration(
          color: AppColors.surface,
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.primaryBorder, width: 1),
        ),
      LuxuryButtonVariant.dark => BoxDecoration(
          color: AppColors.onSurface,
          borderRadius: borderRadius,
        ),
      LuxuryButtonVariant.blue => BoxDecoration(
          color: AppColors.blueAction,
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
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: isSmall ? 15 : 17, color: foregroundColor),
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
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isEnabled ? 1.0 : 0.5,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: Ink(
          width: fullWidth ? double.infinity : null,
          decoration: decoration,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: isEnabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: padding,
                child: Center(
                  widthFactor: fullWidth ? null : 1,
                  heightFactor: 1,
                  child: childContent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
