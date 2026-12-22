// Shared types and helpers for the table-tennis carvers.
//
// `TtFace` is the triangle of every procedural mesh; `Vec3` is re-exported
// from the game module's `../tt_math.dart` (the canonical 3D vector).
// `TtMesh` has the small shared builders plus the carvers' seeded jitter.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tt_math.dart';

export '../tt_math.dart' show Vec3;

/// One triangle of a procedural mesh.
class TtFace {
  const TtFace({required this.a, required this.b, required this.c, required this.color});

  final Vec3 a, b, c;
  final Color color;
}

/// Small shared helpers for the carvers.
class TtMesh {
  static List<TtFace> scale(List<TtFace> faces, double s) =>
      [for (final f in faces) TtFace(a: f.a * s, b: f.b * s, c: f.c * s, color: f.color)];

  static List<TtFace> translate(List<TtFace> faces, Vec3 t) =>
      [for (final f in faces) TtFace(a: f.a + t, b: f.b + t, c: f.c + t, color: f.color)];

  /// Two triangles for quad [a][b][c][d].
  static List<TtFace> quad(Vec3 a, Vec3 b, Vec3 c, Vec3 d, Color color) =>
      [TtFace(a: a, b: b, c: c, color: color), TtFace(a: a, b: c, c: d, color: color)];

  /// A solid box — 6 quads (12 triangles).
  static List<TtFace> box(Vec3 c, Vec3 s, Color color) {
    final x0 = c.x - s.x / 2, x1 = c.x + s.x / 2,
        y0 = c.y - s.y / 2, y1 = c.y + s.y / 2,
        z0 = c.z - s.z / 2, z1 = c.z + s.z / 2;
    final faces = <TtFace>[];
    faces.addAll(quad(Vec3(x0, y0, z0), Vec3(x1, y0, z0), Vec3(x1, y1, z0), Vec3(x0, y1, z0), color));
    faces.addAll(quad(Vec3(x0, y0, z1), Vec3(x1, y0, z1), Vec3(x1, y1, z1), Vec3(x0, y1, z1), color));
    faces.addAll(quad(Vec3(x0, y0, z0), Vec3(x1, y0, z0), Vec3(x1, y0, z1), Vec3(x0, y0, z1), color));
    faces.addAll(quad(Vec3(x0, y1, z0), Vec3(x1, y1, z0), Vec3(x1, y1, z1), Vec3(x0, y1, z1), color));
    faces.addAll(quad(Vec3(x0, y0, z0), Vec3(x0, y1, z0), Vec3(x0, y1, z1), Vec3(x0, y0, z1), color));
    faces.addAll(quad(Vec3(x1, y0, z0), Vec3(x1, y1, z0), Vec3(x1, y1, z1), Vec3(x1, y0, z1), color));
    return faces;
  }

  /// A flat circle fan around [center] in the XY plane.
  static List<TtFace> circle(Vec3 center, double r, Color color, {int segments = 12}) {
    final faces = <TtFace>[];
    final e1 = Vec3(1, 0, 0), e2 = Vec3(0, 1, 0);
    for (var i = 0; i < segments; i++) {
      final a = 2 * math.pi * i / segments;
      final b = 2 * math.pi * (i + 1) / segments;
      final p = (e1 * math.cos(a) + e2 * math.sin(a)) * r;
      final q = (e1 * math.cos(b) + e2 * math.sin(b)) * r;
      faces.add(TtFace(a: center, b: center + p, c: center + q, color: color));
    }
    return faces;
  }

  /// Deterministic hand-made wobble in `[-a, a]` — callers seed it.
  static double jitter(math.Random r, double a) => r.nextDouble() * 2 * a - a;
}
