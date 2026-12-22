import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';

/// Text-free launch splash animation.
///
/// Choreographs the three Clubes circles (blue, pink, sun) converging from
/// orbital arcs into the iconic overlapping mark with subtle radial glow,
/// elastic lock-in, intersection pulse, and harmonic zoom-reveal into the
/// mounted app underneath.
///
/// Built purely with [CustomPainter] + [RepaintBoundary] (zero `BackdropFilter`,
/// zero blur shaders) so it holds 60 fps even on a Redmi 13C / Mali-4xx GPU.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.child});

  /// The real app, mounted underneath the splash overlay.
  final Widget child;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  /// Matches the Android launch background so engine frame -> splash -> app
  /// is one seamless dark canvas.
  static const _night = Color(0xFF08080E);

  static const _entrance = Duration(milliseconds: 1450);
  static const _hold = Duration(milliseconds: 140);
  static const _reveal = Duration(milliseconds: 420);

  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: _entrance,
  );
  late final AnimationController _out = AnimationController(
    vsync: this,
    duration: _reveal,
  );

  Timer? _holdTimer;
  bool _revealing = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _in.addStatusListener(_onEntranceDone);
    _in.forward();
  }

  void _onEntranceDone(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _holdTimer = Timer(_hold, _beginReveal);
  }

  void _beginReveal() {
    if (!mounted || _revealing) return;
    _revealing = true;
    _out.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _in.removeStatusListener(_onEntranceDone);
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion && !_revealing && !_done) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _beginReveal());
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: !_done, child: widget.child),
        if (!_done)
          AnimatedBuilder(
            animation: Listenable.merge([_in, _out]),
            builder: (context, _) {
              final outT = C.curve.transform(_out.value);
              final opacity = (1.0 - outT).clamp(0.0, 1.0);
              final revealScale = 1.0 + 0.10 * outT;

              return IgnorePointer(
                ignoring: _revealing,
                child: Opacity(
                  opacity: opacity,
                  child: ColoredBox(
                    color: _night,
                    child: Center(
                      child: Transform.scale(
                        scale: revealScale,
                        child: RepaintBoundary(
                          child: SizedBox(
                            width: 240,
                            height: 240,
                            child: CustomPaint(
                              painter: _ClubesSplashPainter(
                                progress: reducedMotion ? 1.0 : _in.value,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ClubesSplashPainter extends CustomPainter {
  const _ClubesSplashPainter({required this.progress});

  final double progress;

  double _window(double start, double end, [Curve curve = Curves.easeOutCubic]) {
    final raw = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);

    // Classic Clubes 38x30 mark geometry scaled cleanly inside the 240x240 stage.
    const markWidth = 152.0;
    final scale = markWidth / 38.0;
    final baseRadius = 11.0 * scale;

    // 1. Subtle radial ambient glow behind the mark (fast radial shader, no blur).
    final glowT = _window(0.08, 0.72, Curves.easeOut);
    final breathe = _window(0.72, 1.0, Curves.easeInOutSine);
    final breathePulse = math.sin(breathe * math.pi);
    if (glowT > 0) {
      final glowRadius = (96.0 + 14.0 * breathePulse) * glowT;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            C.blue.withValues(alpha: 0.22 * glowT),
            C.pink.withValues(alpha: 0.12 * glowT),
            C.sun.withValues(alpha: 0.04 * glowT),
            Colors.transparent,
          ],
          stops: const [0.0, 0.42, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
      canvas.drawCircle(center, glowRadius, glowPaint);
    }

    // 2. Expanding precision ring wave as the three circles lock into place.
    final ringT = _window(0.42, 0.92, Curves.easeOutQuart);
    if (ringT > 0 && ringT < 1) {
      final ringRadius = baseRadius * (1.2 + 1.95 * ringT);
      final ringOpacity = (1.0 - ringT) * 0.34;
      final ringPaint = Paint()
        ..color = const Color(0xFFEEF0FF).withValues(alpha: ringOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - ringT * 0.5);
      canvas.drawCircle(center, ringRadius, ringPaint);
    }

    // 3. Three signature circles orbiting smoothly from a shared centre seed
    //    into their interlocking left / centre / right positions.
    final targets = <Offset>[
      Offset(cx - 8.0 * scale, cy), // Blue (left)
      Offset(cx, cy), // Pink (centre)
      Offset(cx + 8.0 * scale, cy), // Sun (right)
    ];

    // Orbital entry offsets give the launch a crisp kinetic swoop without jank.
    final entryOffsets = <Offset>[
      Offset(-24.0, -28.0),
      Offset(0.0, 26.0),
      Offset(24.0, -28.0),
    ];

    const colors = <Color>[C.blue, C.pink, C.sun];
    const windows = <(double, double)>[
      (0.00, 0.56),
      (0.11, 0.67),
      (0.22, 0.78),
    ];

    // Gentle cohesive harmonic breath once all three circles land.
    final harmonicScale = 1.0 + 0.045 * breathePulse;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(harmonicScale);
    canvas.translate(-cx, -cy);

    final activeCenters = <Offset>[];
    final activeRadii = <double>[];

    for (var i = 0; i < 3; i++) {
      final (start, end) = windows[i];
      final raw = ((progress - start) / (end - start)).clamp(0.0, 1.0);
      if (raw <= 0) continue;

      final moveT = Curves.easeOutCubic.transform(raw);
      final popScale = Curves.easeOutBack.transform(raw).clamp(0.0, 1.14);
      final alpha = Curves.easeOut.transform((raw * 1.6).clamp(0.0, 1.0));

      // Curved orbital path from centre + arc offset into target lock-in.
      final arcLift = math.sin(moveT * math.pi);
      final pos = Offset.lerp(center, targets[i], moveT)! +
          entryOffsets[i] * (1.0 - moveT) * (0.45 + 0.55 * arcLift);

      final r = baseRadius * popScale;
      activeCenters.add(pos);
      activeRadii.add(r);

      // Soft inner specular gradient so each disc feels tactile and dimensional.
      final discPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.35),
          radius: 1.05,
          colors: [
            Color.lerp(colors[i], Colors.white, 0.24)!.withValues(alpha: alpha),
            colors[i].withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: r.clamp(1.0, 200.0)));

      canvas.drawCircle(pos, r, discPaint);
    }

    // 4. Luminous overlap gleam where the circles interlock (clipped intersections).
    final gleamT = _window(0.55, 0.96, Curves.easeInOut);
    if (gleamT > 0 && activeCenters.length == 3) {
      final gleamAlpha = math.sin(gleamT * math.pi) * 0.26;
      if (gleamAlpha > 0.005) {
        for (var pair = 0; pair < 2; pair++) {
          final pA = Path()
            ..addOval(Rect.fromCircle(
              center: activeCenters[pair],
              radius: activeRadii[pair],
            ));
          final pB = Path()
            ..addOval(Rect.fromCircle(
              center: activeCenters[pair + 1],
              radius: activeRadii[pair + 1],
            ));
          final inter = Path.combine(PathOperation.intersect, pA, pB);
          canvas.drawPath(
            inter,
            Paint()..color = Colors.white.withValues(alpha: gleamAlpha),
          );
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClubesSplashPainter old) => old.progress != progress;
}
