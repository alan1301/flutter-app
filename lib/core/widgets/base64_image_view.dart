import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:shimmer/shimmer.dart';

/// Safely renders either an HTTP/HTTPS image URL or a `data:image/...;base64,...` payload.
class Base64ImageView extends StatefulWidget {
  const Base64ImageView({
    required this.imageSource,
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  final String? imageSource;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  @override
  State<Base64ImageView> createState() => _Base64ImageViewState();
}

class _Base64ImageViewState extends State<Base64ImageView> {
  Uint8List? _decodedBytes;
  bool _isNetworkUrl = false;
  bool _hasDecodeError = false;

  @override
  void initState() {
    super.initState();
    _parseImageSource();
  }

  @override
  void didUpdateWidget(covariant Base64ImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageSource != widget.imageSource) {
      _parseImageSource();
    }
  }

  void _parseImageSource() {
    _decodedBytes = null;
    _isNetworkUrl = false;
    _hasDecodeError = false;

    final raw = widget.imageSource?.trim();
    if (raw == null || raw.isEmpty) {
      return;
    }

    final lower = raw.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      _isNetworkUrl = true;
      return;
    }

    try {
      // Strip `data:image/...;base64,` metadata header when present.
      final commaIndex = raw.indexOf(',');
      final payload = (lower.startsWith('data:') && commaIndex != -1)
          ? raw.substring(commaIndex + 1)
          : raw;
      final sanitized = payload.replaceAll(RegExp(r'\s+'), '');
      if (sanitized.isEmpty) {
        _hasDecodeError = true;
        return;
      }
      _decodedBytes = base64Decode(sanitized);
    } catch (_) {
      _hasDecodeError = true;
    }
  }

  Widget _buildFallback() {
    return widget.errorWidget ??
        Container(
          width: widget.width,
          height: widget.height,
          color: AppColors.navyCard,
          alignment: Alignment.center,
          child: Icon(
            Icons.hotel_rounded,
            size: 32,
            color: AppColors.goldPrimary.withValues(alpha: 0.7),
          ),
        );
  }

  Widget _buildLoadingShimmer() {
    return widget.placeholder ??
        Shimmer.fromColors(
          baseColor: const Color(0xFFE2E8F0),
          highlightColor: const Color(0xFFF8FAFC),
          child: Container(
            width: widget.width,
            height: widget.height,
            color: Colors.white,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.imageSource?.trim();
    Widget content;

    if (source == null || source.isEmpty || _hasDecodeError) {
      content = _buildFallback();
    } else if (_isNetworkUrl) {
      content = CachedNetworkImage(
        imageUrl: source,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        placeholder: (context, url) => _buildLoadingShimmer(),
        errorWidget: (context, url, error) => _buildFallback(),
      );
    } else if (_decodedBytes != null) {
      content = Image.memory(
        _decodedBytes!,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    } else {
      content = _buildFallback();
    }

    if (widget.borderRadius != null) {
      return ClipRRect(
        borderRadius: widget.borderRadius!,
        child: content,
      );
    }
    return content;
  }
}
