import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:image_picker/image_picker.dart';

/// Helper for picking images, compressing under 1.5MB, and converting to `data:image/jpeg;base64,...`.
class ImageBase64Helper {
  ImageBase64Helper({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Strict < 1.5MB binary ceiling so Base64 stays well within backend `@Size(max = 3000000)` limits.
  static const int maxBytesDefault = 1500 * 1024;

  /// Avatar ceiling matching backend `ProfileUpdateRequest` (`@Size(max = 500000)` on Base64 string).
  static const int maxAvatarBytes = 350 * 1024;

  final ImagePicker _picker;

  /// Picks an image from [source], compresses it below [maxBytes], and returns a JPEG data URI.
  /// Returns `null` if the user cancels the picker.
  Future<String?> pickAndEncodeToBase64({
    required ImageSource source,
    int maxBytes = maxBytesDefault,
    int initialQuality = 85,
    int maxWidth = 1600,
    int maxHeight = 1600,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: maxWidth.toDouble(),
      maxHeight: maxHeight.toDouble(),
      imageQuality: initialQuality,
    );
    if (picked == null) return null;

    final compressed = await compressFileToUnderLimit(
      picked.path,
      maxBytes: maxBytes,
      initialQuality: initialQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    final encoded = encodeBytesToDataUri(compressed);
    if (encoded.length > 2800000) {
      throw FormatException(
        AppL10n.isEn
            ? 'Encoded image exceeds the allowed size limit.'
            : 'Ảnh sau khi mã hóa vượt quá dung lượng cho phép.',
      );
    }
    return encoded;
  }

  /// Compresses an image file iteratively until its byte size is <= [maxBytes].
  Future<Uint8List> compressFileToUnderLimit(
    String filePath, {
    int maxBytes = maxBytesDefault,
    int initialQuality = 85,
    int maxWidth = 1600,
    int maxHeight = 1600,
  }) async {
    final qualitySteps = <int>{
      initialQuality.clamp(10, 95),
      75,
      60,
      45,
      30,
      20,
      12,
    }.toList()
      ..sort((a, b) => b.compareTo(a));

    var currentWidth = maxWidth;
    var currentHeight = maxHeight;

    for (final quality in qualitySteps) {
      final result = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: currentWidth,
        minHeight: currentHeight,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (result != null && result.length <= maxBytes) {
        return result;
      }
      if (quality <= 45) {
        currentWidth = (currentWidth * 0.8).round().clamp(320, maxWidth);
        currentHeight = (currentHeight * 0.8).round().clamp(320, maxHeight);
      }
    }

    throw FormatException(
      AppL10n.isEn
          ? 'Unable to compress image below ${(maxBytes / (1024 * 1024)).toStringAsFixed(1)}MB.'
          : 'Không thể nén ảnh xuống dưới ${(maxBytes / (1024 * 1024)).toStringAsFixed(1)}MB.',
    );
  }

  /// Encodes raw [bytes] into a `data:<mimeType>;base64,...` URI string.
  static String encodeBytesToDataUri(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) {
    return 'data:$mimeType;base64,${base64Encode(bytes)}';
  }

  /// Decodes a Base64 string or `data:image/...;base64,...` URI into bytes.
  static Uint8List? decodeDataUri(String? dataUri) {
    if (dataUri == null) return null;
    final raw = dataUri.trim();
    if (raw.isEmpty) return null;
    try {
      final commaIdx = raw.indexOf(',');
      final payload =
          (raw.toLowerCase().startsWith('data:') && commaIdx != -1)
              ? raw.substring(commaIdx + 1)
              : raw;
      final sanitized = payload.replaceAll(RegExp(r'\s+'), '');
      if (sanitized.isEmpty) return null;
      return base64Decode(sanitized);
    } catch (_) {
      return null;
    }
  }
}
