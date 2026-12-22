import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../models/tone.dart';
import '../../services/performance_profile.dart';
import '../theme/clubes_theme.dart';
import 'lucy_mascot.dart';
import 'motion_widgets.dart';

/// Duolingo-style winding visual learning path connecting [PathNode] stepping
/// stones with a smooth S-curve trail.
///
///  * Completed nodes: Mint stone with gold star & checkmark.
///  * Active current node: Pulsing brand Blue ring + floating "START" pill +
///    mini [LucyMascot] cheer companion.
///  * Locked nodes: Muted elevated stone with subtle lock icon.
///  * Checkpoint nodes: Golden Sun trophy medallion.
///
/// Uses >= 56 dp tactile buttons and zero [BackdropFilter], staying locked at
/// 60 fps on Mali-4xx devices in both Light and Dark modes.
class ClubPathView extends StatelessWidget {
  const ClubPathView({
    super.key,
    required this.nodes,
    required this.onNodeTap,
    this.onLockedTap,
    this.accentColor,
    this.isKidMode = false,
    this.padding = const EdgeInsets.symmetric(vertical: C.s20, horizontal: C.s16),
  });

  final List<PathNode> nodes;
  final ValueChanged<PathNode> onNodeTap;
  final ValueChanged<PathNode>? onLockedTap;
  final Color? accentColor;
  final bool isKidMode;
  final EdgeInsets padding;

  static const _sCurveFractions = <double>[-0.48, 0.0, 0.48, 0.0];

