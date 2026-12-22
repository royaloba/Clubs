import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/clubes_theme.dart';

/// Small, intentional, tactile pieces used across the gameified UI.
/// Every tappable thing gives haptic + spring feedback so a child can feel
/// that a button did something without having to read a line of text.

/// Springy press wrapper. Wrap any card or icon; it scales down on tap and
/// springs back, with a light haptic. No InkSparkle, no BackdropFilter.
class BouncePress extends StatefulWidget {
  const BouncePress({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.95,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<BouncePress> createState() => _BouncePressState();
}

class _BouncePressState extends State<BouncePress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 260),
    lowerBound: 0,
    upperBound: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _c.forward(),
      onTapCancel: () => _c.reverse(),
      onTapUp: (_) {
        _c.reverse();
        if (widget.onTap != null) {
          if (widget.haptic) HapticFeedback.lightImpact();
          widget.onTap!.call();
        }
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_c.value);
          return Transform.scale(
            scale: 1 - (1 - widget.scale) * t,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// XP / points pill with WCAG AA contrast in both Light and Dark modes.
class XpPill extends StatelessWidget {
  const XpPill({
    super.key,
    required this.xp,
    this.compact = false,
    this.onDarkScrim = false,
  });

  final int xp;
  final bool compact;
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final dark = onDarkScrim || Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? C.sun.withValues(alpha: 0.16) : C.sunTint;
    final fg = dark ? C.sun : const Color(0xFF7A5900);
    final border = dark
        ? C.sun.withValues(alpha: 0.5)
        : const Color(0xFFD9A600).withValues(alpha: 0.55);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 14, color: fg),
          const SizedBox(width: 3),
          Text(
            compact ? '$xp' : '$xp XP',
            style: C.labelSm.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 10 : 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular level ring with the level number inside.
class LevelRing extends StatelessWidget {
  const LevelRing({
    super.key,
    required this.level,
    required this.progress,
    this.size = 42,
    this.color = C.mint,
    this.onDarkScrim = false,
  });

  final int level;
  final double progress;
  final double size;
  final Color color;
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = onDarkScrim || Theme.of(context).brightness == Brightness.dark;
    final fg = onDarkScrim ? Colors.white : scheme.onSurface;
    final subFg = onDarkScrim ? Colors.white70 : scheme.onSurfaceVariant;
    final trackColor = onDarkScrim
        ? Colors.white.withValues(alpha: 0.18)
        : scheme.onSurface.withValues(alpha: 0.12);
    final ringColor = (!dark && color == C.mint) ? const Color(0xFF1A9E72) : color;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress.clamp(0.0, 1.0),
          color: ringColor,
          trackColor: trackColor,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$level',
                style: C.h3.copyWith(
                  color: fg,
                  fontSize: size * 0.36,
                  height: 1,
                ),
              ),
              Text(
                'LVL',
                style: C.labelSm.copyWith(
                  color: subFg,
                  fontSize: size * 0.16,
                  height: 1.1,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });
  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 3;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor;
}

/// Netflix-style "TOP 10" rank ribbon on a poster.
class RankBadge extends StatelessWidget {
  const RankBadge({super.key, required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: C.hotRed,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TOP',
            style: C.labelSm.copyWith(
              color: Colors.white,
              fontSize: 7,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          Text(
            '$rank',
            style: C.h3.copyWith(
              color: Colors.white,
              fontSize: 15,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class NewBadge extends StatelessWidget {
  const NewBadge({super.key, this.label = 'NEW'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: C.blue,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: C.labelSm.copyWith(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Milestone pips — a game map made of dots.
class ProgressPips extends StatelessWidget {
  const ProgressPips({
    super.key,
    required this.total,
    required this.done,
    this.color = C.mint,
    this.size = 8,
    this.onDarkScrim = false,
  });

  final int total;
  final int done;
  final Color color;
  final double size;
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = onDarkScrim || Theme.of(context).brightness == Brightness.dark;
    final activeColor =
        (!dark && color == C.mint) ? const Color(0xFF1A9E72) : color;
    final inactiveColor = onDarkScrim
        ? Colors.white.withValues(alpha: 0.24)
        : scheme.onSurface.withValues(alpha: 0.16);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total.clamp(0, 12), (i) {
        final filled = i < done;
        return Container(
          margin: const EdgeInsets.only(right: 4),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: filled ? activeColor : inactiveColor,
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}

/// Round tinted icon button used in top bars and lab controls.
///
/// Automatically adapts foreground, background and border to Light and Dark
/// themes unless [onDarkScrim] is explicitly set (e.g. over a dark poster).
class GameIconButton extends StatelessWidget {
  const GameIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
    this.background,
    this.size = 38,
    this.badge,
    this.tooltip,
    this.onDarkScrim = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final Color? background;
  final double size;
  final int? badge;
  final String? tooltip;
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? (onDarkScrim ? Colors.white : scheme.onSurface);
    final bg = background ??
        (onDarkScrim
            ? Colors.black.withValues(alpha: 0.36)
            : scheme.surfaceContainerHigh);
    final borderColor = onDarkScrim
        ? Colors.white.withValues(alpha: 0.22)
        : scheme.outlineVariant;

    final button = BouncePress(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(
            color: borderColor,
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: size * 0.5, color: fg),
            if (badge != null && badge! > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  constraints: const BoxConstraints(minWidth: 15),
                  decoration: const BoxDecoration(
                    color: C.hotRed,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge! > 9 ? '9+' : '$badge',
                    textAlign: TextAlign.center,
                    style: C.labelSm.copyWith(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Section header with a game-ish left accent and a "see all" chevron.
class GameSectionTitle extends StatelessWidget {
  const GameSectionTitle({
    super.key,
    required this.title,
    this.icon,
    this.onSeeAll,
    this.trailing,
    this.onDarkScrim = false,
  });

  final String title;
  final IconData? icon;
  final VoidCallback? onSeeAll;
  final Widget? trailing;
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = onDarkScrim || Theme.of(context).brightness == Brightness.dark;
    final titleColor = onDarkScrim ? Colors.white : scheme.onSurface;
    final chevronColor =
        onDarkScrim ? Colors.white70 : scheme.onSurfaceVariant;
    final iconColor = dark ? C.mint : scheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(C.s16, 0, C.s12, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: C.h3.copyWith(fontSize: 16, color: titleColor),
            ),
          ),
          ?trailing,
          if (onSeeAll != null)
            BouncePress(
              haptic: false,
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.chevron_right_rounded,
                    size: 20, color: chevronColor),
              ),
            ),
        ],
      ),
    );
  }
}

/// A lightweight confetti overlay for a correct answer / finished club.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.duration = const Duration(seconds: 2)});

  final Duration duration;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward();

  final List<_Bit> _bits = List.generate(34, (i) {
    final rnd = math.Random(i * 7919);
    return _Bit(
      x: rnd.nextDouble(),
      drift: (rnd.nextDouble() - 0.5) * 0.4,
      delay: rnd.nextDouble() * 0.35,
      size: 4 + rnd.nextDouble() * 6,
      color: [C.blue, C.pink, C.sun, C.mint][i % 4],
      spin: rnd.nextDouble() * math.pi * 2,
    );
  });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _ConfettiPainter(progress: _c.value, bits: _bits),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Bit {
  const _Bit({
    required this.x,
    required this.drift,
    required this.delay,
    required this.size,
    required this.color,
    required this.spin,
  });
  final double x;
  final double drift;
  final double delay;
  final double size;
  final Color color;
  final double spin;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.bits});
  final double progress;
  final List<_Bit> bits;

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bits) {
      final t = ((progress - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final y = size.height * (0.18 + 0.9 * t * t);
      final x = size.width * (b.x + b.drift * t);
      final paint = Paint()
        ..color = b.color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin + t * 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: b.size, height: b.size * 0.55),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
