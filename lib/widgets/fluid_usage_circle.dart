import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';

/// Animated circular draining liquid meter for daily AI usage.
///
/// Renders dual phase-shifted sine waves clipped cleanly inside a circle with
/// smooth animated level transitions and gentle shimmer — built with pure
/// [CustomPainter] + [RepaintBoundary] (zero `BackdropFilter`) so it holds
/// 60 fps on budget Mali-4xx devices.
class FluidUsageCircle extends StatefulWidget {
  const FluidUsageCircle({
    super.key,
    required this.remainingRatio,
    this.size = 92,
    this.label = 'left',
  });

  /// 1.0 = full daily allowance remaining, 0.0 = depleted.
  final double remainingRatio;
  final double size;
  final String label;

  @override
  State<FluidUsageCircle> createState() => _FluidUsageCircleState();
}

class _FluidUsageCircleState extends State<FluidUsageCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  (Color primary, Color secondary, Color ring) _paletteFor(double ratio) {
    if (ratio > 0.55) {
      return (C.blue, C.mint, C.blue);
    }
    if (ratio > 0.25) {
      return (C.sun, const Color(0xFFFF9F43), C.sun);
    }
    return (const Color(0xFFFF4D5A), C.pink, const Color(0xFFFF4D5A));
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.remainingRatio.clamp(0.0, 1.0);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: const Duration(milliseconds: 650),
      curve: C.curve,
      builder: (context, level, _) {
        final (primary, secondary, ring) = _paletteFor(level);
        final pct = (level * 100).round();
        final textColor = level > 0.56
            ? Colors.white
            : (dark ? C.darkFg : C.ink);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) {
                return CustomPaint(
                  painter: _FluidMeterPainter(
                    level: level,
                    phase: reducedMotion ? 0.0 : _wave.value * math.pi * 2,
                    primary: primary,
                    secondary: secondary,
                    ringColor: ring,
                    trackBg: dark
                        ? const Color(0xFF151833)
                        : const Color(0xFFEEF1FA),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$pct%',
                          style: C.h2.copyWith(
                            fontSize: widget.size * 0.23,
                            height: 1.0,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.label,
                          style: C.labelSm.copyWith(
                            fontSize: 10,
                            color: textColor.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _FluidMeterPainter extends CustomPainter {
  const _FluidMeterPainter({
    required this.level,
    required this.phase,
    required this.primary,
    required this.secondary,
    required this.ringColor,
    required this.trackBg,
  });

  final double level;
  final double phase;
  final Color primary;
  final Color secondary;
  final Color ringColor;
  final Color trackBg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) / 2;
    final innerR = outerR - 4.5;

    // 1. Subtle outer progress track ring
    canvas.drawCircle(
      center,
      outerR - 2.0,
      Paint()
        ..color = ringColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Active outer arc showing exact remaining capacity
    if (level > 0.001) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR - 2.0),
        -math.pi / 2,
        math.pi * 2 * level,
        false,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.0,
      );
    }

    // 2. Clipped circular liquid vessel
    final clipPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: innerR));
    canvas.save();
    canvas.clipPath(clipPath);

    // Vessel background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = trackBg,
    );

    if (level > 0.005) {
      final topY = center.dy + innerR - (innerR * 2 * level);
      // Taper wave amplitude smoothly to 0 when nearly empty or 100% full
      final amp = 4.2 * math.sin(level.clamp(0.0, 1.0) * math.pi);

      // Back translucent wave
      final backWave = _buildWavePath(
        size: size,
        baseY: topY + 1.5,
        amplitude: amp * 0.85,
        phaseShift: -phase + 1.4,
        frequency: 1.55,
      );
      canvas.drawPath(
        backWave,
        Paint()..color = secondary.withValues(alpha: 0.55),
      );

      // Front gradient liquid wave
      final frontWave = _buildWavePath(
        size: size,
        baseY: topY,
        amplitude: amp,
        phaseShift: phase,
        frequency: 1.35,
      );
      canvas.drawPath(
        frontWave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              secondary.withValues(alpha: 0.92),
              primary,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: innerR)),
      );
    }

    // Soft glass highlight crescent at top-left
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerR - 3.5),
      -math.pi * 0.85,
      math.pi * 0.35,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.4,
    );

    canvas.restore();
  }

  Path _buildWavePath({
    required Size size,
    required double baseY,
    required double amplitude,
    required double phaseShift,
    required double frequency,
  }) {
    final path = Path()..moveTo(0, size.height);
    const steps = 28;
    for (var i = 0; i <= steps; i++) {
      final x = (i / steps) * size.width;
      final norm = (i / steps) * math.pi * 2 * frequency;
      final y = baseY + math.sin(norm + phaseShift) * amplitude;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(_FluidMeterPainter old) =>
      old.level != level ||
      old.phase != phase ||
      old.primary != primary ||
      old.trackBg != trackBg;
}
