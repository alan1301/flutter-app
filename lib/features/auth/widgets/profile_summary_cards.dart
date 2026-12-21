import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/utils/loyalty_utils.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/loyalty_tier_badge.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/user_model.dart';

/// User avatar, display name, email, CCCD verification status, and role badge card.
class ProfileUserSummaryCard extends StatelessWidget {
  const ProfileUserSummaryCard({
    required this.user,
    required this.hasVerifiedCccd,
    required this.hasNumberOnly,
    super.key,
  });

  final UserModel user;
  final bool hasVerifiedCccd;
  final bool hasNumberOnly;

  @override
  Widget build(BuildContext context) {
    final avatarRaw = user.avatar?.trim() ?? '';
    final isImageAvatar = avatarRaw.toLowerCase().startsWith('http') ||
        avatarRaw.toLowerCase().startsWith('data:image');
    final initial = AvatarHelper.getAvatarInitial(
      isImageAvatar
          ? user.displayName
          : (avatarRaw.isNotEmpty ? avatarRaw : user.displayName),
      fallback: 'U',
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.navyDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.goldPrimary,
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.goldGlow,
                    blurRadius: 16,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: isImageAvatar
                  ? Base64ImageView(
                      imageSource: avatarRaw,
                      width: 66,
                      height: 66,
                      fit: BoxFit.cover,
                    )
                  : Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.goldPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.navyDark,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    user.email ?? user.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (hasVerifiedCccd)
                        StatusBadge(
                          label: context.tr('Đã đủ hồ sơ CCCD', 'ID verified'),
                          type: StatusBadgeType.verified,
                          icon: Icons.verified_rounded,
                        )
                      else if (hasNumberOnly)
                        StatusBadge(
                          label: context.tr(
                            'Đã khai báo số (thiếu ảnh)',
                            'ID number added (missing photos)',
                          ),
                          type: StatusBadgeType.reserved,
                          icon: Icons.pending_outlined,
                        )
                      else
                        StatusBadge(
                          label: context.tr(
                            'Chưa cập nhật CCCD',
                            'ID not provided',
                          ),
                          type: StatusBadgeType.reserved,
                          icon: Icons.error_outline_rounded,
                        ),
                      if (user.roleName.trim().isNotEmpty)
                        StatusBadge(
                          label: DomainL10n.roleName(
                            user.roleName,
                            isEn: context.isEn,
                          ),
                          type: user.hasAdminAccess
                              ? StatusBadgeType.deposit
                              : StatusBadgeType.neutral,
                          showDot: false,
                        ),
                      if (!user.hasAdminAccess)
                        LoyaltyTierBadge(
                          tier: user.loyaltyTier,
                          short: true,
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Customer-facing loyalty membership summary card with progress bar to next tier.
class ProfileLoyaltySummaryCard extends StatelessWidget {
  const ProfileLoyaltySummaryCard({
    required this.user,
    super.key,
  });

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final tierMeta = getLoyaltyTierMeta(user.loyaltyTier, isEn: isEn);
    final progress = getNextTierProgress(
      tierCode: user.loyaltyTier,
      completedStays: user.completedStays,
      totalSpent: user.totalSpent,
      isEn: isEn,
    );
    final discountPct = user.loyaltyDiscountPercent > 0
        ? user.loyaltyDiscountPercent
        : tierMeta.discountPercent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tierMeta.backgroundColor,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: tierMeta.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tierMeta.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: tierMeta.foregroundColor,
                  ),
                ),
              ),
              Text(
                discountPct > 0
                    ? context.tr(
                        'Chiết khấu -$discountPct% tiền phòng',
                        '-$discountPct% room discount',
                      )
                    : context.tr('Tích lũy nâng hạng', 'Earn tier progress'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tierMeta.foregroundColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Text(
                context.tr(
                  'Đã hoàn thành: ${user.completedStays} lượt',
                  'Completed: ${user.completedStays} stays',
                ),
                style: TextStyle(fontSize: 12.5, color: tierMeta.foregroundColor),
              ),
              Text(
                context.tr(
                  'Tổng chi tiêu: ${CurrencyFormatter.formatVND(user.totalSpent)}',
                  'Total spent: ${CurrencyFormatter.formatVND(user.totalSpent)}',
                ),
                style: TextStyle(fontSize: 12.5, color: tierMeta.foregroundColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!progress.isMaxTier && progress.nextTier != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress.overallProgress,
                minHeight: 6,
                backgroundColor:
                    tierMeta.foregroundColor.withValues(alpha: 0.2),
                valueColor:
                    AlwaysStoppedAnimation<Color>(tierMeta.foregroundColor),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Còn ${progress.remainingStays} lượt hoặc ${CurrencyFormatter.formatVND(progress.remainingSpent)} để lên ${progress.nextTier!.label}.',
                '${progress.remainingStays} more stays or ${CurrencyFormatter.formatVND(progress.remainingSpent)} to reach ${progress.nextTier!.label}.',
              ),
              style: TextStyle(
                fontSize: 11.5,
                color: tierMeta.foregroundColor.withValues(alpha: 0.9),
              ),
            ),
          ] else
            Text(
              context.tr(
                'Bạn đang ở hạng thành viên cao nhất của khách sạn.',
                'You have reached our highest membership tier.',
              ),
              style: TextStyle(
                fontSize: 11.5,
                color: tierMeta.foregroundColor.withValues(alpha: 0.9),
              ),
            ),
        ],
      ),
    );
  }
}

/// Card granting privileged users quick navigation to the admin dashboard.
class ProfileAdminAccessCard extends StatelessWidget {
  const ProfileAdminAccessCard({
    required this.user,
    required this.onEnterAdmin,
    super.key,
  });

  final UserModel user;
  final VoidCallback onEnterAdmin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(
          color: AppColors.primaryBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'Quyền Quản Trị & Vận Hành',
                    'Admin & Operations Access',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              'Tài khoản ${user.roleName.isNotEmpty ? user.roleName : user.normalizedRoleId} có quyền chuyển sang bảng điều khiển nội bộ.',
              'Your ${DomainL10n.roleName(user.roleName.isNotEmpty ? user.roleName : user.normalizedRoleId, isEn: true)} account can open the internal operations console.',
            ),
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          LuxuryButton(
            key: const Key('profile_enter_admin_btn'),
            label: context.tr('Vào Trang Quản Trị', 'Open Admin Console'),
            icon: Icons.admin_panel_settings_rounded,
            variant: LuxuryButtonVariant.gold,
            fullWidth: true,
            onPressed: onEnterAdmin,
          ),
        ],
      ),
    );
  }
}

/// Icon + heading row dividing sections in the profile form card.
class ProfileSectionHeader extends StatelessWidget {
  const ProfileSectionHeader({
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
