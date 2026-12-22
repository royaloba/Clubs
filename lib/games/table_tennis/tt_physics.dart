import 'dart:math' as math;

import 'tt_math.dart';

/// A 2-component vector of doubles.
class Vec2 {
  final double x;
  final double y;

  const Vec2(this.x, this.y);

  /// Normalized copy of this vector; the zero vector normalizes to itself.
  Vec2 normalize() {
    final length = math.sqrt(x * x + y * y);
    return length == 0 ? this : Vec2(x / length, y / length);
  }

  double dot(Vec2 other) => x * other.x + y * other.y;

  @override
  bool operator ==(Object other) =>
      other is Vec2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vec2($x, $y)';
}

/// A paddle stroke from the touch layer.
class PaddleDelta {
  /// Paddle offset from the ball center, in meters.
  final Vec2 offsetFromCenter;

  /// Swipe direction as a unit [Vec2].
  final Vec2 swipeDirection;

  /// Stroke power, 0..1.
  final double power;

  /// Touch duration in milliseconds.
  final int durationMs;

  const PaddleDelta({
    required this.offsetFromCenter,
    required this.swipeDirection,
    this.power = 0.5,
    this.durationMs = 0,
  });
}

/// SI-unit constants for the table tennis engine, per the GDD §4.
abstract final class TtConstants {
  /// Gravity, ball only.
  static const double g = 9.81;

  /// Table length.
  static const double tableLength = 2.74;

  /// Table width.
  static const double tableWidth = 1.525;

  /// Table height, floor to top.
  static const double tableHeight = 0.76;

  /// Table slab thickness.
  static const double slab = 0.076;

  /// Net top height Z.
  static const double netTopZ = 1.525;

  /// Ball radius.
  static const double ballRadius = 0.020;

  /// Paddle length.
  static const double paddleLength = 0.26;

  /// The plane the ball rests on; the GDD §4 bounce section uses
  /// `z = 0.076+epsilon`.
  static const double tableTopZ = 0.076;

  /// Below this Z the ball is out of bounds (GDD §4).
  static const double outOfBoundsZ = -0.005;

  /// Net string plane: the string runs along Z 0.30–1.45 with sag radius
  /// 0.16 (GDD §4).
  static const double netStringZMin = 0.30;

  /// See [netStringZMin].
  static const double netStringZMax = 1.45;

  /// See [netStringZMin].
  static const double netStringRadius = 0.16;

  /// Net post cylinders: centers at X = ±[netPostX], Z = [netPostZ],
  /// radius [netPostRadius] (GDD §4).
  static const double netPostX = 0.19;

  /// See [netPostX].
  static const double netPostZ = 0.76;

  /// See [netPostX].
  static const double netPostRadius = 0.04;

  /// Paddle returns: `speed = [paddleSpeedMin] + [paddleSpeedPerPower] *
  /// power` (GDD §4).
  static const double paddleSpeedMin = 4.0;

  /// See [paddleSpeedMin].
  static const double paddleSpeedPerPower = 2.2;

  /// Constant added to the launch vertical velocity (GDD §4:
  /// `launchVy = sin(angle) * speed + 0.7`).
  static const double paddleHeight = 0.7;

  /// Launch angle clamp, ±[launchMaxAngleDeg] degrees (GDD §4).
  static const double launchMaxAngleDeg = 22.0;

  /// GDD §4 bounce coefficients.
  static const double bounceRestitution = 0.86; // vz = -vz * 0.86
  static const double bounceFriction = 0.93; // vx *= 0.93, vy *= 0.93
  static const double spinVzFactor = 0.55; // vz += -spin.y * radius * 0.55
  static const double spinVxFactor = 0.3; // vx += spin.x * radius * 0.3
  static const double spinDampPerBounce = 0.7; // spin damps 0.7 per bounce
  static const double edgeSpeedLoss = 0.5; // horizontal loss rolling off edge
  static const double edgeVzFactor = 0.6; // falling speed reverses 0.6
  static const double stringHitRestitution = 0.65; // vx = -vx * 0.65
  static const double postHitRestitution = 0.30; // vx = -vx * 0.30
  static const double postHitVyDamp = 0.7; // vy *= 0.7
  static const double paddleTouchRadius = 0.30; // paddle must touch within 0.30
  static const double sliceSpinDecay = 0.88; // spin.y decays 0.88 per second
  static const double topspinSpinY = 4.5; // swipe up with power > 0.55
  static const double gentleBackspinY = -1.0; // normal swipe power < 0.4
  static const double topspinReversal = 0.8; // gained when ball comes down hard
}

