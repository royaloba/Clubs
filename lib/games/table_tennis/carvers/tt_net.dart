// The net web: strings in the z = 0 plane over the center (x ∈ [−0.15, 0.15]),
// from the net top down to the table.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tt_mesh.dart';
import 'tt_table.dart';

class TtNetCarver {
  TtNetCarver();

  static const double _gap = 0.02; // strings every ~2 cm
  static const double _thickness = 0.012;
  static const double _x0 = -0.15, _x1 = 0.15;

  List<TtFace> call() {
    final rnd = math.Random(0x4E7);
    final faces = <TtFace>[];

    // Strings laid vertically, ~2 cm apart across x.
    for (var x = _x0; x <= _x1; x += _gap) {
      final top = TtTableCarver.netTopY + TtMesh.jitter(rnd, 0.006);
      final base = TtTableCarver.topY + TtMesh.jitter(rnd, 0.002);
      final xx = x + TtMesh.jitter(rnd, 0.004);
      faces.addAll(TtMesh.quad(
        Vec3(xx, top, 0), Vec3(xx + _thickness, top, 0),
        Vec3(xx + _thickness, base, 0), Vec3(xx, base, 0),
        Colors.white,
      ));
    }

    // 2 horizontal strings near the net top, along x.
    for (var k = 0; k < 2; k++) {
      final top = TtTableCarver.netTopY - TtMesh.jitter(rnd, 0.05);
      faces.addAll(TtMesh.quad(
        Vec3(_x0, top - _thickness, 0), Vec3(_x0, top, 0),
        Vec3(_x1, top, 0), Vec3(_x1, top - _thickness, 0),
        Colors.white,
      ));
    }

    return faces;
  }
}
