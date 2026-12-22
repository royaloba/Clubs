// Ping-pong ball — the 6-hexagon design (see the Wikipedia
// table_tennis_ball_design article): 3 hexagons around the +Z pole, 3
// around −Z, alternating colors. Radius is the ITTF regulation 0.020 m.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/clubes_theme.dart';
import 'tt_mesh.dart';

/// Classic red/white ball, or the all-blue style.
enum TtBallStyle { redWhite, blue }

class TtBallCarver {
  const TtBallCarver({this.style = TtBallStyle.redWhite});

  final TtBallStyle style;

  /// ITTF regulation ball radius: 40 mm.
  static const double radius = 0.020;

  List<TtFace> call() {
    final rnd = math.Random(0xB4);
    final faces = <TtFace>[];
    for (var i = 0; i < 6; i++) {
      final top = i < 3;
      final theta = top ? 0.75 : math.pi - 0.75;
      final azimuth = i * (2 * math.pi / 3);
      final c = Vec3(
        radius * math.sin(theta) * math.cos(azimuth),
        radius * math.sin(theta) * math.sin(azimuth),
        radius * (top ? math.cos(theta) : -math.cos(theta)),
      );
      // In-plane frame for the hexagon.
      final e1 = Vec3(1, 0, 0).cross(c).normalized();
      final e2 = c.cross(e1).normalized();
      final hv = radius + TtMesh.jitter(rnd, 0.002);
      final pts = [
        for (var k = 0; k < 6; k++) _hexPoint(c, e1, e2, k * math.pi / 3, hv),
      ];
      // Triangle fan from the panel center — 6 tris per panel.
      for (var k = 1; k <= 6; k++) {
        faces.add(TtFace(
          a: c,
          b: pts[k - 1],
          c: pts[k % 6],
          color: (i % 2 == 0) ? _main : _alt,
        ));
      }
    }
    return faces;
  }

  Color get _main => style == TtBallStyle.redWhite ? C.danger : C.blue;
  Color get _alt => style == TtBallStyle.redWhite ? Colors.white : C.surface;
}

Vec3 _hexPoint(Vec3 c, Vec3 e1, Vec3 e2, double angle, double r) =>
    (c + (e1 * math.cos(angle) + e2 * math.sin(angle)) * r).normalized();