/// The physics-side ball handle.
class TtBall {
  /// Position in world coordinates (table top at z = 0.076).
  Vec3 pos;

  /// Velocity in m/s along X, Y (up) and Z (table-plane axes).
  Vec3 vel;

  /// Spin in rad/s about the X and Y axes.
  Vec3 spin;

  /// Creates a ball at rest on the table top.
  TtBall({Vec3? pos, Vec3? vel, Vec3? spin})
      : pos = pos ?? Vec3.origin,
        vel = vel ?? Vec3.origin,
        spin = spin ?? Vec3.origin;

  /// Advances the ball by [dt] seconds using the GDD §4 formula
  /// (`Vec3` is immutable, so [vel] is reassigned rather than decremented):
  ///
  /// ```dart
  /// pos += vel * dt + Vec3(0, -0.5 * g * dt * dt, 0);
  /// vel = vel + Vec3(0, -g * dt, 0);
  /// ```
  void tick(double dt) {
    pos += vel.scale(dt) + Vec3(0, -0.5 * TtConstants.g * dt * dt, 0);
    vel = vel + Vec3(0, -TtConstants.g * dt, 0);
  }

  /// Bounces the ball on the table plane (GDD §4): `vz = -vz * 0.86`
  /// vertical restitution when the ball is on the table, `vx *= 0.93` and
  /// `vy *= 0.93` tangential friction, plus the spin effect
  /// `vz += -spin.y * radius * 0.55` and `vx += spin.x * radius * 0.3`;
  /// spin damps by 0.7 per bounce. When rolling off the edge (z below the
  /// table top) the ball loses half of its horizontal speed on contact.
  void bounceOnTable() {
    if (pos.z < TtConstants.tableTopZ) {
      // Rolling off the edge (GDD §4): on contact the ball loses half of
      // its horizontal speed and the falling speed reverses with 0.6.
      if (vel.y < 0) {
        vel = Vec3(vel.x * TtConstants.edgeSpeedLoss, vel.y,
            -vel.z * TtConstants.edgeVzFactor);
      }
      return;
    }
    vel = Vec3(
      vel.x * TtConstants.bounceFriction +
          spin.x * TtConstants.ballRadius * TtConstants.spinVxFactor,
      vel.y * TtConstants.bounceFriction,
      -vel.z * TtConstants.bounceRestitution -
          spin.y * TtConstants.ballRadius * TtConstants.spinVzFactor,
    );
    spin = spin.scale(TtConstants.spinDampPerBounce);
  }

  /// Whether the ball hit the net string (GDD §4): |X| within the string
  /// width, Z within [netStringZMin]–[netStringZMax] plus the sag radius
  /// [netStringRadius].
  ///
  /// Applies the string bounce, `vx = -vx * 0.65`. Returns true when the
  /// ball was rising through the string (the netting case).
  bool netStringHit() {
    if (pos.x.abs() > TtConstants.netStringRadius ||
        pos.z < TtConstants.netStringZMin - TtConstants.netStringRadius ||
        pos.z > TtConstants.netStringZMax + TtConstants.netStringRadius) {
      return false;
    }
    vel = Vec3(-vel.x * TtConstants.stringHitRestitution, vel.y, vel.z);
    return vel.z > 0;
  }

  /// Whether the ball hit a net post cylinder (GDD §4): centers at
  /// X = ±[TtConstants.netPostX], Z = [TtConstants.netPostZ], radius
  /// [TtConstants.netPostRadius].
  ///
  /// Applies the post bounce, `vx = -vx * 0.30`, `vy *= 0.7`.
  bool netPostHit() {
    for (final cx in [TtConstants.netPostX, -TtConstants.netPostX]) {
      final dx = pos.x - cx;
      final dz = pos.z - TtConstants.netPostZ;
      if (dx * dx + dz * dz <=
          TtConstants.netPostRadius * TtConstants.netPostRadius) {
        vel = Vec3(-vel.x * TtConstants.postHitRestitution,
            vel.y * TtConstants.postHitVyDamp, vel.z);
        return true;
      }
    }
    return false;
  }

