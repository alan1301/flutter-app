import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Visual types for floating luxury toast notifications.
enum ToastType {
  gold,
  success,
  danger,
  warning,
  info,
}

/// Helper displaying styled floating SnackBar toast notifications.
abstract final class ToastHelper {
  static void show(
    BuildContext context, {
    required String message,
    String? title,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    showOnMessenger(
      messenger,
      message: message,
      title: title,
      type: type,
      duration: duration,
    );
  }

  /// Displays a floating luxury toast directly on [messenger] (useful from root listeners).
  static void showOnMessenger(
    ScaffoldMessengerState messenger, {
    required String message,
    String? title,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final isEn = AppL10n.isEn;
    final config = switch (type) {
      ToastType.gold => (
          color: AppColors.primary,
          icon: Icons.verified_rounded,
          defaultTitle: isEn ? 'Notice' : 'Thông báo',
        ),
      ToastType.success => (
          color: AppColors.statusAvailableDot,
          icon: Icons.check_circle_rounded,
          defaultTitle: isEn ? 'Success' : 'Thành công',
        ),
      ToastType.danger => (
          color: AppColors.statusOccupiedDot,
          icon: Icons.error_rounded,
          defaultTitle: isEn ? 'Error' : 'Lỗi',
        ),
      ToastType.warning => (
          color: AppColors.statusPendingDot,
          icon: Icons.warning_amber_rounded,
          defaultTitle: isEn ? 'Warning' : 'Cảnh báo',
        ),
      ToastType.info => (
          color: AppColors.statusInfoDot,
          icon: Icons.info_rounded,
          defaultTitle: isEn ? 'Info' : 'Thông tin',
        ),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: EdgeInsets.zero,
          content: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppColors.radiusControl),
              border: Border.all(color: AppColors.hairline),
              boxShadow: [
                BoxShadow(
                  color: AppColors.onSurface.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppColors.radiusControl),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: config.color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(config.icon, color: config.color, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title ?? config.defaultTitle,
                                    style: const TextStyle(
                                      color: AppColors.navyDark,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    message,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }

  static void success(
    BuildContext context,
    String message, {
    String? title,
  }) =>
      show(context, message: message, title: title, type: ToastType.success);

  static void error(
    BuildContext context,
    String message, {
    String? title,
  }) =>
      show(context, message: message, title: title, type: ToastType.danger);

  static void warning(
    BuildContext context,
    String message, {
    String? title,
  }) =>
      show(context, message: message, title: title, type: ToastType.warning);

  static void info(
    BuildContext context,
    String message, {
    String? title,
  }) =>
      show(context, message: message, title: title, type: ToastType.info);

  static void gold(
    BuildContext context,
    String message, {
    String? title,
  }) =>
      show(context, message: message, title: title, type: ToastType.gold);
}
