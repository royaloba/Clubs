// The club table: 2.74 m × 1.525 m slab, top at y = 0.76, thickness 0.04.
// Y is up; the slab lies in the XZ plane (length along X, width along Z).
import 'dart:math' as math;

import '../../../core/theme/clubes_theme.dart';
import 'tt_mesh.dart';

class TtTableCarver {
  TtTableCarver();

  static const double length = 2.74; // X, end to end
  static const double width = 1.525; // Z, side to side
  static const double topY = 0.76;
  static const double thickness = 0.04;
  static const double halfL = length / 2; // 1.37
  static const double halfW = width / 2; // 0.7625
  static const double slabBottom = topY - thickness; // 0.72

  /// Net posts sit at x = ±0.1535 on the center line; the net strings are
  /// built by [TtNetCarver].
  static const double netPostsX = 0.1535;

  /// Net top (GDD: net height of 1.525 m above the table).
  static const double netTopY = topY + 1.525;

  /// Deterministic hand-made variation for this carver's meshes.
  static const int _seed = 0x7AB1E;

  List<TtFace> call() {
    final rnd = math.Random(_seed);
    final faces = <TtFace>[];

    // Slab — 2 quads split down the middle → 4 tris, C.ink.
    for (var k = 0; k < 2; k++) {
      final y = topY + TtMesh.jitter(rnd, 0.004);
      final x0 = -halfL + k * halfL;
      final x1 = x0 + halfL / 2;
      faces.addAll(TtMesh.quad(
        Vec3(x0, y, -halfW), Vec3(x1, y, -halfW),
        Vec3(x1, y, halfW), Vec3(x0, y, halfW),
        C.ink,
      ));
    }

    // Legs — 2 per end (4 total), box solids at the corners, C.inkSoft.
    for (var i = 0; i < 4; i++) {
      final sx = 0.10, sz = 0.10, sy = 0.72;
      final cx = (i.isEven ? -1 : 1) * (halfL - 0.06 + TtMesh.jitter(rnd, 0.004));
      final cz = (i < 2 ? -1 : 1) * (halfW - 0.06 + TtMesh.jitter(rnd, 0.004));
      final cy = slabBottom - sy / 2 + TtMesh.jitter(rnd, 0.002);
      faces.addAll(TtMesh.box(Vec3(cx, cy, cz), Vec3(sx, sy, sz), C.inkSoft));
    }

    // Net posts — at x = ±0.1535, from the table top up to the net top.
    for (final sx in [-netPostsX, netPostsX]) {
      final top = topY + TtMesh.jitter(rnd, 0.005);
      faces.addAll(TtMesh.quad(
        Vec3(sx, top, 0.015), Vec3(sx, top, -0.015),
        Vec3(sx, netTopY, -0.015), Vec3(sx, netTopY, 0.015),
        C.ink,
      ));
    }

    return faces;
  }
}