  /// Whether the ball is out of bounds: below the slab (`z < -0.005`) or,
  /// while crossing the playing plane, past the table lines (GDD §4:
  /// |Y| > 0.7625 or |X| > 1.37).
  bool outOfBounds() {
    if (pos.z < TtConstants.outOfBoundsZ) return true;
    return pos.z <= TtConstants.tableTopZ &&
        (pos.y.abs() > TtConstants.tableWidth / 2 ||
            pos.x.abs() > TtConstants.tableLength / 2);
  }

  /// Whether the paddle is within [TtConstants.paddleTouchRadius] of the
  /// ball — the GDD requires the paddle to actually touch the ball for a
  /// return.
  bool paddleTouch(Vec3 paddlePos) =>
      (paddlePos - pos).length() <= TtConstants.paddleTouchRadius;

  /// Converts a paddle touch into a launch velocity (GDD §4, "paddle
  /// return"):
  ///
  /// - `angle = clamp(atan2(swipe.y, swipe.x) * 180/PI - launchBias, ±22°)`
  /// - `speed = 4.0 + 2.2 * power`
  /// - `launchVx = cos(angle) * speed`,
  ///   `launchVy = sin(angle) * speed + 0.7`
  ///
  /// Returns the launch velocity along (X, Y, Z). A ball moving down hard
  /// (`vel.z < -0.4`) gains a topspin reversal of 0.8 m/s (GDD §4, item 5).
  Vec3 paddleLaunchFromDelta(PaddleDelta delta, {double launchBias = 0.0}) {
    final angle = TtMath.clamp(
      TtMath.toDeg(
        math.atan2(delta.swipeDirection.y, delta.swipeDirection.x),
      ) -
          launchBias,
      -TtConstants.launchMaxAngleDeg,
      TtConstants.launchMaxAngleDeg,
    );
    final speed = TtConstants.paddleSpeedMin +
        TtConstants.paddleSpeedPerPower * TtMath.clamp(delta.power, 0.0, 1.0);
    var launch = Vec3(
      speed * math.cos(TtMath.toRad(angle)),
      speed * math.sin(TtMath.toRad(angle)) + TtConstants.paddleHeight,
      0.0,
    );
    if (vel.z < -0.4) {
      launch = launch + Vec3(0, 0, TtConstants.topspinReversal);
    }
    return launch;
  }

  /// Applies the spin a paddle touch gives the ball (GDD §4, item 4): an
  /// upward swipe at power > 0.55 gives topspin `spin.y = +4.5`; a normal
  /// swipe gives `spin.y ≈ 0` and a gentle one (`power < 0.4`) gives
  /// gentle backspin `spin.y = -1.0`.
  void applyPaddleSpin(PaddleDelta delta) {
    final power = TtMath.clamp(delta.power, 0.0, 1.0);
    final swipeUp = delta.swipeDirection.y > 0;
    if (swipeUp) {
      spin = Vec3(0, power > 0.55 ? TtConstants.topspinSpinY : 0, spin.z);
    } else {
      spin = Vec3(0, power < 0.4 ? TtConstants.gentleBackspinY : 0, spin.z);
    }
  }

  /// Decays slice spin: `spin.y *= 0.88` per second (GDD §4).
  void decaySpin(double dt) {
    spin = spin.scale(math.pow(TtConstants.sliceSpinDecay, dt).toDouble());
  }
}

/// True while the physics render loop is running.
bool renderLoopRunning = false;

/// Starts the physics render loop.
void startRenderLoop() => renderLoopRunning = true;

/// Stops the physics render loop.
void stopRenderLoop() => renderLoopRunning = false;

/// Launches a ball from a paddle [delta]; speed is `4.0 + 2.2 * power`
/// (GDD §4) and the direction follows the swipe.
TtBall? launchFromPaddle(PaddleDelta delta) => TtBall(vel: TtBall().paddleLaunchFromDelta(delta));
