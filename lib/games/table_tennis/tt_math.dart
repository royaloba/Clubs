import 'dart:math' as math;

/// Small static helpers shared by the table tennis engine.
///
/// Distances are meters and angles radians unless a helper says otherwise.
abstract final class TtMath {
  /// Clamps [value] into the inclusive range [min]..[max].
  static double clamp(double value, double min, double max) =>
      math.min(math.max(value, min), max);

  /// Linear interpolation between [a] and [b] by [t] (0 = a, 1 = b).
  static double lerp(double a, double b, double t) => a + (b - a) * t;

  /// Converts degrees to radians.
  static double toRad(double degrees) => degrees * math.pi / 180;

  /// Converts radians to degrees.
  static double toDeg(double radians) => radians * 180 / math.pi;
}

/// A 3-component vector of doubles.
class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  static const Vec3 origin = Vec3(0, 0, 0);

  Vec3 operator +(Vec3 other) => Vec3(x + other.x, y + other.y, z + other.z);

  Vec3 operator -(Vec3 other) => Vec3(x - other.x, y - other.y, z - other.z);

  /// Scales this vector by [s]; a negative scale mirrors the direction.
  Vec3 scale(double s) => Vec3(x * s, y * s, z * s);

  double dot(Vec3 other) => x * other.x + y * other.y + z * other.z;

  /// Returns the cross product of this and [other].
  Vec3 cross(Vec3 other) => Vec3(
        y * other.z - z * other.y,
        z * other.x - x * other.z,
        x * other.y - y * other.x,
      );

  double length() => math.sqrt(dot(this));

  /// Returns a unit-length copy; the zero vector normalizes to itself.
  Vec3 normalize() {
    final len = length();
    return len == 0 ? this : scale(1 / len);
  }

  /// Convenience alias for [normalize].
  Vec3 normalized() => normalize();

  /// Vector scaling — same as [scale].
  Vec3 operator *(double s) => scale(s);

  /// Vector scaling — same as [scale] with the reciprocal.
  Vec3 operator /(double s) => scale(1 / s);

  /// Returns this interpolated towards [other] by [t] (0 = this, 1 = other).
  Vec3 lerp(Vec3 other, double t) => this + (other - this).scale(t);

  @override
  bool operator ==(Object other) =>
      other is Vec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vec3($x, $y, $z)';
}

/// A 4-component vector of doubles. [Mat4.transform] returns this shape so a
/// caller doing its own divide keeps the perspective [w].
class Vec4 {
  final double x;
  final double y;
  final double z;
  final double w;

  const Vec4(this.x, this.y, this.z, this.w);

  @override
  bool operator ==(Object other) =>
      other is Vec4 &&
      other.x == x &&
      other.y == y &&
      other.z == z &&
      other.w == w;

  @override
  int get hashCode => Object.hash(x, y, z, w);
}

/// A 4x4 matrix of doubles, stored row-major. The convention is column
/// vectors: [transform] returns M * v.
class Mat4 {
  final List<double> m;

  Mat4(this.m) : assert(m.length == 16, 'Mat4 needs 16 doubles');

  /// The identity matrix.
  static Mat4 identity() =>
      Mat4(List<double>.generate(16, (i) => i % 5 == 0 ? 1.0 : 0.0));

  /// A perspective projection matrix. x and y are scaled by f = 1/tan(fovY/2)
  /// and the third row maps camera z in [-far, -near] into [-1, 1] with
  /// w = -z. Points in front of the camera have negative z and positive w;
  /// w <= 0 means behind the camera.
  static Mat4 perspective(double fovY, double aspect, double near, double far) {
    assert(near > 0 && far > near, 'need 0 < near < far');
    final f = 1 / math.tan(fovY / 2);
    final out = List<double>.filled(16, 0.0)
      ..[0] = f / aspect
      ..[5] = f
      ..[10] = (far + near) / (near - far)
      ..[11] = 2 * far * near / (near - far)
      ..[14] = -1;
    return Mat4(out);
  }

  /// A view matrix: world points become camera coordinates. The camera looks
  /// along -z (points in front have z < 0) and y is up.
  static Mat4 lookAt(Vec3 eye, Vec3 target, Vec3 up) {
    final f = (target - eye).normalize(); // forward
    final s = f.cross(up).normalize(); // right
    final u = s.cross(f); // up as seen from the camera
    final out = List<double>.filled(16, 0.0)
      ..[0] = s.x
      ..[1] = s.y
      ..[2] = s.z
      ..[3] = -s.dot(eye)
      ..[4] = u.x
      ..[5] = u.y
      ..[6] = u.z
      ..[7] = -u.dot(eye)
      ..[8] = -f.x
      ..[9] = -f.y
      ..[10] = -f.z
      ..[11] = f.dot(eye)
      ..[15] = 1;
    return Mat4(out);
  }

  /// Transforms [v] and returns the raw (not perspective-divided) clip-space
  /// [Vec4].
  Vec4 transform(Vec3 v) => Vec4(
        m[0] * v.x + m[1] * v.y + m[2] * v.z + m[3],
        m[4] * v.x + m[5] * v.y + m[6] * v.z + m[7],
        m[8] * v.x + m[9] * v.y + m[10] * v.z + m[11],
        m[12] * v.x + m[13] * v.y + m[14] * v.z + m[15],
      );

  @override
  String toString() => 'Mat4(${m.join(', ')})';
}
