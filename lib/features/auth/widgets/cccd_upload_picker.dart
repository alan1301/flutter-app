import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/providers/core_providers.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/image_base64_helper.dart';
import 'package:hotel_mobile_app/core/widgets/base64_image_view.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:image_picker/image_picker.dart';

/// Forces text input into uppercase while preserving the user's cursor selection.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) {
      return newValue;
    }
    return newValue.copyWith(
      text: upper,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

/// Luxury inline alert banner for displaying API errors (including HTTP 429 rate limits).
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({
    required this.message,
    super.key,
    this.isRateLimited = false,
    this.onDismiss,
  });

  final String message;
  final bool isRateLimited;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isRateLimited ? AppColors.warningLight : AppColors.dangerLight;
    final borderColor =
        isRateLimited ? AppColors.warning : AppColors.danger;
    final textColor =
        isRateLimited ? AppColors.warningDark : AppColors.dangerDark;
    final icon =
        isRateLimited ? Icons.timer_outlined : Icons.error_outline_rounded;
    final title = isRateLimited
        ? 'Quá nhiều yêu cầu (429)'
        : 'Thông báo từ hệ thống';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        border: Border.all(color: borderColor.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(Icons.close_rounded, color: textColor, size: 18),
              tooltip: 'Đóng thông báo',
            ),
        ],
      ),
    );
  }
}

/// Interactive card for selecting/capturing an ID card image, compressing < 1.5MB, and previewing Base64.
class CccdUploadPicker extends ConsumerStatefulWidget {
  const CccdUploadPicker({
    required this.label,
    required this.onImageChanged,
    super.key,
    this.subtitle = 'Camera hoặc Thư viện (< 1.5MB)',
    this.imageBase64,
    this.enabled = true,
  });

  final String label;
  final String subtitle;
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
                const Text(
                  'Ảnh được tự động nén dưới 1.5MB để đảm bảo xác thực nhanh chóng.',
                  style: TextStyle(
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
                  title: const Text(
                    'Chụp ảnh bằng Camera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Chụp trực tiếp giấy tờ tùy thân'),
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
                  title: const Text(
                    'Chọn từ Thư viện ảnh',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Hỗ trợ JPG, PNG, WEBP'),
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
                    title: const Text(
                      'Xóa ảnh hiện tại',
                      style: TextStyle(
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
          : 'Ảnh không hợp lệ hoặc vượt quá dung lượng cho phép (< 1.5MB).';
      ToastHelper.error(
        context,
        message,
        title: 'Không thể xử lý ảnh',
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code.toLowerCase();
      final String message;
      if (code.contains('camera_access_denied') ||
          (code.contains('denied') && source == ImageSource.camera)) {
        message =
            'Ứng dụng chưa được cấp quyền truy cập Camera. Vui lòng bật quyền Camera trong Cài đặt.';
      } else if (code.contains('photo_access_denied') ||
          code.contains('storage') ||
          (code.contains('denied') && source == ImageSource.gallery)) {
        message =
            'Ứng dụng chưa được cấp quyền truy cập Thư viện ảnh. Vui lòng bật quyền Ảnh trong Cài đặt.';
      } else if (code.contains('camera')) {
        message =
            'Không thể mở Camera trên thiết bị này. Vui lòng thử chọn ảnh từ Thư viện.';
      } else {
        message =
            'Không thể truy cập ảnh từ thiết bị. Vui lòng kiểm tra quyền truy cập và thử lại.';
      }
      ToastHelper.error(
        context,
        message,
        title: 'Không thể truy cập ảnh',
      );
    } catch (_) {
      if (!mounted) return;
      ToastHelper.error(
        context,
        'Không thể xử lý ảnh lúc này. Vui lòng chọn ảnh khác và thử lại.',
        title: 'Không thể xử lý ảnh',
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
                        widget.subtitle,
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
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.camera_alt_rounded,
                          size: 12,
                          color: AppColors.goldPrimary,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Đổi ảnh',
                          style: TextStyle(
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
