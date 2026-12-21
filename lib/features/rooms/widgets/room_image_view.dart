import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/brand_logo.dart';
import 'package:hotel_mobile_app/core/widgets/status_badge.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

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
  if (normalized == RoomStatus.maintenance) {
    return StatusBadge(
      key: key,
      label: 'Bảo trì',
      type: StatusBadgeType.neutral,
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

/// Maps date-range `availabilityState` (or falls back to physical `status`) to a [StatusBadge].
StatusBadge buildRoomAvailabilityBadge(
  RoomModel room, {
  Key? key,
  bool compact = false,
}) {
  final rawState = room.availabilityState?.trim().toUpperCase();
  if (rawState == null || rawState.isEmpty) {
    return buildRoomStatusBadge(room.status, key: key, compact: compact);
  }
  return switch (rawState) {
    RoomAvailabilityState.available => StatusBadge(
        key: key,
        label: 'Còn trống',
        type: StatusBadgeType.available,
        compact: compact,
      ),
    RoomAvailabilityState.held => StatusBadge(
        key: key,
        label: 'Đang giữ chỗ',
        type: StatusBadgeType.reserved,
        compact: compact,
      ),
    RoomAvailabilityState.booked => StatusBadge(
        key: key,
        label: 'Đã kín ngày này',
        type: StatusBadgeType.occupied,
        compact: compact,
      ),
    RoomAvailabilityState.occupied => StatusBadge(
        key: key,
        label: 'Đang thuê',
        type: StatusBadgeType.occupied,
        compact: compact,
      ),
    RoomAvailabilityState.cleaning => StatusBadge(
        key: key,
        label: 'Đang dọn',
        type: StatusBadgeType.cleaning,
        compact: compact,
      ),
    RoomAvailabilityState.maintenance => StatusBadge(
        key: key,
        label: 'Bảo trì',
        type: StatusBadgeType.neutral,
        compact: compact,
      ),
    _ => buildRoomStatusBadge(room.status, key: key, compact: compact),
  };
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
      color: AppColors.surfaceRecessed,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: const [
          BrandLogo(width: 44, height: 36),
          SizedBox(height: 6),
          Text(
            'GRAND HOTEL',
            style: TextStyle(
              color: AppColors.onSurfaceMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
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
      color: AppColors.surfaceRecessed,
      alignment: Alignment.center,
      child: const Icon(
        Icons.bed_rounded,
        size: 32,
        color: AppColors.onSurfaceSubtle,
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
