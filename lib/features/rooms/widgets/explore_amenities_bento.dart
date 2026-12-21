import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/constants/bank_config.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/theme/app_theme.dart';

/// 5-star amenities bento section displayed below the room catalog on Explore.
class ExploreAmenitiesBento extends StatelessWidget {
  const ExploreAmenitiesBento({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TIỆN ÍCH ĐẶC QUYỀN',
            style: AppTheme.monoStyle(
              fontSize: 11,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chuẩn Mực Dịch Vụ 5 Sao',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.onSurface,
                  fontSize: 20,
                ),
          ),
          const SizedBox(height: 14),
          _BentoTile(
            icon: Icons.restaurant_rounded,
            title: 'Buffet sáng Michelin & Lotus Spa',
            subtitle:
                'Ẩm thực tinh hoa quốc tế mỗi sáng và liệu trình trị liệu thảo mộc cao cấp tại Lotus Spa.',
            backgroundColor: AppColors.surface,
            borderColor: AppColors.hairline,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.badge_rounded,
            title: 'Định danh CCCD điện tử',
            subtitle:
                'Tải lên CCCD 2 mặt một lần ngay trên hồ sơ để check-in nhanh tại quầy lễ tân.',
            backgroundColor: AppColors.primarySoft,
            borderColor: AppColors.primaryBorder,
            accentColor: AppColors.primary,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.qr_code_2_rounded,
            title: 'Thanh toán VietQR NAPAS 24/7',
            subtitle:
                'Giữ chỗ phòng trong 10 phút và quét mã MB Bank (${BankConfig.accountNo}) đối soát tức thì.',
            backgroundColor: AppColors.surface,
            borderColor: AppColors.hairline,
          ),
          const SizedBox(height: 10),
          _BentoTile(
            icon: Icons.airport_shuttle_rounded,
            title: 'Đưa đón sân bay & Check-in 24h',
            subtitle:
                'Xe riêng đón tiễn tận sảnh và đội ngũ lễ tân trực 24/7 hỗ trợ nhận/trả phòng linh hoạt.',
            backgroundColor: AppColors.surfaceRecessed,
            borderColor: AppColors.hairline,
          ),
        ],
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.borderColor,
    this.accentColor = AppColors.primary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final Color borderColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
