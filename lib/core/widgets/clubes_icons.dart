import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bespoke geometric vector icon set for Clubes.
///
/// Drawn with pure Canvas paths (zero external asset/font overhead, razor-sharp
/// on every DPR, budget-Android Mali-4xx safe) so the navigation bar, club feed
/// actions, and learning modes have an unmistakable studio-grade identity.
enum ClubesGlyph {
  home,
  clubs,
  requests,
  profile,
  path,
  tutorChat,
  imagine3d,
  assess,
  mentorStudio,
  illustrate,
  preview,
  search,
}

class ClubesIcon extends StatelessWidget {
  const ClubesIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    this.color,
    this.filled = false,
  });

  final ClubesGlyph glyph;
  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ClubesGlyphPainter(glyph: glyph, color: c, filled: filled),
      ),
    );
  }
}

class _ClubesGlyphPainter extends CustomPainter {
  const _ClubesGlyphPainter({
    required this.glyph,
    required this.color,
    required this.filled,
  });

  final ClubesGlyph glyph;
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeW = math.max(1.6, w * 0.082);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case ClubesGlyph.home:
        final p = Path()
          ..moveTo(w * 0.14, h * 0.46)
          ..lineTo(w * 0.50, h * 0.14)
          ..lineTo(w * 0.86, h * 0.46)
          ..lineTo(w * 0.86, h * 0.84)
          ..lineTo(w * 0.61, h * 0.84)
          ..lineTo(w * 0.61, h * 0.58)
          ..lineTo(w * 0.39, h * 0.58)
          ..lineTo(w * 0.39, h * 0.84)
          ..lineTo(w * 0.14, h * 0.84)
          ..close();
        canvas.drawPath(p, filled ? fill : stroke);

