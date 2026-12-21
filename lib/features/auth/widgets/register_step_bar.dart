import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// 3-step horizontal progress indicator for member registration.
class RegisterStepBar extends StatelessWidget {
  const RegisterStepBar({
    required this.currentStep,
    super.key,
  });

  final int currentStep;

  static const _titlesVi = [
    'Cá nhân',
    'CCCD',
    'Mật khẩu',
  ];

  static const _titlesEn = [
    'Personal',
    'ID Card',
    'Password',
  ];

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    return Row(
      children: List.generate(_titlesVi.length, (index) {
        final isActive = index == currentStep;
        final isDone = index < currentStep;

        return Expanded(
          child: Padding(
            padding:
                EdgeInsets.only(right: index < _titlesVi.length - 1 ? 8 : 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.navyDark
                    : isDone
                        ? AppColors.goldPrimary.withValues(alpha: 0.16)
                        : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppColors.radiusMd),
                border: Border.all(
                  color: isActive || isDone
                      ? AppColors.goldPrimary
                      : AppColors.borderColor,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.goldPrimary
                          : isDone
                              ? AppColors.goldDark
                              : AppColors.backgroundLight,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: isDone
                        ? const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          )
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isActive
                                  ? AppColors.navyDark
                                  : AppColors.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isEn ? _titlesEn[index] : _titlesVi[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isActive ? Colors.white : AppColors.navyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Icon + title header used at the top of each registration step form.
class RegisterSectionTitle extends StatelessWidget {
  const RegisterSectionTitle({
    required this.icon,
    required this.title,
    super.key,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.goldDark, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

/// Label-value summary line shown in the final registration review card.
class RegisterSummaryRow extends StatelessWidget {
  const RegisterSummaryRow({
    required this.label,
    required this.value,
    super.key,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value.isEmpty ? '---' : value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.navyDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
