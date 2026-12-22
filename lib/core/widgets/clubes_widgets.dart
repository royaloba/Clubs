import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/tone.dart';
import '../../services/performance_profile.dart';
import '../theme/clubes_theme.dart';

/// Deterministic gradient avatar. No network, no asset bundle, works offline
/// and on a low-end phone — it is just two cheap gradients.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    this.size = 40,
    this.seed = 0,
    this.imageUrl,
    this.tone,
    this.badge,
  });

  final String name;
  final double size;
  final int seed;
  final String? imageUrl;
  final Tone? tone;
  final IconData? badge;

  static const _pairs = <List<Color>>[
    [C.blue, Color(0xFF6E6EFF)],
    [C.pink, Color(0xFFFF9CC3)],
    [C.sun, Color(0xFFFFE07A)],
    [C.mint, Color(0xFF9BEFD2)],
    [Color(0xFF7A5CFF), Color(0xFFB39BFF)],
    [Color(0xFF00A3A3), Color(0xFF5FDDB0)],
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  int _decodeWidth(BuildContext context) {
    final fallback = (size * 2).round().clamp(48, 192);
    try {
      return Provider.of<PerformanceProfile>(context, listen: false)
          .avatarDecodeWidth;
    } catch (_) {
      // Safe fallback when PerformanceProfile is absent (e.g. isolated widget tests).
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = imageUrl;
    final decodeW = _decodeWidth(context);
    final circle = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: img != null && img.isNotEmpty
            ? Image.network(
                img,
                width: size,
                height: size,
                fit: BoxFit.cover,
                // Decode at the display cap from PerformanceProfile so a
                // 2000px mentor photo never blows RAM on a 4 GB Redmi 13C.
                cacheWidth: decodeW,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => _fallback(),
                gaplessPlayback: true,
              )
            : _fallback(),
      ),
    );
    if (badge == null) return circle;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Container(
              padding: EdgeInsets.all(size * 0.06),
              decoration: BoxDecoration(color: tone?.base ?? C.blue, shape: BoxShape.circle),
              child: Icon(badge, size: size * 0.26, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fallback() {
    final pair = _pairs[seed.abs() % _pairs.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: C.label.copyWith(
          color: pair.first.computeLuminance() > 0.5 ? C.ink : Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// The landing page's asymmetric "leaf" card.
class LeafCard extends StatelessWidget {
  const LeafCard({
    super.key,
    required this.child,
    this.tone = Tone.plain,
    this.radius = C.rLg,
    this.soft = 3,
    this.padding = const EdgeInsets.all(C.s16),
    this.onTap,
    this.border,
    this.elevated = false,
  });

  final Widget child;
  final Tone tone;
  final double radius;
  final int soft;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final BoxBorder? border;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final bg = tone.isPlain
        ? (dark ? C.darkCard : scheme.surface)
        : (dark ? tone.softDark : tone.soft);
    final resolvedBorder = border ??
        Border.all(
          color: tone.isPlain
              ? (dark ? C.darkLine : C.line)
              : tone.base.withValues(alpha: dark ? 0.24 : 0.18),
          width: 1,
        );
    final shadows = (!dark && (elevated || tone.isPlain))
        ? const [
            BoxShadow(
              color: Color(0x0A12132A),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ]
        : null;
    final content = Padding(padding: padding, child: child);
    final cardRadius = C.leaf(radius, soft: soft);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: cardRadius,
        border: resolvedBorder,
        boxShadow: shadows,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: cardRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(
                onTap: onTap,
                splashColor: tone.base.withValues(alpha: 0.12),
                highlightColor: tone.base.withValues(alpha: 0.05),
                child: content,
              ),
      ),
    );
  }
}

/// Small rounded pill used for tags, levels and statuses.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.text,
    this.tone,
    this.icon,
    this.filled = true,
    this.dense = false,
  });

  final String text;
  final Tone? tone;
  final IconData? icon;
  final bool filled;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = tone ?? Tone.plain;
    final bg = filled
        ? (dark ? t.softDark : t.soft)
        : Theme.of(context).colorScheme.surface;
    final fg = filled
        ? (t.isPlain
            ? (dark ? C.darkFg : C.ink)
            : (dark ? Colors.white : t.onSoft))
        : (dark ? C.darkFg : C.ink);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: filled
            ? null
            : Border.all(
                color: dark ? C.darkLineStrong : C.lineStrong,
                width: 1.2,
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: (dense ? C.labelSm : C.label).copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The five learning-mode chips used in a club.
class ModeChip extends StatelessWidget {
  const ModeChip({
    super.key,
    required this.mode,
    this.selected = false,
    this.onTap,
    this.showBlurb = false,
  });

  final Mode mode;
  final bool selected;
  final VoidCallback? onTap;
  final bool showBlurb;

  @override
  Widget build(BuildContext context) {
    final tone = mode.tone;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected
        ? tone.base
        : (dark ? tone.softDark : tone.soft);
    final fg = selected
        ? (tone == Tone.sun ? C.ink : Colors.white)
        : (dark ? Colors.white : tone.onSoft);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(mode.icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                mode.label,
                style: C.label.copyWith(color: fg, fontWeight: FontWeight.w700),
              ),
              if (showBlurb) ...[
                const SizedBox(width: 6),
                Text(
                  mode.blurb,
                  style: C.labelSm.copyWith(
                    color: fg.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A progress bar that fills with an animation when the value changes.
class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
    this.animate = true,
  });

  final double value;
  final Color? color;
  final double height;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).brightness == Brightness.dark
                    ? C.darkTrack
                    : const Color(0xFFD8D9EC),
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: animate ? 0 : value, end: value.clamp(0.0, 1.0)),
              duration: animate ? C.slow : Duration.zero,
              curve: C.curve,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v,
                child: ColoredBox(color: c),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section header with an optional action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(C.s16, C.s24, C.s16, C.s12),
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: C.h2.copyWith(color: scheme.onSurface)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: C.bodySm.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Shimmering placeholder used while content loads.
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(
              dark ? C.darkChip : const Color(0xFFE6E7F3),
              dark ? C.darkChipActive : const Color(0xFFF3F4FB),
              t,
            ),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// A skeleton card shaped like a club card.
class ClubCardSkeleton extends StatelessWidget {
  const ClubCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    return LeafCard(
      padding: const EdgeInsets.all(C.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Row(
            children: [
              Skeleton(width: 34, height: 34, radius: 999),
              SizedBox(width: 10),
              Expanded(child: Skeleton(height: 12)),
            ],
          ),
          SizedBox(height: 14),
          Skeleton(height: 18),
          SizedBox(height: 8),
          Skeleton(height: 12, width: 180),
          SizedBox(height: 16),
          Skeleton(height: 6),
        ],
      ),
    );
  }
}

/// Empty-state block with an illustration circle, a title and a body.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.tone = Tone.blue,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(C.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: dark ? tone.softDark : tone.soft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: tone.base),
            ),
            const SizedBox(height: C.s16),
            Text(
              title,
              style: C.h3.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: C.s6),
            Text(
              body,
              style: C.bodySm.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: C.s20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Small stat tile used on the Profile and Logbook screens.
/// Three small dots that breathe. This is the app's "working" state: it
/// shows real animation instead of a spinner, and it costs three tiny
/// containers rather than an indeterminate progress indicator on a
/// Mali-4xx GPU.
class PulsingDots extends StatefulWidget {
  const PulsingDots({
    super.key,
    this.color,
    this.size = 5,
    this.count = 3,
  });

  final Color? color;
  final double size;
  final int count;

  @override
  State<PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<PulsingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = widget.color ?? Theme.of(context).colorScheme.onSurface;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.count, (i) {
            final phase = (_controller.value + i * 0.18) % 1;
            final lift = 1 - (phase * 2 - 1).abs();
            return Padding(
              padding: EdgeInsets.only(right: i == widget.count - 1 ? 0 : 4),
              child: Transform.translate(
                offset: Offset(0, -2.5 * lift),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: dotColor.withValues(alpha: 0.45 + 0.55 * lift),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.tone = Tone.blue,
    this.icon,
    this.onTap,
    this.hint,
  });

  final String value;
  final String label;
  final Tone tone;
  final IconData? icon;

  /// Makes the badge a real control. Profile uses this to open an itemized
  /// bottom sheet instead of showing a dead number.
  final VoidCallback? onTap;

  /// Optional one-word affordance shown as a tooltip.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = (!dark && tone == Tone.sun)
        ? const Color(0xFF7A5900)
        : (dark && tone == Tone.blue ? const Color(0xFFA0A0FF) : tone.base);

    return LeafCard(
      tone: tone,
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(height: C.s8),
          ],
          Text(
            value,
            style: C.h1(26).copyWith(color: scheme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: C.labelSm.copyWith(color: scheme.onSurfaceVariant),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (onTap != null) ...[
            const SizedBox(height: C.s4),
            Icon(
              Icons.chevron_right_rounded,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );
  }
}

/// Confetti-free celebration banner used when a milestone is mastered.
class CelebrateBanner extends StatelessWidget {
  const CelebrateBanner({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.emoji_events_rounded,
  });

  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LeafCard(
      tone: Tone.sun,
      radius: C.rMd,
      soft: 2,
      padding: const EdgeInsets.all(C.s14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: C.sun,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: C.ink),
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: C.h3.copyWith(fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: C.bodySm.copyWith(
                    color: dark ? Colors.white70 : C.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A tiny sparkline used on the logbook to show a week's activity.
class SparkBars extends StatelessWidget {
  const SparkBars({super.key, required this.values, this.color});
  final List<double> values;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final maxV = values.fold<double>(0, (m, v) => v > m ? v : m);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: values.map((v) {
        final h = maxV <= 0 ? 4.0 : math.max(4.0, 28 * (v / maxV));
        return Container(
          width: 6,
          height: h,
          decoration: BoxDecoration(
            color: v <= 0 ? c.withValues(alpha: 0.18) : c,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }).toList(),
    );
  }
}
