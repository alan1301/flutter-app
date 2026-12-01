import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/currency_formatter.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/room_model.dart';
import 'package:shimmer/shimmer.dart';

/// Maps a canonical room status string (`RoomStatus`) to a styled [StatusBadge].
StatusBadge buildRoomStatusBadge(
  String status, {
  Key? key,
  bool compact = false,
}) {
  final normalized = status.trim();
  if (normalized == RoomStatus.available) {
    return StatusBadge(
      key: key,
      label: 'Còn trống',
      type: StatusBadgeType.available,
      compact: compact,
    );
  }
  if (normalized == RoomStatus.occupied) {
    return StatusBadge(
      key: key,
      label: 'Đang thuê',
      type: StatusBadgeType.occupied,
      compact: compact,
    );
  }
  if (normalized == RoomStatus.reserved) {
    return StatusBadge(
      key: key,
      label: 'Đã đặt',
      type: StatusBadgeType.reserved,
      compact: compact,
    );
  }
  return StatusBadge(
    key: key,
    label: normalized.isNotEmpty ? normalized : 'Đang dọn',
    type: StatusBadgeType.cleaning,
    compact: compact,
  );
}

/// Renders a room image from HTTP(S) via [CachedNetworkImage] or Base64 via [Base64ImageView].
class RoomImageView extends StatelessWidget {
  const RoomImageView({
    required this.imageSource,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String? imageSource;
  final double? width;
  final double? height;
  final BoxFit fit;

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyDark, AppColors.navyAccent],
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.hotel_class_rounded,
            size: 38,
            color: AppColors.goldPrimary.withValues(alpha: 0.78),
          ),
          const SizedBox(height: 6),
          Text(
            'GRAND HOTEL',
            style: TextStyle(
              color: AppColors.goldLight.withValues(alpha: 0.8),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaticLoadingPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.navyCard,
      alignment: Alignment.center,
      child: Icon(
        Icons.bed_rounded,
        size: 34,
        color: AppColors.goldPrimary.withValues(alpha: 0.45),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageSource?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildFallback();
    }

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: trimmed,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) => _buildStaticLoadingPlaceholder(),
        errorWidget: (context, url, error) => _buildFallback(),
      );
    }

    return Base64ImageView(
      imageSource: trimmed,
      width: width,
      height: height,
      fit: fit,
      placeholder: _buildStaticLoadingPlaceholder(),
      errorWidget: _buildFallback(),
    );
  }
}

/// 5-star room catalog card matching `LandingRoomsView.jsx`.
class RoomCard extends StatelessWidget {
  const RoomCard({
    required this.room,
    required this.onTap,
    required this.onBookPressed,
    super.key,
  });

  final RoomModel room;
  final VoidCallback onTap;
  final VoidCallback onBookPressed;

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

    return Card(
      key: Key('room_card_${room.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 196,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RoomImageView(
                    imageSource: room.image,
                    width: double.infinity,
                    height: 196,
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.12),
                            Colors.transparent,
                            AppColors.navyDark.withValues(alpha: 0.72),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: buildRoomStatusBadge(room.status, compact: true),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navyDark.withValues(alpha: 0.82),
                        borderRadius:
                            BorderRadius.circular(AppColors.radiusFull),
                        border: Border.all(
                          color: AppColors.goldPrimary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.vpn_key_rounded,
                            size: 13,
                            color: AppColors.goldPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'PHÒNG ${room.id}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.type.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.goldDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    room.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.navyDark,
                          fontSize: 20,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.bed_rounded,
                          label: bedsText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.straighten_rounded,
                          label: sizeText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.group_rounded,
                          label: 'Tối đa ${room.maxGuests} khách',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AmenityLine(
                          icon: Icons.landscape_rounded,
                          label: viewText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              CurrencyFormatter.formatVND(room.price),
                              style: const TextStyle(
                                color: AppColors.navyDark,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'mỗi đêm (chưa VAT)',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (room.isAvailable)
                        LuxuryButton(
                          key: Key('room_book_btn_${room.id}'),
                          label: 'Đặt Ngay',
                          icon: Icons.calendar_month_rounded,
                          variant: LuxuryButtonVariant.gold,
                          isSmall: true,
                          onPressed: onBookPressed,
                        )
                      else
                        LuxuryButton(
                          key: Key('room_unavailable_btn_${room.id}'),
                          label: 'Hết phòng',
                          icon: Icons.lock_outline_rounded,
                          variant: LuxuryButtonVariant.dark,
                          isSmall: true,
                          onPressed: null,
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

class _AmenityLine extends StatelessWidget {
  const _AmenityLine({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.goldDark),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shimmer loading skeleton matching [RoomCard] proportions.
class RoomShimmerCard extends StatelessWidget {
  const RoomShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Shimmer.fromColors(
        baseColor: const Color(0xFFE2E8F0),
        highlightColor: const Color(0xFFF8FAFC),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 196,
              width: double.infinity,
              color: Colors.white,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 12, width: 84, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 22, width: 210, color: Colors.white),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: Container(height: 14, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(child: Container(height: 14, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Container(height: 14, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(child: Container(height: 14, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(height: 22, width: 120, color: Colors.white),
                      Container(
                        height: 36,
                        width: 110,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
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
