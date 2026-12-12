import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/yuyuyu_assets.dart';

({Color base, Color highlight, Color card, Color surface}) _shimmerPalette(
  BuildContext context,
) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isYuYuYu = context.isYuYuYu;
  return (
    base: isYuYuYu
        ? YuYuYuAssets.twilightCard
        : (isDark ? AppColors.shimmerBase : const Color(0xFFE5E7EB)),
    highlight: isYuYuYu
        ? YuYuYuAssets.twilightBorder
        : (isDark ? AppColors.shimmerHighlight : const Color(0xFFF3F4F6)),
    card: isYuYuYu
        ? YuYuYuAssets.twilightSurface
        : (isDark ? AppColors.darkCard : AppColors.lightCard),
    surface: context.appSurface,
  );
}

class ShimmerMediaGrid extends StatelessWidget {
  final int count;

  const ShimmerMediaGrid({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    final p = _shimmerPalette(context);

    return Shimmer.fromColors(
      baseColor: p.base,
      highlightColor: p.highlight,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.p16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.58,
          crossAxisSpacing: AppSpacing.p12,
          mainAxisSpacing: AppSpacing.p16,
        ),
        itemCount: count,
        itemBuilder: (context, index) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: AppSpacing.borderRadius8,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.p8),
              Container(
                height: 12,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: AppSpacing.borderRadius4,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 10,
                width: 50,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: AppSpacing.borderRadius4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ShimmerHorizontalRow extends StatelessWidget {
  final double height;
  final double itemWidth;
  final int count;

  const ShimmerHorizontalRow({
    super.key,
    this.height = 208,
    this.itemWidth = 144,
    this.count = 4,
  });

  @override
  Widget build(BuildContext context) {
    final p = _shimmerPalette(context);

    return SizedBox(
      height: height,
      child: Shimmer.fromColors(
        baseColor: p.base,
        highlightColor: p.highlight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.p12),
          itemBuilder: (context, index) => SizedBox(
            width: itemWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: AppSpacing.borderRadius8,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.p8),
                Container(
                  height: 12,
                  width: itemWidth * 0.85,
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: AppSpacing.borderRadius4,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 10,
                  width: itemWidth * 0.5,
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: AppSpacing.borderRadius4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 1-column card skeleton used for Activity, Notifications, Follows, and Schedule lists.
class ShimmerListCard extends StatelessWidget {
  final int count;
  final bool showAvatar;
  final double cardHeight;
  final EdgeInsetsGeometry padding;

  const ShimmerListCard({
    super.key,
    this.count = 5,
    this.showAvatar = true,
    this.cardHeight = 96,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.p16,
      vertical: AppSpacing.p12,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final p = _shimmerPalette(context);

    return Shimmer.fromColors(
      baseColor: p.base,
      highlightColor: p.highlight,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return Container(
            height: cardHeight,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.appBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showAvatar) ...[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.card,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 12,
                        width: 140,
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: AppSpacing.borderRadius4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 11,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: AppSpacing.borderRadius4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 10,
                        width: 180,
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: AppSpacing.borderRadius4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
