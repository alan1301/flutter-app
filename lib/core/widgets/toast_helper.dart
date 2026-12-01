import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Visual types for floating luxury toast notifications.
enum ToastType {
  gold,
  success,
  danger,
  warning,
  info,
}

/// Helper displaying floating SnackBars styled after `.toast` in `project_fe/src/index.css`.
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
    final config = switch (type) {
      ToastType.gold => (
          color: AppColors.goldPrimary,
          icon: Icons.workspace_premium_rounded,
          defaultTitle: 'Thông báo',
        ),
      ToastType.success => (
          color: AppColors.success,
          icon: Icons.check_circle_rounded,
          defaultTitle: 'Thành công',
        ),
      ToastType.danger => (
          color: AppColors.danger,
          icon: Icons.error_rounded,
          defaultTitle: 'Lỗi',
        ),
      ToastType.warning => (
          color: AppColors.warning,
          icon: Icons.warning_amber_rounded,
          defaultTitle: 'Cảnh báo',
        ),
      ToastType.info => (
          color: AppColors.info,
          icon: Icons.info_rounded,
          defaultTitle: 'Thông tin',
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
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(AppColors.radiusMd),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppColors.radiusMd),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 5, color: config.color),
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
