import 'package:e_commerce_app/core/utils/app_colors.dart';
import 'package:e_commerce_app/core/utils/responsive_layout.dart';
import 'package:flutter/material.dart';

/// Animated skeleton shimmer placeholder for Home and Category loading states.
class CatalogShimmerLoading extends StatefulWidget {
  final bool isCategoryTab;

  const CatalogShimmerLoading({super.key, this.isCategoryTab = false});

  @override
  State<CatalogShimmerLoading> createState() => _CatalogShimmerLoadingState();
}

class _CatalogShimmerLoadingState extends State<CatalogShimmerLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? AppColors.surfaceCardDark : AppColors.surfaceSoft;
    final highlightColor =
        isDark ? AppColors.surfaceSoftDark : AppColors.white1;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final color = Color.lerp(
          baseColor,
          highlightColor,
          (t < 0.5 ? t * 2 : (1 - t) * 2),
        )!;

        if (widget.isCategoryTab) {
          return ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: 5,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, __) => _box(height: 86, radius: 18, color: color),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth;
            final cols = ResponsiveLayout.productGridColumns(maxWidth);
            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Carousel skeleton
                  _box(
                    height: ResponsiveLayout.carouselHeight(maxWidth),
                    radius: 20,
                    color: color,
                  ),
                  const SizedBox(height: 16),
                  // Filter chips skeleton
                  Row(
                    children: [
                      _box(width: 68, height: 34, radius: 18, color: color),
                      const SizedBox(width: 8),
                      _box(width: 92, height: 34, radius: 18, color: color),
                      const SizedBox(width: 8),
                      _box(width: 84, height: 34, radius: 18, color: color),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Product grid skeleton
                  GridView.builder(
                    itemCount: cols * 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio:
                          ResponsiveLayout.productAspectRatio(maxWidth),
                    ),
                    itemBuilder: (_, __) => _box(radius: 18, color: color),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _box({
    double? width,
    double? height,
    required double radius,
    required Color color,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
