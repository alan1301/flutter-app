import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';

/// Displays the official Grand Hotel & Resorts monogram logo asset.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.semanticLabel = 'Grand Hotel & Resorts',
  });

  final double? width;
  final double? height;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fallbackSize = (width ?? height ?? 32) * 0.45;
    return Image.asset(
      'assets/images/brand_logo.png',
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.high,
      semanticLabel: semanticLabel,
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: width,
          height: height,
          child: Center(
            child: Text(
              'GH',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: fallbackSize.clamp(11.0, 24.0),
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
        );
      },
    );
  }
}
