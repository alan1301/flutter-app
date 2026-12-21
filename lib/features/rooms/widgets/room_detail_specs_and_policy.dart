import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Room specifications grid, description, 5-star amenities wrap, and deposit policy card.
class RoomDetailSpecsAndPolicy extends StatelessWidget {
  const RoomDetailSpecsAndPolicy({
    required this.room,
    super.key,
  });

  final RoomModel room;

  static const List<({IconData icon, String label})> _fiveStarAmenities = [
    (icon: Icons.wifi_rounded, label: 'Wi-Fi tốc độ cao'),
    (icon: Icons.tv_rounded, label: 'TV 4K Smart'),
    (icon: Icons.local_bar_rounded, label: 'Minibar cao cấp'),
    (icon: Icons.bathtub_outlined, label: 'Bồn tắm đá cẩm thạch'),
    (icon: Icons.ac_unit_rounded, label: 'Điều hòa trung tâm'),
    (icon: Icons.room_service_rounded, label: 'Phục vụ phòng 24/7'),
    (icon: Icons.lock_rounded, label: 'Két sắt an toàn'),
    (icon: Icons.balcony_rounded, label: 'Ban công riêng'),
  ];

  @override
  Widget build(BuildContext context) {
    final bedsText = (room.beds != null && room.beds!.trim().isNotEmpty)
        ? room.beds!.trim()
        : 'Giường King Luxury';
    final sizeText = (room.size != null && room.size!.trim().isNotEmpty)
        ? room.size!.trim()
        : '38 m²';
    final viewText = (room.view != null && room.view!.trim().isNotEmpty)
        ? room.view!.trim()
        : 'Hướng biển & thành phố';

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
              label: 'Loại giường',
              value: bedsText,
            ),
            _SpecTile(
              icon: Icons.straighten_rounded,
              label: 'Diện tích',
              value: sizeText,
            ),
            _SpecTile(
              icon: Icons.landscape_rounded,
              label: 'Tầm nhìn',
              value: viewText,
            ),
            _SpecTile(
              icon: Icons.group_rounded,
              label: 'Sức chứa',
              value: 'Tối đa ${room.maxGuests} khách',
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          'Không Gian & Trải Nghiệm',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.onSurface,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '${room.name} (${room.type}) được thiết kế tinh tế với nội thất gỗ quý, ánh sáng tự nhiên ngập tràn và đầy đủ tiện nghi đẳng cấp hoàng gia dành cho kỳ nghỉ dưỡng trọn vẹn tại Grand Hotel & Resorts.',
          style: const TextStyle(
            color: AppColors.onSurfaceMuted,
            fontSize: 14,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Tiện Nghi Chi Tiết 5 Sao',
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
                        item.label,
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
            children: const [
              Row(
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chính Sách Đặt Cọc 5 Sao',
                      style: TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              _PolicyBullet(
                text:
                    'Linh hoạt lựa chọn đặt cọc 50% giữ phòng ngay, thanh toán 100%, hoặc 0% cọc (thanh toán khi nhận phòng).',
              ),
              SizedBox(height: 8),
              _PolicyBullet(
                text:
                    'Thanh toán VietQR giữ chỗ phòng tự động trong 10 phút với đối soát giao dịch an toàn và chính xác.',
              ),
              SizedBox(height: 8),
              _PolicyBullet(
                text:
                    'Giờ nhận phòng (Check-in): 14:00 • Giờ trả phòng (Check-out): 12:00 trưa ngày hôm sau.',
              ),
              SizedBox(height: 8),
              _PolicyBullet(
                text:
                    'Quý khách vui lòng định danh CCCD / Hộ chiếu hợp lệ để hoàn tất đăng ký tạm trú theo quy định.',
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
