import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/avatar_helper.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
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
                        const StatusBadge(
                          label: 'Đã đủ hồ sơ CCCD',
                          type: StatusBadgeType.verified,
                          icon: Icons.verified_rounded,
                        )
                      else if (hasNumberOnly)
                        const StatusBadge(
                          label: 'Đã khai báo số (thiếu ảnh)',
                          type: StatusBadgeType.reserved,
                          icon: Icons.pending_outlined,
                        )
                      else
                        const StatusBadge(
                          label: 'Chưa cập nhật CCCD',
                          type: StatusBadgeType.reserved,
                          icon: Icons.error_outline_rounded,
                        ),
                      if (user.roleName.trim().isNotEmpty)
                        StatusBadge(
                          label: user.roleName,
                          type: user.hasAdminAccess
                              ? StatusBadgeType.deposit
                              : StatusBadgeType.neutral,
                          showDot: false,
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
                  'Quyền Quản Trị & Vận Hành',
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
            'Tài khoản ${user.roleName.isNotEmpty ? user.roleName : user.normalizedRoleId} có quyền chuyển sang bảng điều khiển nội bộ.',
            style: const TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          LuxuryButton(
            key: const Key('profile_enter_admin_btn'),
            label: 'Vào Trang Quản Trị',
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
