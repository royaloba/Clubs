import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/performance_profile.dart';
import '../theme/clubes_theme.dart';

/// Expressive instructional poses for Lucy, the Clubes AI tutor companion.
enum LucyMood { wave, cheer, think, hint, celebrate, sleep }

/// Warm, geometric vector mascot drawn purely with [CustomPainter] using
/// Clubes' 4 brand tones (`blue`, `mint`, `sun`, `pink`).
///
/// Costs 0 KB of image assets, renders crisply at any DPI, and automatically
/// disables its gentle breathing/orbit animation on low-end devices or when
/// reduced motion is enabled.
class LucyMascot extends StatefulWidget {
  const LucyMascot({
    super.key,
    this.mood = LucyMood.wave,
    this.size = 72,
    this.animate = true,
    this.semanticLabel,
  });

  final LucyMood mood;
  final double size;
  final bool animate;
  final String? semanticLabel;

  @override
  State<LucyMascot> createState() => _LucyMascotState();
}

class _LucyMascotState extends State<LucyMascot>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  bool _shouldAnimate(BuildContext context) {
    if (!widget.animate) return false;
    if (MediaQuery.disableAnimationsOf(context)) return false;
    try {
      if (Provider.of<PerformanceProfile>(context, listen: false).isLowEnd) {
        return false;
      }
    } catch (_) {
      // Safe fallback in isolated widget tests without Provider.
    }
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(LucyMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate || oldWidget.mood != widget.mood) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final active = _shouldAnimate(context);
    if (active) {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2800),
      );
      if (!_controller!.isAnimating) {
        _controller!.repeat();
      }
    } else {
      _controller?.stop();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = widget.semanticLabel ?? 'Lucy, your AI tutor';
    final ctrl = _controller;

    Widget painted(double phase) => RepaintBoundary(
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _LucyPainter(
                mood: widget.mood,
                phase: phase,
                isDark: isDark,
              ),
            ),
          ),
        );

    return Semantics(
      label: label,
      image: true,
      child: ctrl == null
          ? painted(0.0)
          : AnimatedBuilder(
              animation: ctrl,
              builder: (context, _) => painted(ctrl.value),
            ),
    );
  }
}

class _LucyPainter extends CustomPainter {
  const _LucyPainter({
    required this.mood,
    required this.phase,
    required this.isDark,
  });

  final LucyMood mood;
  final double phase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final breathe = math.sin(phase * math.pi * 2) * (s * 0.025);
    final cx = size.width / 2;
    final cy = size.height * 0.54 + breathe;

    // 1. Subtle ambient halo behind Lucy (solid translucent fill, zero blur).
    final haloColor = switch (mood) {
      LucyMood.celebrate || LucyMood.hint => C.sun,
      LucyMood.cheer => C.mint,
      LucyMood.sleep => C.blue,
      _ => C.blue,
    };
    canvas.drawCircle(
      Offset(cx, cy),
      s * 0.43,
      Paint()..color = haloColor.withValues(alpha: isDark ? 0.18 : 0.14),
    );

