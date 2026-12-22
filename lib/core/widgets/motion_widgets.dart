import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/club_covers.dart';
import '../../models/models.dart';
import '../../services/cover_art_service.dart';
import '../../services/performance_profile.dart';
import '../theme/clubes_theme.dart';

bool _shouldReduceMotion(BuildContext context) {
  if (MediaQuery.disableAnimationsOf(context)) return true;
  try {
    return Provider.of<PerformanceProfile>(context, listen: false).isLowEnd;
  } catch (_) {
    return false;
  }
}

/// Intentional press scale (`0.96` with [C.curve], [C.fast]) + subtle haptic
/// click. Mali-4xx safe — no shader ripples, no backdrop blur.
class TactileTap extends StatefulWidget {
  const TactileTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scaleDown = 0.96,
    this.haptic = true,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scaleDown;
  final bool haptic;
  final bool enabled;

  @override
  State<TactileTap> createState() => _TactileTapState();
}

class _TactileTapState extends State<TactileTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || (widget.onTap == null && widget.onLongPress == null)) {
      return;
    }
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active =
        widget.enabled && (widget.onTap != null || widget.onLongPress != null);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: active ? (_) => _setPressed(true) : null,
      onTapCancel: active ? () => _setPressed(false) : null,
      onTapUp: active ? (_) => _setPressed(false) : null,
      onTap: active && widget.onTap != null
          ? () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      onLongPress: active && widget.onLongPress != null
          ? () {
              _setPressed(false);
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress!();
            }
          : null,
      child: AnimatedScale(
        scale: (_pressed && !reduced) ? widget.scaleDown : 1.0,
        duration: reduced ? Duration.zero : C.fast,
        curve: C.curve,
        child: widget.child,
      ),
    );
  }
}

/// Smooth fade + 14px slide-up entrance animation for cards and list rows.
///
/// Automatically bypasses animation on low-end devices or when the platform
/// requests reduced motion so scrolling stays locked at 60 fps.
class StaggeredReveal extends StatefulWidget {
  const StaggeredReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.delayStep = const Duration(milliseconds: 45),
    this.duration = C.base,
    this.slideOffset = 14.0,
  });

  final Widget child;
  final int index;
  final Duration delayStep;
  final Duration duration;
  final double slideOffset;

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Timer? _delayTimer;
  bool _instant = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null || _instant) return;

    if (_shouldReduceMotion(context)) {
      _instant = true;
      return;
    }

    final ctrl = AnimationController(vsync: this, duration: widget.duration);
    _controller = ctrl;

    final clampedIndex = widget.index.clamp(0, 8);
    final delay = widget.delayStep * clampedIndex;
    if (delay == Duration.zero) {
      ctrl.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (_instant || ctrl == null) return widget.child;

    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, child) {
        final t = C.curve.transform(ctrl.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.slideOffset * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Full-bleed club cover poster that fades smoothly down into the page
/// background via a multi-stop [LinearGradient] scrim.
///
/// Works in both Dark and Light modes with zero [BackdropFilter]:
///  * Top vignette keeps white app-bar action icons WCAG-legible over any art.
///  * Bottom stops melt seamlessly into `Theme.of(context).scaffoldBackgroundColor`
///    so titles and pills placed in [child] remain high-contrast in both themes.
class CoverFadeHero extends StatelessWidget {
  const CoverFadeHero({
    super.key,
    required this.club,
    this.height = 280,
    this.topBar,
    this.child,
    this.backgroundColor,
  });

  final Club club;
  final double height;
  final Widget? topBar;
  final Widget? child;
  final Color? backgroundColor;

  int _decodeWidth(BuildContext context) {
    final logicalWidth = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final target = (logicalWidth * dpr).round().clamp(320, 720);
    try {
      final cap = Provider.of<PerformanceProfile>(context, listen: false)
          .cardDecodeWidth;
      return math.min(target, cap);
    } catch (_) {
      return target;
    }
  }

  Widget _buildPoster(BuildContext context) {
    final decodeW = _decodeWidth(context);
    final asset = ClubCovers.assetFor(club.id);
    if (asset != null) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        cacheWidth: decodeW,
        filterQuality: FilterQuality.low,
        errorBuilder: (_, _, _) =>
            CustomPaint(painter: ProceduralCoverPainter(club: club)),
      );
    }
    final coverUrl = club.cover;
    if (coverUrl != null && coverUrl.startsWith('http')) {
      return Image.network(
        coverUrl,
        fit: BoxFit.cover,
        cacheWidth: decodeW,
        filterQuality: FilterQuality.low,
        errorBuilder: (_, _, _) =>
            CustomPaint(painter: ProceduralCoverPainter(club: club)),
      );
    }
    return CustomPaint(painter: ProceduralCoverPainter(club: club));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = backgroundColor ?? theme.scaffoldBackgroundColor;
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: _buildPoster(context)),
          // Top scrim for legible white back/action buttons over bright art.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.50, 0.80, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: isDark ? 0.52 : 0.44),
                    Colors.black.withValues(alpha: 0.14),
                    bg.withValues(alpha: isDark ? 0.12 : 0.18),
                    bg.withValues(alpha: isDark ? 0.84 : 0.88),
                    bg,
                  ],
                ),
              ),
            ),
          ),
          if (topBar != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(bottom: false, child: topBar!),
            ),
          if (child != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: child!,
            ),
        ],
      ),
    );
  }
}

/// Smooth animated integer ticker for XP counters when points change.
class AnimatedXpCounter extends StatefulWidget {
  const AnimatedXpCounter({
    super.key,
    required this.xp,
    this.suffix = ' XP',
    this.style,
    this.duration = C.slow,
  });

  final int xp;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  @override
  State<AnimatedXpCounter> createState() => _AnimatedXpCounterState();
}

class _AnimatedXpCounterState extends State<AnimatedXpCounter> {
  late int _previousXp = widget.xp;

  @override
  void didUpdateWidget(AnimatedXpCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.xp != widget.xp) {
      _previousXp = oldWidget.xp;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ??
        C.label.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w800,
        );
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text('${widget.xp}${widget.suffix}', style: style);
    }

    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: _previousXp, end: widget.xp),
      duration: widget.duration,
      curve: C.curve,
      builder: (context, value, _) => Text(
        '$value${widget.suffix}',
        style: style,
      ),
    );
  }
}
