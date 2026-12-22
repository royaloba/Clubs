// Stadium ambience: 6–8 cheap silhouettes (circles) far behind the table,
// painted faint at depth.
import 'dart:math' as math;

import '../../../core/theme/clubes_theme.dart';
import 'tt_mesh.dart';

class TtCrowdCarver {
  TtCrowdCarver({this.count = 7});

  final int count;

  List<TtFace> call() {
    final rnd = math.Random(0xC0DC);
    final faces = <TtFace>[];
    for (var i = 0; i < count; i++) {
      final x = -1.2 + 2.4 * i / (count - 1) + TtMesh.jitter(rnd, 0.15);
      final y = 0.6 + 0.5 * (i % 2) + TtMesh.jitter(rnd, 0.1);
      final z = 1.8 + i * 0.35; // behind the table
      final r = 0.05 + rnd.nextDouble() * 0.04;
      faces.addAll(TtMesh.circle(
        Vec3(x, y, z),
        r,
        C.inkSoft.withValues(alpha: 0.18 + rnd.nextDouble() * 0.08),
      ));
    }
    return faces;
  }
}
