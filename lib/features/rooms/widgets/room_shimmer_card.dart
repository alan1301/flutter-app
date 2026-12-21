import 'package:flutter/material.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:shimmer/shimmer.dart';

/// Shimmer loading skeleton matching `RoomCard` proportions.
class RoomShimmerCard extends StatelessWidget {
  const RoomShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Shimmer.fromColors(
        baseColor: AppColors.surfaceRecessed,
        highlightColor: AppColors.surface,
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
                          borderRadius:
                              BorderRadius.circular(AppColors.radiusControl),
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
