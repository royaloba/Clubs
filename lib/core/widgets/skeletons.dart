import 'package:flutter/material.dart';

import '../theme/clubes_theme.dart';
import 'animated_logo.dart';

/// Skeleton loading primitives.
///
/// The brief is explicit: no spinners anywhere. Every async surface shows a
/// shimmer skeleton, and every image slot shows the animated logo while the
/// cover is being generated (or when generation is unavailable).
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.radius = 12,
    this.color,
  });

  final double? width;
  final double? height;
  final double radius;
  final Color? color;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = widget.color ??
        (dark ? const Color(0xFF1C1E38) : const Color(0xFFE4E5F3));
    final hi = dark ? const Color(0xFF2B2E52) : const Color(0xFFF4F5FF);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + 3 * _c.value, 0),
              end: Alignment(0.5 + 3 * _c.value, 0),
              colors: [base, hi, base],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}

/// A 2:3 club poster placeholder with the animated logo in the middle.
class PosterSkeleton extends StatelessWidget {
  const PosterSkeleton({super.key, this.width = 132, this.rank});

  final double width;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              LogoPlaceholder(
                width: width,
                height: width * 1.42,
                label: 'Crafting cover',
              ),
              if (rank != null)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: C.blue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '#$rank',
                      style: C.labelSm.copyWith(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ShimmerBox(width: width * 0.72, height: 9, radius: 5),
          const SizedBox(height: 5),
          ShimmerBox(width: width * 0.45, height: 7, radius: 4),
        ],
      ),
    );
  }
}

/// Horizontal poster rail skeleton.
class PosterRowSkeleton extends StatelessWidget {
  const PosterRowSkeleton({super.key, this.count = 4, this.width = 132});

  final int count;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: C.s16),
          child: ShimmerBox(width: 150, height: 14, radius: 7),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: width * 1.42 + 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: C.s16),
            itemCount: count,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => PosterSkeleton(width: width, rank: i + 1),
          ),
        ),
      ],
    );
  }
}

/// The large billboard placeholder at the top of the home screen.
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({super.key, this.height = 420});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: C.s16),
      child: Column(
        children: [
          LogoPlaceholder(
            width: double.infinity,
            height: height * 0.72,
            radius: 18,
            label: 'Finding your next club',
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ShimmerBox(width: 108, height: 38, radius: 8),
              const SizedBox(width: 10),
              ShimmerBox(width: 96, height: 38, radius: 8),
            ],
          ),
        ],
      ),
    );
  }
}

/// Colourful category tile skeleton.
class TileSkeleton extends StatelessWidget {
  const TileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.55,
      child: ShimmerBox(),
    );
  }
}
