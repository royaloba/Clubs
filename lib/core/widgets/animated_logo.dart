import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/clubes_theme.dart';

/// The real Clubs mark, drawn as vectors.
///
/// This is the favicon on https://clubswaitlist.netlify.app — three
/// overlapping circles (blue #3B3BF5, pink #FF6FA5, sun #FFCF33) in a 38x30
/// viewBox. Keeping it as a CustomPainter means it is crisp at 16 dp in the
/// nav bar and at 220 dp on the launch screen, and it costs nothing on a
/// low-end phone.
class ClubesMarkPainter extends CustomPainter {
  const ClubesMarkPainter({
    this.progress = 1,
    this.glow = 0,
    this.multiply = false,
  });

  /// 0..1 reveal. Circles arrive staggered from slightly different offsets.
  final double progress;
  final double glow;
  final bool multiply;

  @override
  void paint(Canvas canvas, Size size) {
    const viewW = 38.0;
    const viewH = 30.0;
    final scale = math.min(size.width / viewW, size.height / viewH);
    final usedW = viewW * scale;
    final usedH = viewH * scale;
    final ox = (size.width - usedW) / 2;
    final oy = (size.height - usedH) / 2;
    final cy = oy + usedH / 2;

    const r = 11.0;
    final radius = r * scale;
    final centers = <Offset>[
      Offset(ox + 11 * scale, cy),
      Offset(ox + 19 * scale, cy),
      Offset(ox + 27 * scale, cy),
    ];
    const colors = <Color>[C.blue, C.pink, C.sun];

    for (var i = 0; i < 3; i++) {
      // Staggered entrance: each circle starts 0.18 later than the previous.
      final t = ((progress - i * 0.18) / 0.46).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final eased = Curves.easeOutBack.transform(t);
      final from = i == 0 ? -18.0 : (i == 1 ? 20.0 : -14.0);
      final dx = from * (1 - eased) * scale;
      final dy = (i == 1 ? -14.0 : 12.0) * (1 - eased) * scale;
      final center = centers[i].translate(dx, dy);
      final rr = radius * (0.55 + 0.45 * eased);

      if (glow > 0) {
        canvas.drawCircle(
          center,
          rr * (1.18 + 0.1 * glow),
          Paint()
            ..color = colors[i].withValues(alpha: 0.16 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }

      final paint = Paint()
        ..color = colors[i].withValues(alpha: eased.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      if (multiply && i > 0) paint.blendMode = BlendMode.multiply;
      canvas.drawCircle(center, rr, paint);
    }
  }

  @override
  bool shouldRepaint(ClubesMarkPainter old) =>
      old.progress != progress || old.glow != glow || old.multiply != multiply;
}

/// A static, tiny mark for nav bars and list rows.
class ClubesMark extends StatelessWidget {
  const ClubesMark({super.key, this.size = 26, this.multiply = false});

  final double size;
  final bool multiply;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 30 / 38,
      child: CustomPaint(
        painter: ClubesMarkPainter(multiply: multiply),
      ),
    );
  }
}

/// Launch-screen logo: the three circles fly in, settle, pulse once, and
/// then [onFinished] fires. Nothing else is on the screen — no spinner, no
/// onboarding copy, no loading bar.
class AnimatedClubesLogo extends StatefulWidget {
  const AnimatedClubesLogo({
    super.key,
    this.size = 132,
    this.duration = const Duration(milliseconds: 1500),
    this.loop = false,
    this.showWordmark = false,
    this.onFinished,
  });

  final double size;
  final Duration duration;
  final bool loop;
  final bool showWordmark;
  final VoidCallback? onFinished;

  @override
  State<AnimatedClubesLogo> createState() => _AnimatedClubesLogoState();
}

class _AnimatedClubesLogoState extends State<AnimatedClubesLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        if (widget.loop) {
          _c.reverse();
        } else {
          widget.onFinished?.call();
        }
      } else if (s == AnimationStatus.dismissed && widget.loop) {
        _c.forward();
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        // Reveal is the first 78% of the timeline, then a gentle breath.
        final reveal = Curves.easeOutCubic.transform((t / 0.78).clamp(0.0, 1.0));
        final pulse = (math.sin(t * math.pi * 2) * 0.5 + 0.5) * 0.55;
        final scale = 0.94 + 0.06 * Curves.easeOut.transform(t);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.scale(
              scale: scale,
              child: SizedBox(
                width: widget.size,
                height: widget.size * 30 / 38,
                child: CustomPaint(
                  painter: ClubesMarkPainter(
                    progress: reveal,
                    glow: reveal >= 1 ? pulse : 0,
                  ),
                ),
              ),
            ),
            if (widget.showWordmark) ...[
              const SizedBox(height: 18),
              Opacity(
                opacity: Curves.easeIn.transform(
                    ((t - 0.55) / 0.45).clamp(0.0, 1.0)),
                child: Text(
                  'Clubs',
                  style: C.h1(30).copyWith(color: Colors.white),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The default for any empty image slot.
///
/// Per the brief: while a cover is being generated — or when the generator
/// is unavailable — an empty space shows the animated app logo on a skeleton
/// surface, never a grey box and never a spinner.
class LogoPlaceholder extends StatefulWidget {
  const LogoPlaceholder({
    super.key,
    this.width,
    this.height,
    this.radius = 14,
    this.label,
    this.compact = false,
  });

  final double? width;
  final double? height;
  final double radius;
  final String? label;
  final bool compact;

  @override
  State<LogoPlaceholder> createState() => _LogoPlaceholderState();
}

class _LogoPlaceholderState extends State<LogoPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        // A single light sweep across the surface, plus a slow logo breath.
        final sweep = Alignment(-1.4 + 2.8 * t, -0.3);
        final breath = 0.9 + 0.1 * math.sin(t * math.pi * 2);
        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: sweep,
                end: Alignment(1.2 - 2.0 * t, 0.4),
                colors: const [
                  Color(0xFF151632),
                  Color(0xFF22244B),
                  Color(0xFF151632),
                ],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, 0.1),
                        radius: 0.95,
                        colors: [
                          C.blue.withValues(alpha: 0.13),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Transform.scale(
                  scale: breath,
                  child: SizedBox(
                    width: widget.compact ? 34 : 58,
                    height: (widget.compact ? 34 : 58) * 30 / 38,
                    child: CustomPaint(
                      painter: ClubesMarkPainter(
                        progress: 0.72 +
                            0.28 * (0.5 + 0.5 * math.sin(t * math.pi * 2)),
                        glow: 0.4 + 0.4 * t,
                      ),
                    ),
                  ),
                ),
                if (widget.label != null && !widget.compact)
                  Positioned(
                    bottom: 12,
                    left: 8,
                    right: 8,
                    child: Text(
                      widget.label!,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: C.labelSm.copyWith(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
