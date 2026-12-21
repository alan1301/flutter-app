import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/image_base64_helper.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:image_picker/image_picker.dart';

export 'package:hotel_mobile_app/features/auth/widgets/auth_form_helpers.dart';

/// Interactive card for selecting/capturing an ID card image, compressing < 1.5MB, and previewing Base64.
class CccdUploadPicker extends ConsumerStatefulWidget {
  const CccdUploadPicker({
    required this.label,
    required this.onImageChanged,
    super.key,
    this.subtitle,
    this.imageBase64,
    this.enabled = true,
  });

  final String label;
  final String? subtitle;
  final String? imageBase64;
  final ValueChanged<String?> onImageChanged;
  final bool enabled;

  @override
  ConsumerState<CccdUploadPicker> createState() => _CccdUploadPickerState();
}

class _CccdUploadPickerState extends ConsumerState<CccdUploadPicker> {
  bool _isProcessing = false;

  bool get _hasImage =>
      widget.imageBase64 != null && widget.imageBase64!.trim().isNotEmpty;

  Future<void> _showSourcePicker() async {
    if (!widget.enabled || _isProcessing) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppColors.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderColor,
                      borderRadius: BorderRadius.circular(AppColors.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.label,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.navyDark,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Ảnh được tự động nén dưới 1.5MB để đảm bảo xác thực nhanh chóng.',
                    'Photos are automatically compressed under 1.5MB for fast verification.',
                  ),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.navyDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.goldPrimary,
                    ),
                  ),
                  title: Text(
                    context.tr('Chụp ảnh bằng Camera', 'Take photo with Camera'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    context.tr(
                      'Chụp trực tiếp giấy tờ tùy thân',
                      'Capture your ID document directly',
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.goldPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.goldDark,
                    ),
                  ),
                  title: Text(
                    context.tr('Chọn từ Thư viện ảnh', 'Choose from Gallery'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    context.tr('Hỗ trợ JPG, PNG, WEBP', 'Supports JPG, PNG, WEBP'),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_hasImage) ...[
                  const Divider(),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.dangerDark,
                      ),
                    ),
                    title: Text(
                      context.tr('Xóa ảnh hiện tại', 'Remove current photo'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.dangerDark,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      widget.onImageChanged('');
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _isProcessing = true);
    try {
      final helper = ref.read(imageBase64HelperProvider);
      final encoded = await helper.pickAndEncodeToBase64(
        source: source,
        maxBytes: ImageBase64Helper.maxBytesDefault,
      );
      if (!mounted) return;
      if (encoded != null && encoded.isNotEmpty) {
        widget.onImageChanged(encoded);
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      final message = e.message.trim().isNotEmpty
          ? e.message.trim()
          : context.tr(
              'Ảnh không hợp lệ hoặc vượt quá dung lượng cho phép (< 1.5MB).',
              'Invalid image or file exceeds the allowed size (< 1.5MB).',
            );
      ToastHelper.error(
        context,
        message,
        title: context.tr('Không thể xử lý ảnh', 'Unable to process image'),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code.toLowerCase();
      final String message;
      if (code.contains('camera_access_denied') ||
          (code.contains('denied') && source == ImageSource.camera)) {
        message = context.tr(
          'Ứng dụng chưa được cấp quyền truy cập Camera. Vui lòng bật quyền Camera trong Cài đặt.',
          'Camera permission is required. Please enable Camera access in Settings.',
        );
      } else if (code.contains('photo_access_denied') ||
          code.contains('storage') ||
          (code.contains('denied') && source == ImageSource.gallery)) {
        message = context.tr(
          'Ứng dụng chưa được cấp quyền truy cập Thư viện ảnh. Vui lòng bật quyền Ảnh trong Cài đặt.',
          'Photo library permission is required. Please enable Photos access in Settings.',
        );
      } else if (code.contains('camera')) {
        message = context.tr(
          'Không thể mở Camera trên thiết bị này. Vui lòng thử chọn ảnh từ Thư viện.',
          'Unable to open the camera on this device. Please choose a photo from Gallery.',
        );
      } else {
        message = context.tr(
          'Không thể truy cập ảnh từ thiết bị. Vui lòng kiểm tra quyền truy cập và thử lại.',
          'Unable to access photos on this device. Please check permissions and try again.',
        );
      }
      ToastHelper.error(
        context,
        message,
        title: context.tr('Không thể truy cập ảnh', 'Unable to access photo'),
      );
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        context.tr(
          'Không thể xử lý ảnh lúc này. Vui lòng chọn ảnh khác và thử lại.',
          'Unable to process this image right now. Please select another photo.',
        ),
        title: context.tr('Không thể xử lý ảnh', 'Unable to process image'),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.backgroundLight,
      borderRadius: BorderRadius.circular(AppColors.radiusMd),
      child: InkWell(
        onTap: widget.enabled && !_isProcessing ? _showSourcePicker : null,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        child: Container(
          height: 158,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppColors.radiusMd),
            border: Border.all(
              color: _hasImage
                  ? AppColors.goldPrimary
                  : AppColors.borderColor,
              width: 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_hasImage)
                Base64ImageView(
                  imageSource: widget.imageBase64,
                  fit: BoxFit.cover,
                )
              else
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.navyDark.withValues(alpha: 0.06),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_a_photo_rounded,
                          color: AppColors.goldDark,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.navyDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle ??
                            context.tr(
                              'Camera hoặc Thư viện (< 1.5MB)',
                              'Camera or Gallery (< 1.5MB)',
                            ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              if (_hasImage) ...[
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navyDark.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(AppColors.radiusFull),
                    ),
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navyDark.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(AppColors.radiusFull),
                      border: Border.all(
                        color: AppColors.goldPrimary.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.camera_alt_rounded,
                          size: 12,
                          color: AppColors.goldPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.tr('Đổi ảnh', 'Change'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_isProcessing)
                Container(
                  color: AppColors.navyDark.withValues(alpha: 0.55),
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.goldPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