    // 2. Signature Clubes leaf-ear crest on top-left & tiny antenna spark.
    final crestPaint = Paint()..color = C.pink;
    canvas.save();
    canvas.translate(cx - s * 0.22, cy - s * 0.26);
    canvas.rotate(-0.42 + math.sin(phase * math.pi * 2) * 0.06);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(center: Offset.zero, width: s * 0.22, height: s * 0.16),
        topLeft: Radius.circular(s * 0.03),
        topRight: Radius.circular(s * 0.10),
        bottomLeft: Radius.circular(s * 0.10),
        bottomRight: Radius.circular(s * 0.10),
      ),
      crestPaint,
    );
    canvas.restore();

    // 3. Asymmetric squircle body (Clubes leaf geometry).
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: s * 0.64,
      height: s * 0.58,
    );
    final bodyRRect = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: Radius.circular(s * 0.08),
      topRight: Radius.circular(s * 0.24),
      bottomLeft: Radius.circular(s * 0.24),
      bottomRight: Radius.circular(s * 0.24),
    );

    // Solid bottom depth lip (tactile vector feel, no drop-shadow shader).
    canvas.drawRRect(
      bodyRRect.shift(Offset(0, s * 0.035)),
      Paint()..color = C.blueDeep,
    );
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5252FF), C.blue],
        ).createShader(bodyRect),
    );

    // 4. Inner soft face visor (crisp contrast for expressive eyes).
    final visorRect = Rect.fromCenter(
      center: Offset(cx, cy + s * 0.015),
      width: s * 0.48,
      height: s * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(visorRect, Radius.circular(s * 0.14)),
      Paint()..color = const Color(0xFF12132A),
    );

    // Rosy mint/pink cheeks inside visor.
    final cheekColor = (mood == LucyMood.cheer || mood == LucyMood.celebrate)
        ? C.pink.withValues(alpha: 0.45)
        : C.mint.withValues(alpha: 0.28);
    canvas.drawCircle(
      Offset(cx - s * 0.15, cy + s * 0.075),
      s * 0.036,
      Paint()..color = cheekColor,
    );
    canvas.drawCircle(
      Offset(cx + s * 0.15, cy + s * 0.075),
      s * 0.036,
      Paint()..color = cheekColor,
    );

    // 5. Mood-driven eyes & mouth.
    _drawFace(canvas, Offset(cx, cy), s);

    // 6. Mood-specific companion accent (wave hand, hint bulb, celebrate stars,
    //    think dots, sleep Zzz, or orbiting learning spark).
    _drawMoodAccents(canvas, Offset(cx, cy), s);
  }

  void _drawFace(Canvas canvas, Offset center, double s) {
    final eyeY = center.dy - s * 0.01;
    final leftX = center.dx - s * 0.095;
    final rightX = center.dx + s * 0.095;

    final eyeStroke = Paint()
      ..color = C.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, s * 0.036)
      ..strokeCap = StrokeCap.round;

    final eyeFill = Paint()..color = Colors.white;
    final pupilFill = Paint()..color = C.mint;

    switch (mood) {
      case LucyMood.wave:
        // Friendly glowing rounded eyes + warm smile.
        canvas.drawCircle(Offset(leftX, eyeY), s * 0.045, eyeFill);
        canvas.drawCircle(Offset(rightX, eyeY), s * 0.045, eyeFill);
        canvas.drawCircle(
            Offset(leftX + s * 0.01, eyeY - s * 0.008), s * 0.018, pupilFill);
        canvas.drawCircle(
            Offset(rightX + s * 0.01, eyeY - s * 0.008), s * 0.018, pupilFill);
        _drawSmile(canvas, Offset(center.dx, center.dy + s * 0.075), s * 0.09,
            eyeStroke..color = C.mint);

      case LucyMood.cheer:
        // Joyful crescent happy eyes (^ ^) + big grin.
        _drawArcEye(canvas, Offset(leftX, eyeY + s * 0.01), s * 0.045, true,
            eyeStroke..color = C.mint);
        _drawArcEye(canvas, Offset(rightX, eyeY + s * 0.01), s * 0.045, true,
            eyeStroke..color = C.mint);
        final mouthPath = Path()
          ..moveTo(center.dx - s * 0.07, center.dy + s * 0.055)
          ..quadraticBezierTo(center.dx, center.dy + s * 0.145,
              center.dx + s * 0.07, center.dy + s * 0.055)
          ..close();
        canvas.drawPath(mouthPath, Paint()..color = C.sun);

      case LucyMood.think:
        // Curious eyes looking upward-right + tiny thoughtful mouth.
        canvas.drawCircle(Offset(leftX, eyeY), s * 0.044, eyeFill);
        canvas.drawCircle(Offset(rightX, eyeY - s * 0.006), s * 0.050, eyeFill);
        canvas.drawCircle(
            Offset(leftX + s * 0.015, eyeY - s * 0.014), s * 0.018, pupilFill);
        canvas.drawCircle(Offset(rightX + s * 0.015, eyeY - s * 0.018),
            s * 0.020, pupilFill);
        canvas.drawLine(
          Offset(center.dx - s * 0.04, center.dy + s * 0.085),
          Offset(center.dx + s * 0.035, center.dy + s * 0.075),
          eyeStroke..color = C.sun,
        );

      case LucyMood.hint:
        // Left bright eye + right cheeky wink + bright smile.
        canvas.drawCircle(Offset(leftX, eyeY), s * 0.048, eyeFill);
        canvas.drawCircle(
            Offset(leftX, eyeY - s * 0.006), s * 0.02, Paint()..color = C.sun);
        _drawArcEye(canvas, Offset(rightX, eyeY + s * 0.01), s * 0.045, true,
            eyeStroke..color = C.sun);
        _drawSmile(canvas, Offset(center.dx, center.dy + s * 0.075), s * 0.09,
            eyeStroke..color = C.sun);

      case LucyMood.celebrate:
        // Sparkling sun stars for eyes + big celebratory smile.
        _drawStar(canvas, Offset(leftX, eyeY), s * 0.055, C.sun);
        _drawStar(canvas, Offset(rightX, eyeY), s * 0.055, C.sun);
        final mouthPath = Path()
          ..moveTo(center.dx - s * 0.075, center.dy + s * 0.055)
          ..quadraticBezierTo(center.dx, center.dy + s * 0.15,
              center.dx + s * 0.075, center.dy + s * 0.055)
          ..close();
        canvas.drawPath(mouthPath, Paint()..color = C.pink);

      case LucyMood.sleep:
        // Calm closed downward eyelids + peaceful tiny dot mouth.
        _drawArcEye(canvas, Offset(leftX, eyeY - s * 0.005), s * 0.042, false,
            eyeStroke..color = C.mint.withValues(alpha: 0.75));
        _drawArcEye(canvas, Offset(rightX, eyeY - s * 0.005), s * 0.042, false,
            eyeStroke..color = C.mint.withValues(alpha: 0.75));
        canvas.drawCircle(
          Offset(center.dx, center.dy + s * 0.08),
          s * 0.018,
          Paint()..color = C.mint.withValues(alpha: 0.65),
        );
    }
  }

  void _drawMoodAccents(Canvas canvas, Offset center, double s) {
    // Orbiting learning spark (always gives Lucy a subtle STEM/discovery cue).
    final orbitAngle = phase * math.pi * 2;
    final sparkPos = Offset(
      center.dx + math.cos(orbitAngle) * s * 0.39,
      center.dy - s * 0.25 + math.sin(orbitAngle) * s * 0.07,
    );

    switch (mood) {
      case LucyMood.wave:
        // Friendly mint waving hand pill on right side.
        final waveRot = -0.35 + math.sin(phase * math.pi * 4) * 0.22;
        canvas.save();
        canvas.translate(center.dx + s * 0.36, center.dy + s * 0.05);
        canvas.rotate(waveRot);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: s * 0.13, height: s * 0.09),
            Radius.circular(s * 0.05),
          ),
          Paint()..color = C.mint,
        );
        canvas.restore();
        _drawStar(canvas, sparkPos, s * 0.055, C.sun);

      case LucyMood.cheer:
        _drawStar(
            canvas, Offset(center.dx - s * 0.35, center.dy - s * 0.28), s * 0.06, C.sun);
        _drawStar(
            canvas, Offset(center.dx + s * 0.36, center.dy - s * 0.24), s * 0.055, C.pink);
        canvas.drawCircle(sparkPos, s * 0.032, Paint()..color = C.mint);

      case LucyMood.think:
        // Three rising thought dots on top-right.
        final pulse = 0.75 + 0.25 * math.sin(phase * math.pi * 2);
        canvas.drawCircle(Offset(center.dx + s * 0.26, center.dy - s * 0.28),
            s * 0.025, Paint()..color = C.mint.withValues(alpha: 0.85));
        canvas.drawCircle(Offset(center.dx + s * 0.33, center.dy - s * 0.34),
            s * 0.034 * pulse, Paint()..color = C.sun);
        canvas.drawCircle(Offset(center.dx + s * 0.40, center.dy - s * 0.40),
            s * 0.042, Paint()..color = C.pink);

      case LucyMood.hint:
        // Glowing sun lightbulb spark directly above Lucy.
        final bulbCenter = Offset(center.dx + s * 0.16, center.dy - s * 0.37);
        canvas.drawCircle(
          bulbCenter,
          s * 0.095,
          Paint()..color = C.sun.withValues(alpha: 0.28),
        );
        canvas.drawCircle(bulbCenter, s * 0.062, Paint()..color = C.sun);
        final rayPaint = Paint()
          ..color = C.sun
          ..strokeWidth = math.max(1.4, s * 0.024)
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final a = -math.pi * 0.8 + i * (math.pi * 0.53);
          canvas.drawLine(
            bulbCenter + Offset(math.cos(a) * s * 0.085, math.sin(a) * s * 0.085),
            bulbCenter + Offset(math.cos(a) * s * 0.125, math.sin(a) * s * 0.125),
            rayPaint,
          );
        }

      case LucyMood.celebrate:
        // Sun crown / celebration burst around Lucy.
        _drawStar(
            canvas, Offset(center.dx, center.dy - s * 0.39), s * 0.075, C.sun);
        _drawStar(canvas, Offset(center.dx - s * 0.35, center.dy - s * 0.24),
            s * 0.055, C.mint);
        _drawStar(canvas, Offset(center.dx + s * 0.35, center.dy - s * 0.24),
            s * 0.055, C.pink);

      case LucyMood.sleep:
        // Soft floating sleep arcs top-right.
        final zPaint = Paint()
          ..color = C.mint.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, s * 0.024)
          ..strokeCap = StrokeCap.round;
        final drift = math.sin(phase * math.pi * 2) * s * 0.02;
        canvas.drawCircle(
          Offset(center.dx + s * 0.28, center.dy - s * 0.30 + drift),
          s * 0.025,
          zPaint,
        );
        canvas.drawCircle(
          Offset(center.dx + s * 0.37, center.dy - s * 0.38 - drift),
          s * 0.036,
          zPaint,
        );
    }
  }

  void _drawArcEye(
    Canvas canvas,
    Offset center,
    double radius,
    bool smileUp,
    Paint paint,
  ) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      smileUp ? math.pi * 1.15 : math.pi * 0.15,
      math.pi * 0.7,
      false,
      paint,
    );
  }

  void _drawSmile(Canvas canvas, Offset center, double width, Paint paint) {
    final path = Path()
      ..moveTo(center.dx - width / 2, center.dy)
      ..quadraticBezierTo(center.dx, center.dy + width * 0.55,
          center.dx + width / 2, center.dy);
    canvas.drawPath(path, paint);
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final rad = i.isEven ? r : r * 0.42;
      final p = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LucyPainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.phase != phase ||
      oldDelegate.isDark != isDark;
}
