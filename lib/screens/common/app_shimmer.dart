import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';

/// Smooth animated shimmer wrapper matching the app's warm cream/peach palette.
class AppShimmer extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const AppShimmer({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = -1.0 + (_controller.value * 3.0);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 1.0, 0),
              end: Alignment(slide + 1.0, 0),
              colors: const [
                Color(0xFFEFE6DC),
                Color(0xFFFAF6F1),
                Color(0xFFEFE6DC),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: const Color(0xFFEFE6DC),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Responsive card-list shimmer for Courses, Classes, Tasks, Community, Certificates, Leaderboard, Webinars.
class ShimmerListSkeleton extends StatelessWidget {
  final int itemCount;
  final bool showHeaderChips;
  final bool showSquareThumb;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ShimmerListSkeleton({
    super.key,
    this.itemCount = 5,
    this.showHeaderChips = false,
    this.showSquareThumb = true,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    final hPad = Responsive.horizontalPadding(context);
    return AppShimmer(
      child: ListView(
        shrinkWrap: shrinkWrap,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        padding: padding ?? EdgeInsets.fromLTRB(hPad, 16, hPad, 110),
        children: [
          if (showHeaderChips) ...[
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => ShimmerBox(
                  width: i == 0 ? 72 : 96,
                  height: 34,
                  borderRadius: 18,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ...List.generate(itemCount, (index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showSquareThumb) ...[
                    const ShimmerBox(width: 74, height: 74, borderRadius: 14),
                    const SizedBox(width: 14),
                  ],
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 90, height: 14, borderRadius: 7),
                        SizedBox(height: 8),
                        ShimmerBox(height: 16, borderRadius: 8),
                        SizedBox(height: 6),
                        ShimmerBox(width: 170, height: 12, borderRadius: 6),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ShimmerBox(height: 10, borderRadius: 5),
                            ),
                            SizedBox(width: 14),
                            ShimmerBox(width: 64, height: 24, borderRadius: 12),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Responsive grid shimmer for Rewards Store and grid-based sections.
class ShimmerGridSkeleton extends StatelessWidget {
  final int itemCount;
  final double childAspectRatio;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ShimmerGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.childAspectRatio = 0.78,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    final hPad = Responsive.horizontalPadding(context);
    final cols = Responsive.gridColumns(context);
    return AppShimmer(
      child: GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: physics ?? const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 110),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: itemCount,
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ShimmerBox(height: double.infinity, borderRadius: 14)),
              SizedBox(height: 10),
              ShimmerBox(height: 14, borderRadius: 7),
              SizedBox(height: 6),
              ShimmerBox(width: 80, height: 12, borderRadius: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// Responsive dashboard shimmer matching hero, stories/stats, routine, and course cards.
class ShimmerDashboardSkeleton extends StatelessWidget {
  const ShimmerDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final hPad = Responsive.horizontalPadding(context);
    return AppShimmer(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 110),
        children: [
          // Top greeting & stats strip
          const Row(
            children: [
              ShimmerBox(width: 48, height: 48, borderRadius: 24),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 140, height: 16, borderRadius: 8),
                    SizedBox(height: 6),
                    ShimmerBox(width: 96, height: 12, borderRadius: 6),
                  ],
                ),
              ),
              ShimmerBox(width: 72, height: 32, borderRadius: 16),
            ],
          ),
          const SizedBox(height: 18),
          // Hero banner
          const ShimmerBox(height: 156, borderRadius: 24),
          const SizedBox(height: 18),
          // Horizontal stories / quick chips
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, __) => const Column(
                children: [
                  ShimmerBox(width: 52, height: 52, borderRadius: 26),
                  SizedBox(height: 6),
                  ShimmerBox(width: 44, height: 10, borderRadius: 5),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          // Section cards
          ...List.generate(3, (_) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  ShimmerBox(width: 72, height: 72, borderRadius: 14),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 84, height: 12, borderRadius: 6),
                        SizedBox(height: 8),
                        ShimmerBox(height: 16, borderRadius: 8),
                        SizedBox(height: 6),
                        ShimmerBox(width: 140, height: 12, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Responsive detail shimmer for Course Detail / Profile screens.
class ShimmerDetailSkeleton extends StatelessWidget {
  const ShimmerDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final hPad = Responsive.horizontalPadding(context);
    return AppShimmer(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 110),
        children: [
          const ShimmerBox(height: 190, borderRadius: 22),
          const SizedBox(height: 18),
          const ShimmerBox(width: 110, height: 18, borderRadius: 9),
          const SizedBox(height: 10),
          const ShimmerBox(height: 22, borderRadius: 10),
          const SizedBox(height: 8),
          const ShimmerBox(height: 14, borderRadius: 7),
          const SizedBox(height: 6),
          const ShimmerBox(width: 220, height: 14, borderRadius: 7),
          const SizedBox(height: 20),
          ...List.generate(4, (_) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  ShimmerBox(width: 38, height: 38, borderRadius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(height: 14, borderRadius: 7),
                        SizedBox(height: 6),
                        ShimmerBox(width: 110, height: 11, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
