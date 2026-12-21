import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';

/// Opens a fullscreen pinch-to-zoom dialog for inspecting a CCCD image.
void showCccdFullscreenZoom(
  BuildContext context, {
  required String title,
  required String imageSource,
}) {
  showDialog<void>(
    context: context,
    builder: (dialogCtx) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('cccd_zoom_close_btn'),
                    tooltip: dialogCtx.tr('Đóng ảnh phóng to', 'Close zoom'),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                key: const Key('cccd_interactive_viewer'),
                minScale: 0.8,
                maxScale: 5.0,
                child: Center(
                  child: Base64ImageView(
                    imageSource: imageSource,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                dialogCtx.tr(
                  'Chụm hai ngón tay để phóng to / thu nhỏ ảnh CCCD',
                  'Pinch with two fingers to zoom in / out',
                ),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Preview slot card for either the front or back image of a guest CCCD.
class CccdImageSlot extends StatelessWidget {
  const CccdImageSlot({
    required this.label,
    required this.imageSource,
    super.key,
    this.onTap,
  });

  final String label;
  final String imageSource;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageSource.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (hasImage)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Container(
                  height: 144,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Base64ImageView(
                    imageSource: imageSource,
                    width: double.infinity,
                    height: 144,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.navyDark.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.zoom_in_rounded,
                      color: AppColors.goldLight,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            height: 144,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.hide_image_outlined,
                  size: 28,
                  color: AppColors.textMuted.withValues(alpha: 0.8),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('Chưa cập nhật ảnh CCCD', 'No ID photo uploaded'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
