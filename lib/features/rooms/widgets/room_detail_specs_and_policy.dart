import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/l10n/domain_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Room specifications grid, description, 5-star amenities wrap, and deposit policy card.
class RoomDetailSpecsAndPolicy extends StatelessWidget {
  const RoomDetailSpecsAndPolicy({
    required this.room,
    super.key,
  });

  final RoomModel room;

  static const List<({IconData icon, String vi, String en})>
      _fiveStarAmenities = [
    (icon: Icons.wifi_rounded, vi: 'Wi-Fi tốc độ cao', en: 'High-speed Wi-Fi'),
    (icon: Icons.tv_rounded, vi: 'TV 4K Smart', en: '4K Smart TV'),
    (icon: Icons.local_bar_rounded, vi: 'Minibar cao cấp', en: 'Premium minibar'),
    (icon: Icons.bathtub_outlined, vi: 'Bồn tắm đá cẩm thạch', en: 'Marble soaking tub'),
    (icon: Icons.ac_unit_rounded, vi: 'Điều hòa trung tâm', en: 'Central A/C'),
    (icon: Icons.room_service_rounded, vi: 'Phục vụ phòng 24/7', en: '24/7 Room service'),
    (icon: Icons.lock_rounded, vi: 'Két sắt an toàn', en: 'In-room safe'),
    (icon: Icons.balcony_rounded, vi: 'Ban công riêng', en: 'Private balcony'),
  ];

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final bedsText = (room.beds != null && room.beds!.trim().isNotEmpty)
        ? DomainL10n.roomMeta(room.beds!.trim(), isEn: isEn)
        : context.tr('Giường King Luxury', 'Luxury King Bed');
    final sizeText = (room.size != null && room.size!.trim().isNotEmpty)
        ? room.size!.trim()
        : '38 m²';
    final viewText = (room.view != null && room.view!.trim().isNotEmpty)
        ? DomainL10n.roomMeta(room.view!.trim(), isEn: isEn)
        : context.tr('Hướng biển & thành phố', 'Ocean & city view');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            _SpecTile(
              icon: Icons.bed_rounded,
              label: context.tr('Loại giường', 'Bed type'),
              value: bedsText,
            ),
            _SpecTile(
              icon: Icons.straighten_rounded,
              label: context.tr('Diện tích', 'Area'),
              value: sizeText,
            ),
            _SpecTile(
              icon: Icons.landscape_rounded,
              label: context.tr('Tầm nhìn', 'View'),
              value: viewText,
            ),
            _SpecTile(
              icon: Icons.group_rounded,
              label: context.tr('Sức chứa', 'Capacity'),
              value: context.tr(
                'Tối đa ${room.maxGuests} khách',
                'Up to ${room.maxGuests} guests',
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          context.tr('Không Gian & Trải Nghiệm', 'Space & Experience'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.onSurface,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            '${room.name} (${room.type}) được thiết kế tinh tế với nội thất gỗ quý, ánh sáng tự nhiên ngập tràn và đầy đủ tiện nghi đẳng cấp hoàng gia dành cho kỳ nghỉ dưỡng trọn vẹn tại Grand Hotel & Resorts.',
            '${room.name} (${DomainL10n.roomType(room.type, isEn: true)}) combines refined natural timber, generous daylight, and curated five-star amenities for an effortless stay at Grand Hotel & Resorts.',
          ),
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 14,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          context.tr('Tiện Nghi Chi Tiết 5 Sao', 'Five-Star Amenities'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.onSurface,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _fiveStarAmenities
              .map(
                (item) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.circular(AppColors.radiusControl),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.tr(item.vi, item.en),
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        Container(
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
                    Icons.verified_user_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.tr(
                        'Chính Sách Đặt Cọc 5 Sao',
                        '5-Star Deposit Policy',
                      ),
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _PolicyBullet(
                text: context.tr(
                  'Linh hoạt lựa chọn đặt cọc 50% giữ phòng ngay, thanh toán 100%, hoặc 0% cọc (thanh toán khi nhận phòng).',
                  'Choose flexibly between 50% deposit, 100% upfront payment, or 0% deposit (pay at check-in).',
                ),
              ),
              const SizedBox(height: 8),
              _PolicyBullet(
                text: context.tr(
                  'Thanh toán VietQR giữ chỗ phòng tự động theo thời hạn đếm ngược trên mã thanh toán với đối soát giao dịch an toàn.',
                  'VietQR automatically holds your room for the countdown period shown on the payment screen with verified reconciliation.',
                ),
              ),
              const SizedBox(height: 8),
              _PolicyBullet(
                text: context.tr(
                  'Giờ nhận phòng (Check-in): 14:00 • Giờ trả phòng (Check-out): 12:00 trưa ngày hôm sau.',
                  'Check-in: 14:00 • Check-out: 12:00 noon on departure day.',
                ),
              ),
              const SizedBox(height: 8),
              _PolicyBullet(
                text: context.tr(
                  'Quý khách vui lòng định danh CCCD / Hộ chiếu hợp lệ để hoàn tất đăng ký tạm trú theo quy định.',
                  'Please provide a valid National ID / Passport to complete guest registration upon arrival.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusControl),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.onSurfaceSubtle,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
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

class _PolicyBullet extends StatelessWidget {
  const _PolicyBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(
            Icons.check_circle_rounded,
            size: 15,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
