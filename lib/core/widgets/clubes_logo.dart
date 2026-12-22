import 'package:flutter/material.dart';

import '../theme/clubes_theme.dart';

/// The Clubes mark.
///
/// Three overlapping circles — blue, pink, sun — drawn the way the landing
/// page draws them, with the multiply blend that makes the overlaps go dark
/// instead of muddy. It is the one piece of the brand that appears as a
/// mark rather than as a colour, so it gets its own widget instead of
/// being an image asset: an asset would need three PNG densities for the
/// blend to work, and the blend has to recompute for the light and dark
/// variants anyway.
///
/// Drawing it as vectors also means it costs nothing on a Redmi 13C. The
/// whole thing is three circles.
class ClubesLogo extends StatelessWidget {
  const ClubesLogo({super.key, this.size = 38});

  /// The width of the mark in logical pixels. The height follows the
  /// landing page's 38:30 ratio.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 30 / 38,
      child: CustomPaint(
        painter: _LogoPainter(
          // The dark variant needs the sun circle to stay bright against
          // the dark paper, so the blend is dropped there — multiply against
          // a near-black background would turn the overlaps invisible.
          multiply: Theme.of(context).brightness == Brightness.light,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.multiply});

  final bool multiply;

  @override
  void paint(Canvas canvas, Size size) {
    // The landing page's geometry, scaled from a 38x30 viewBox.
    const r = 11.0;
    final scale = size.width / 38.0;
    final radius = r * scale;
    final cy = size.height / 2;
    final centers = <Offset>[
      Offset(11 * scale, cy),
      Offset(19 * scale, cy),
      Offset(27 * scale, cy),
    ];
    final colors = <Color>[C.blue, C.pink, C.sun];

    for (var i = 0; i < centers.length; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.fill;

      // On the light mark the overlapping circles multiply, so the blue
      // shows through where it sits under pink and sun. That is the
      // signature of the mark and it is worth the extra saveLayer.
      if (multiply && i > 0) {
        paint.blendMode = BlendMode.multiply;
      }

      canvas.drawCircle(centers[i], radius, paint);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.multiply != multiply;
}

/// The mark with the word beside it. Used on the Explore screen and
/// wherever the app introduces itself.
class ClubesWordmark extends StatelessWidget {
  const ClubesWordmark({super.key, this.size = 22, this.showMark = true});

  final double size;
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      'Clubes',
      style: C.h2.copyWith(
        fontSize: size,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );

    if (!showMark) return text;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClubesLogo(size: size * 1.7),
        const SizedBox(width: C.s10),
        text,
      ],
    );
  }
}
