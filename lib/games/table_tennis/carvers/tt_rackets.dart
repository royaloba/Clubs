// Two rackets for the players: left at x ≈ −0.45, right at x ≈ +0.45;
// paddle length 0.24 m along Z.
import 'dart:math' as math;

import '../../../core/theme/clubes_theme.dart';
import 'tt_mesh.dart';

/// Paddles — blade on top, rubber patches on the two faces, grip handle
/// below with dot lines.
class TtPaddleCarver {
  const TtPaddleCarver();

  static const double leftX = -0.45;
  static const double rightX = 0.45;
  static const double length = 0.24;

  List<TtFace> call() => [..._racket(leftX), ..._racket(rightX)];

  List<TtFace> _racket(double cx) {
    final faces = <TtFace>[];
    final rnd = math.Random(0xAB11);

    // Blade — white block with seam lines.
    faces.addAll(TtMesh.box(Vec3(cx, 0.825, 0), Vec3(0.06, 0.05, length), C.surface));

    // Seam lines and a few cross-seam details at each seam.
    for (final sz in [-0.06, 0.06]) {
      faces.addAll(TtMesh.quad(
        Vec3(cx - 0.03, 0.805, sz), Vec3(cx + 0.03, 0.805, sz),
        Vec3(cx + 0.03, 0.855, sz), Vec3(cx - 0.03, 0.855, sz),
        C.chip,
      ));
      faces.addAll(TtMesh.quad(
        Vec3(cx, 0.83, sz), Vec3(cx, 0.85, sz + 0.006),
        Vec3(cx + 0.008, 0.86, sz + 0.004), Vec3(cx - 0.008, 0.86, sz + 0.004),
        C.sun,
      ));
    }

    // Rubber patches — C.pink on the top face, C.blue on the bottom face
    // (slightly different from each other).
    faces.addAll(TtMesh.quad(
      Vec3(cx + 0.02, 0.85, 0.03), Vec3(cx + 0.02, 0.85, 0.06),
      Vec3(cx - 0.02, 0.85, 0.06), Vec3(cx - 0.02, 0.85, 0.03),
      C.pink,
    ));
    faces.addAll(TtMesh.quad(
      Vec3(cx - 0.01, 0.80, 0.04), Vec3(cx - 0.01, 0.80, 0.01),
      Vec3(cx + 0.01, 0.80, 0.01), Vec3(cx + 0.01, 0.80, 0.04),
      C.blue,
    ));

    // Grip handle below the blade, with dot lines.
    faces.addAll(TtMesh.box(Vec3(cx, 0.70, 0), Vec3(0.06, 0.16, 0.06), C.surface));
    for (var k = 0; k < 4; k++) {
      final y = 0.62 + 0.035 * k + TtMesh.jitter(rnd, 0.004);
      faces.addAll(TtMesh.quad(
        Vec3(cx, y, 0.02), Vec3(cx, y + 0.008, 0.02),
        Vec3(cx, y + 0.008, 0.012), Vec3(cx, y, 0.012),
        C.ink,
      ));
    }

    return faces;
  }
}