  @override
  Widget build(BuildContext context) {
    if (nodes.isEmpty) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nodeDiameter = isKidMode ? 72.0 : 64.0;
    final stepHeight = isKidMode ? 162.0 : 150.0;
    final topHeadroom = 46.0; // space for floating "START" pill above node 0
    final bottomTail = 32.0;

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width - padding.horizontal;
          final amplitude = math.min(width * 0.24, 96.0);
          final centerX = width / 2;

          final centers = <Offset>[
            for (var i = 0; i < nodes.length; i++)
              Offset(
                centerX +
                    _sCurveFractions[i % _sCurveFractions.length] * amplitude,
                topHeadroom + nodeDiameter / 2 + i * stepHeight,
              ),
          ];

          final totalHeight =
              topHeadroom + (nodes.length - 1) * stepHeight + nodeDiameter + 54 + bottomTail;

          return SizedBox(
            width: width,
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Smooth winding trail behind all stepping stones.
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _WindingPathPainter(
                        centers: centers,
                        nodes: nodes,
                        completedColor:
                            isDark ? C.mint : const Color(0xFF1A9E72),
                        activeColor: accentColor ?? C.blue,
                        lockedColor: scheme.outlineVariant,
                      ),
                    ),
                  ),
                ),

                // Interactive stepping stones + labels.
                for (var i = 0; i < nodes.length; i++)
                  _PathNodeItem(
                    node: nodes[i],
                    center: centers[i],
                    diameter: nodeDiameter,
                    canvasWidth: width,
                    accentColor: accentColor ?? C.blue,
                    isKidMode: isKidMode,
                    onTap: () {
                      if (nodes[i].isLocked) {
                        onLockedTap?.call(nodes[i]);
                      } else {
                        onNodeTap(nodes[i]);
                      }
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PathNodeItem extends StatelessWidget {
  const _PathNodeItem({
    required this.node,
    required this.center,
    required this.diameter,
    required this.canvasWidth,
    required this.accentColor,
    required this.isKidMode,
    required this.onTap,
  });

  final PathNode node;
  final Offset center;
  final double diameter;
  final double canvasWidth;
  final Color accentColor;
  final bool isKidMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color fill;
    final Color lip;
    final Color iconFg;
    final IconData icon;

    if (node.isCheckpoint && !node.isLocked) {
      fill = C.sun;
      lip = const Color(0xFFC99700);
      iconFg = C.ink;
      icon = Icons.emoji_events_rounded;
    } else if (node.isCompleted) {
      fill = isDark ? C.mint : const Color(0xFF22B583);
      lip = const Color(0xFF147D59);
      iconFg = isDark ? C.ink : Colors.white;
      icon = Icons.check_rounded;
    } else if (node.isActive) {
      fill = accentColor;
      lip = Color.lerp(accentColor, Colors.black, 0.32)!;
      iconFg = Colors.white;
      icon = node.isCheckpoint ? Icons.emoji_events_rounded : node.mode.icon;
    } else {
      fill = scheme.surfaceContainerHigh;
      lip = scheme.outlineVariant;
      iconFg = scheme.onSurfaceVariant;
      icon = node.isCheckpoint
          ? Icons.emoji_events_outlined
          : Icons.lock_rounded;
    }

    final labelWidth = math.min(canvasWidth * 0.48, 176.0);
    final labelLeft = (center.dx - labelWidth / 2)
        .clamp(4.0, math.max(4.0, canvasWidth - labelWidth - 4.0))
        .toDouble();

    final showMascotOnLeft = center.dx > canvasWidth * 0.52;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Floating "START" pill above the active stone (tappable too).
        if (node.isActive)
          Positioned(
            left: center.dx - 44,
            top: center.dy - diameter / 2 - 40,
            width: 88,
            child: Center(
              child: TactileTap(
                onTap: onTap,
                scaleDown: 0.94,
                child: _StartCalloutPill(accentColor: fill),
              ),
            ),
          ),

        // Friendly mini Lucy companion cheering beside the active stone.
        if (node.isActive)
          Positioned(
            left: showMascotOnLeft
                ? center.dx - diameter / 2 - 52
                : center.dx + diameter / 2 + 12,
            top: center.dy - 20,
            child: IgnorePointer(
              child: LucyMascot(
                mood: LucyMood.cheer,
                size: isKidMode ? 46 : 40,
              ),
            ),
          ),

        // Pulsing ring halo behind the active stone (non-interactive so circle taps pass through).
        if (node.isActive)
          Positioned(
            left: center.dx - diameter / 2 - 12,
            top: center.dy - diameter / 2 - 12,
            child: IgnorePointer(
              child: _PulsingNodeHalo(
                size: diameter + 24,
                color: fill,
              ),
            ),
          ),

        // Tactile circular stepping stone (>= 56 dp touch target).
        Positioned(
          left: center.dx - diameter / 2,
          top: center.dy - diameter / 2,
          child: Semantics(
            button: true,
            enabled: !node.isLocked,
            label:
                '${node.title}, ${node.status.name}, ${node.mode.label}',
            child: TactileTap(
              onTap: onTap,
              scaleDown: 0.92,
              child: SizedBox(
                width: diameter,
                height: diameter + 6,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // Solid 3D bottom lip.
                    Positioned(
                      top: 6,
                      child: Container(
                        width: diameter,
                        height: diameter,
                        decoration: BoxDecoration(
                          color: lip,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    // Top tactile cap.
                    Container(
                      width: diameter,
                      height: diameter,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                        border: node.isLocked
                            ? Border.all(color: scheme.outlineVariant, width: 2)
                            : Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 2,
                              ),
                      ),
                      child: Icon(
                        icon,
                        size: diameter * 0.44,
                        color: iconFg,
                      ),
                    ),
                    // Gold star badge on completed stones.
                    if (node.isCompleted)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: C.sun,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: C.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Compact readable title & XP caption underneath the stone.
        Positioned(
          left: labelLeft,
          top: center.dy + diameter / 2 + 10,
          width: labelWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                node.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: (isKidMode ? C.label.copyWith(fontSize: 14) : C.label)
                    .copyWith(
                  fontWeight:
                      node.isActive ? FontWeight.w800 : FontWeight.w700,
                  color: node.isLocked
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                node.isCheckpoint ? 'Checkpoint' : node.mode.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: C.labelSm.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StartCalloutPill extends StatelessWidget {
  const _StartCalloutPill({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? C.darkCard : Colors.white;
    final fg = isDark ? Colors.white : accentColor;
    final borderColor = accentColor.withValues(alpha: 0.7);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1.8),
      ),
      child: Text(
        'START',
        style: C.eyebrow.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _PulsingNodeHalo extends StatefulWidget {
  const _PulsingNodeHalo({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<_PulsingNodeHalo> createState() => _PulsingNodeHaloState();
}

class _PulsingNodeHaloState extends State<_PulsingNodeHalo>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  bool _allowMotion(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return false;
    try {
      if (Provider.of<PerformanceProfile>(context, listen: false).isLowEnd) {
        return false;
      }
    } catch (_) {}
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_allowMotion(context)) {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..repeat();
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
    final ctrl = _controller;
    if (ctrl == null) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.color.withValues(alpha: 0.45),
            width: 3,
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final t = Curves.easeOut.transform(ctrl.value);
        final scale = 0.86 + 0.24 * t;
        final alpha = (1.0 - t) * 0.55;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.color.withValues(alpha: alpha.clamp(0.0, 1.0)),
                width: 3,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WindingPathPainter extends CustomPainter {
  const _WindingPathPainter({
    required this.centers,
    required this.nodes,
    required this.completedColor,
    required this.activeColor,
    required this.lockedColor,
  });

  final List<Offset> centers;
  final List<PathNode> nodes;
  final Color completedColor;
  final Color activeColor;
  final Color lockedColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    for (var i = 0; i < centers.length - 1; i++) {
      final p0 = centers[i];
      final p1 = centers[i + 1];
      final midY = (p0.dy + p1.dy) / 2;

      final segment = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);

      final fromDone = nodes[i].isCompleted;
      final toUnlocked = !nodes[i + 1].isLocked;

      if (fromDone && toUnlocked) {
        // Completed segment: crisp solid mint trail.
        canvas.drawPath(
          segment,
          Paint()
            ..color = completedColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.5
            ..strokeCap = StrokeCap.round,
        );
      } else {
        // Upcoming or locked segment: smooth dashed trail.
        final color = nodes[i].isActive
            ? activeColor.withValues(alpha: 0.65)
            : lockedColor;
        _drawDashedPath(
          canvas,
          segment,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const dashLen = 10.0;
    const gapLen = 8.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(_WindingPathPainter old) =>
      old.centers != centers ||
      old.nodes != nodes ||
      old.completedColor != completedColor ||
      old.activeColor != activeColor ||
      old.lockedColor != lockedColor;
}