      case ClubesGlyph.clubs:
        // Stacked subscriptions-style cards with play/spark dot
        canvas.drawLine(
          Offset(w * 0.24, h * 0.16),
          Offset(w * 0.76, h * 0.16),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.17, h * 0.29),
          Offset(w * 0.83, h * 0.29),
          stroke,
        );
        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.12, h * 0.41, w * 0.76, h * 0.45),
          Radius.circular(w * 0.12),
        );
        if (filled) {
          canvas.drawRRect(box, fill);
          final cut = Path()
            ..moveTo(w * 0.44, h * 0.54)
            ..lineTo(w * 0.62, h * 0.635)
            ..lineTo(w * 0.44, h * 0.73)
            ..close();
          canvas.drawPath(
            cut,
            Paint()
              ..color = color.computeLuminance() > 0.5 ? Colors.black : Colors.white
              ..style = PaintingStyle.fill,
          );
        } else {
          canvas.drawRRect(box, stroke);
          final tri = Path()
            ..moveTo(w * 0.45, h * 0.55)
            ..lineTo(w * 0.61, h * 0.635)
            ..lineTo(w * 0.45, h * 0.72)
            ..close();
          canvas.drawPath(tri, fill);
        }

      case ClubesGlyph.requests:
        // YouTube-style bold circled plus for Requests / Create
        final c = Offset(w * 0.5, h * 0.5);
        final r = w * 0.39;
        if (filled) {
          canvas.drawCircle(c, r, fill);
          final inner = Paint()
            ..color = color.computeLuminance() > 0.5 ? Colors.black : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 1.05
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(w * 0.5, h * 0.31), Offset(w * 0.5, h * 0.69), inner);
          canvas.drawLine(Offset(w * 0.31, h * 0.5), Offset(w * 0.69, h * 0.5), inner);
        } else {
          canvas.drawCircle(c, r, stroke);
          canvas.drawLine(Offset(w * 0.5, h * 0.31), Offset(w * 0.5, h * 0.69), stroke);
          canvas.drawLine(Offset(w * 0.31, h * 0.5), Offset(w * 0.69, h * 0.5), stroke);
        }

      case ClubesGlyph.profile:
        final outerR = w * 0.40;
        final center = Offset(w * 0.5, h * 0.5);
        canvas.drawCircle(center, outerR, stroke);
        canvas.drawCircle(Offset(w * 0.5, h * 0.40), w * 0.13, filled ? fill : stroke);
        final arc = Rect.fromCenter(center: Offset(w * 0.5, h * 0.84), width: w * 0.52, height: h * 0.38);
        canvas.drawArc(arc, math.pi * 1.15, math.pi * 0.7, false, stroke);

      case ClubesGlyph.path:
        // Stepped subtopic nodes connected by a clean curve
        final curve = Path()
          ..moveTo(w * 0.24, h * 0.24)
          ..cubicTo(w * 0.76, h * 0.24, w * 0.24, h * 0.76, w * 0.76, h * 0.76);
        canvas.drawPath(curve, stroke);
        canvas.drawCircle(Offset(w * 0.24, h * 0.24), w * 0.11, fill);
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.10, filled ? fill : stroke);
        canvas.drawCircle(Offset(w * 0.76, h * 0.76), w * 0.11, fill);

      case ClubesGlyph.tutorChat:
        final bubble = Path()
          ..moveTo(w * 0.22, h * 0.20)
          ..lineTo(w * 0.78, h * 0.20)
          ..quadraticBezierTo(w * 0.88, h * 0.20, w * 0.88, h * 0.30)
          ..lineTo(w * 0.88, h * 0.64)
          ..quadraticBezierTo(w * 0.88, h * 0.74, w * 0.78, h * 0.74)
          ..lineTo(w * 0.40, h * 0.74)
          ..lineTo(w * 0.18, h * 0.88)
          ..lineTo(w * 0.22, h * 0.72)
          ..quadraticBezierTo(w * 0.12, h * 0.70, w * 0.12, h * 0.62)
          ..lineTo(w * 0.12, h * 0.30)
          ..quadraticBezierTo(w * 0.12, h * 0.20, w * 0.22, h * 0.20)
          ..close();
        canvas.drawPath(bubble, filled ? fill : stroke);
        if (!filled) {
          canvas.drawCircle(Offset(w * 0.36, h * 0.47), w * 0.05, fill);
          canvas.drawCircle(Offset(w * 0.50, h * 0.47), w * 0.05, fill);
          canvas.drawCircle(Offset(w * 0.64, h * 0.47), w * 0.05, fill);
        }

      case ClubesGlyph.imagine3d:
        // Isometric 3D cube
        final top = Offset(w * 0.5, h * 0.12);
        final right = Offset(w * 0.84, h * 0.31);
        final bRight = Offset(w * 0.84, h * 0.69);
        final bottom = Offset(w * 0.5, h * 0.88);
        final bLeft = Offset(w * 0.16, h * 0.69);
        final left = Offset(w * 0.16, h * 0.31);
        final mid = Offset(w * 0.5, h * 0.50);
        final hex = Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(right.dx, right.dy)
          ..lineTo(bRight.dx, bRight.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..lineTo(bLeft.dx, bLeft.dy)
          ..lineTo(left.dx, left.dy)
          ..close();
        canvas.drawPath(hex, stroke);
        canvas.drawLine(left, mid, stroke);
        canvas.drawLine(right, mid, stroke);
        canvas.drawLine(mid, bottom, stroke);
        if (filled) {
          final topFace = Path()
            ..moveTo(top.dx, top.dy)
            ..lineTo(right.dx, right.dy)
            ..lineTo(mid.dx, mid.dy)
            ..lineTo(left.dx, left.dy)
            ..close();
          canvas.drawPath(topFace, fill);
        }

      case ClubesGlyph.assess:
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.12)
          ..lineTo(w * 0.84, h * 0.26)
          ..lineTo(w * 0.84, h * 0.52)
          ..quadraticBezierTo(w * 0.84, h * 0.78, w * 0.50, h * 0.89)
          ..quadraticBezierTo(w * 0.16, h * 0.78, w * 0.16, h * 0.52)
          ..lineTo(w * 0.16, h * 0.26)
          ..close();
        canvas.drawPath(shield, stroke);
        final chk = Path()
          ..moveTo(w * 0.35, h * 0.51)
          ..lineTo(w * 0.46, h * 0.62)
          ..lineTo(w * 0.67, h * 0.40);
        canvas.drawPath(chk, stroke);

      case ClubesGlyph.mentorStudio:
        // Broadcast / Studio podium spark
        final cap = Path()
          ..moveTo(w * 0.12, h * 0.42)
          ..lineTo(w * 0.50, h * 0.22)
          ..lineTo(w * 0.88, h * 0.42)
          ..lineTo(w * 0.50, h * 0.62)
          ..close();
        canvas.drawPath(cap, filled ? fill : stroke);
        final base = Path()
          ..moveTo(w * 0.28, h * 0.52)
          ..lineTo(w * 0.28, h * 0.72)
          ..quadraticBezierTo(w * 0.50, h * 0.84, w * 0.72, h * 0.72)
          ..lineTo(w * 0.72, h * 0.52);
        canvas.drawPath(base, stroke);

      case ClubesGlyph.illustrate:
        // Four-point studio spark
        final star = Path()
          ..moveTo(w * 0.50, h * 0.10)
          ..quadraticBezierTo(w * 0.54, h * 0.46, w * 0.90, h * 0.50)
          ..quadraticBezierTo(w * 0.54, h * 0.54, w * 0.50, h * 0.90)
          ..quadraticBezierTo(w * 0.46, h * 0.54, w * 0.10, h * 0.50)
          ..quadraticBezierTo(w * 0.46, h * 0.46, w * 0.50, h * 0.10)
          ..close();
        canvas.drawPath(star, filled ? fill : stroke);

      case ClubesGlyph.preview:
        final eye = Path()
          ..moveTo(w * 0.10, h * 0.50)
          ..quadraticBezierTo(w * 0.50, h * 0.16, w * 0.90, h * 0.50)
          ..quadraticBezierTo(w * 0.50, h * 0.84, w * 0.10, h * 0.50)
          ..close();
        canvas.drawPath(eye, stroke);
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.13, filled ? fill : stroke);

      case ClubesGlyph.search:
        canvas.drawCircle(Offset(w * 0.44, h * 0.44), w * 0.28, stroke);
        canvas.drawLine(Offset(w * 0.65, h * 0.65), Offset(w * 0.86, h * 0.86), stroke);
    }
  }

  @override
  bool shouldRepaint(_ClubesGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.filled != filled;
}
