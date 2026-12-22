import 'dart:ui';

import 'tt_math.dart';

/// A camera for the software rasterizer: a view ([eye], [target], [up]) plus
/// a perspective [projection]. Distances are meters and angles degrees.
class TtCamera {
  // The GDD (docs/table_tennis_gdd.md §2) fixes the resting camera: above the
  // table, behind the far edge. The game follows the ball when serving.
  static const Vec3 defaultEye = Vec3(0, 3.6, 7.5);
  static const Vec3 defaultTarget = Vec3(0, 0.76, 0);
  static const Vec3 defaultUp = Vec3(0, 1, 0);

  final Vec3 eye;
  final Vec3 target;
  final Vec3 up;

  /// Vertical field of view in degrees.
  final double fov;

  /// Aspect ratio (width / height) for the projection.
  final double aspect;

  /// Near plane distance, in meters (must be > 0).
  final double near;

  /// Far plane distance, in meters.
  final double far;

  /// View matrix: world points become camera coordinates.
  final Mat4 view;

  /// Projection matrix: camera space becomes clip space.
  final Mat4 projection;

  TtCamera({
    Vec3? eye,
    Vec3? target,
    Vec3? up,
    double fov = 55,
    double aspect = 1,
    double near = 0.1,
    double far = 100,
  })  : eye = eye ?? defaultEye,
        target = target ?? defaultTarget,
        up = up ?? defaultUp,
        fov = fov,
        aspect = aspect,
        near = near,
        far = far,
        view = Mat4.lookAt(
            eye ?? defaultEye, target ?? defaultTarget, up ?? defaultUp),
        projection = Mat4.perspective(TtMath.toRad(fov), aspect, near, far);

  /// Returns the camera-space z of [world]; more negative is farther away.
  double depth(Vec3 world) => view.transform(world).z;

  /// Projects [world] to NDC offsets, or null when behind the camera
  /// (clip w <= 0).
  Offset? project(Vec3 world) {
    final clip = view.transform(world);
    if (clip.w <= 0) return null;
    return Offset(clip.x / clip.w, clip.y / clip.w);
  }
}

/// Flat-shaded software rasterizer for table tennis geometry.
///
/// Triangles are queued with [submitTri] and drawn by [render] as 3-point
/// filled [Path]s, one color per triangle. There is no depth buffer; the
/// list is sorted by depth and drawn farthest-first so nearer triangles
/// paint on top.
class TtRenderer {
  final List<_Tri> _tris = <_Tri>[];
  TtCamera camera;

  TtRenderer({TtCamera? camera}) : camera = camera ?? TtCamera();

  /// Removes all queued triangles.
  void reset() => _tris.clear();

  /// Number of triangles currently queued.
  int get triCount => _tris.length;

  /// Queues a triangle for the next [render] pass. [depth] is the centroid
  /// camera-space depth, used to sort at render time.
  void submitTri(Vec3 a, Vec3 b, Vec3 c, Color color) {
    final depth = (camera.depth(a) + camera.depth(b) + camera.depth(c)) / 3;
    _tris.add(_Tri(a, b, c, color, depth));
  }

  /// Draws the queued triangles to [canvas] in [size] (screen pixels).
  ///
  /// Triangles are sorted by depth, farthest first (ascending camera-space
  /// depth). Triangles whose vertices are all outside the viewport are
  /// discarded; triangles straddling the edge are drawn and clipped by
  /// Flutter.
  void render(Canvas canvas, Size size) {
    final tris = List<_Tri>.of(_tris)..sort((a, b) => a.depth.compareTo(b.depth));
    final paint = Paint()..style = PaintingStyle.fill;
    for (final tri in tris) {
      final p0 = _toScreen(camera.project(tri.a), size);
      final p1 = _toScreen(camera.project(tri.b), size);
      final p2 = _toScreen(camera.project(tri.c), size);
      if (p0 == null || p1 == null || p2 == null) continue;
      if (_isOutside(p0, size) && _isOutside(p1, size) && _isOutside(p2, size)) {
        continue; // fully outside the viewport
      }
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      paint.color = tri.color;
      canvas.drawPath(path, paint);
    }
  }

  /// Maps an NDC offset to screen space for [size]; null in, null out.
  Offset? _toScreen(Offset? ndc, Size size) => ndc == null
      ? null
      : Offset(size.width * (ndc.dx + 1) / 2, size.height * (1 - ndc.dy) / 2);

  static bool _isOutside(Offset p, Size size) =>
      p.dx < 0 || p.dx > size.width || p.dy < 0 || p.dy > size.height;
}

/// A queued triangle with its precomputed centroid depth.
class _Tri {
  final Vec3 a;
  final Vec3 b;
  final Vec3 c;
  final Color color;
  final double depth;

  const _Tri(this.a, this.b, this.c, this.color, this.depth);
}
