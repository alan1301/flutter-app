import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Forces text input into uppercase while preserving the user's cursor selection.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) {
      return newValue;
    }
    return newValue.copyWith(
      text: upper,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

/// Luxury inline alert banner for displaying API errors (including HTTP 429 rate limits).
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({
    required this.message,
    super.key,
    this.isRateLimited = false,
    this.onDismiss,
  });

  final String message;
  final bool isRateLimited;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isRateLimited ? AppColors.warningLight : AppColors.dangerLight;
    final borderColor =
        isRateLimited ? AppColors.warning : AppColors.danger;
    final textColor =
        isRateLimited ? AppColors.warningDark : AppColors.dangerDark;
    final icon =
        isRateLimited ? Icons.timer_outlined : Icons.error_outline_rounded;
    final title = isRateLimited
        ? context.tr('Quá nhiều yêu cầu (429)', 'Too many requests (429)')
        : context.tr('Thông báo từ hệ thống', 'System notice');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: borderColor.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(Icons.close_rounded, color: textColor, size: 18),
              tooltip: context.tr('Đóng thông báo', 'Dismiss notice'),
            ),
        ],
      ),
    );
  }
}
