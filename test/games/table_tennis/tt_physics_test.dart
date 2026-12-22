import 'dart:math' as math;

import 'package:clubes/games/table_tennis/tt_math.dart';
import 'package:clubes/games/table_tennis/tt_physics.dart';
import 'package:flutter_test/flutter_test.dart';

/// A matcher for a [Vec3] within [tolerance] of [expected] per axis.
Matcher closeToVec3(Vec3 expected, [double tolerance = 1e-6]) =>
    predicate<Vec3>((v) =>
        (v.x - expected.x).abs() < tolerance &&
        (v.y - expected.y).abs() < tolerance &&
        (v.z - expected.z).abs() < tolerance);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TtBall.tick', () {
    test('advances pos and vel with gravity (GDD §4)', () {
      final ball = TtBall(pos: Vec3(0.5, 1.0, 0.2), vel: Vec3(1, 2, 3));
      ball.tick(0.1);
      expect(
        ball.pos,
        closeToVec3(
          Vec3(
            0.5 + 1 * 0.1,
            1.0 + 2 * 0.1 - 0.5 * TtConstants.g * 0.1 * 0.1,
            0.2 + 3 * 0.1,
          ),
          1e-4,
        ),
      );
      expect(ball.vel, closeToVec3(Vec3(1, 2 - TtConstants.g * 0.1, 3), 1e-4));
    });
  });

  group('TtBall.bounceOnTable', () {
    test('vz decelerates by ~0.85 per bounce', () {
      var vz = 2.0;
      final ball = TtBall(pos: Vec3(0, 0.096, TtConstants.tableTopZ));
      for (var i = 0; i < 2; i++) {
        ball.vel = Vec3(0, 0, vz);
        ball.bounceOnTable();
        expect(ball.vel.z,
            closeTo(-vz * TtConstants.bounceRestitution, 0.02),
            reason: 'bounce $i');
        vz = ball.vel.z.abs();
      }
    });

    test('bounces when the ball is above the table', () {
      final ball = TtBall(pos: Vec3(0, 0.2, 0.5), vel: Vec3(2.0, -1.0, 1.5));
      expect(ball.outOfBounds(), isFalse);
      ball.bounceOnTable();
      expect(ball.vel.z, closeTo(-1.5 * TtConstants.bounceRestitution, 0.01));
      expect(ball.vel.x, closeTo(2.0 * TtConstants.bounceFriction, 0.01));
      expect(ball.vel.y, closeTo(-1.0 * TtConstants.bounceFriction, 0.01));
    });

    test('spin.y sign changes the bounce vertical velocity', () {
      final tops = TtBall(
        pos: Vec3(0, 0.096, TtConstants.tableTopZ),
        vel: Vec3(0, 0, 2.0),
        spin: Vec3(0, TtConstants.topspinSpinY, 0),
      );
      tops.bounceOnTable();
      final back = TtBall(
        pos: Vec3(0, 0.096, TtConstants.tableTopZ),
        vel: Vec3(0, 0, 2.0),
        spin: Vec3(0, -TtConstants.topspinSpinY, 0),
      );
      back.bounceOnTable();
      // vz += -spin.y * radius * 0.55: positive spin.y adds downward speed.
      expect(tops.vel.z, lessThan(back.vel.z));
      expect(
        tops.vel.z,
        closeTo(
          -2.0 * TtConstants.bounceRestitution -
              TtConstants.topspinSpinY *
                  TtConstants.ballRadius *
                  TtConstants.spinVzFactor,
          0.02,
        ),
      );
    });

    test('spin damps by 0.7 per bounce', () {
      final ball = TtBall(
        pos: Vec3(0, 0.096, TtConstants.tableTopZ),
        spin: Vec3(3.0, 0, 0),
      );
      ball.bounceOnTable();
      expect(
        ball.spin.x,
        closeTo(3.0 * TtConstants.spinDampPerBounce, 0.01),
      );
    });

    test('rolling off the edge loses half the horizontal speed', () {
      final ball = TtBall(
        pos: Vec3(0, 0, TtConstants.tableTopZ - 0.01),
        vel: Vec3(2.0, -0.1, 0.4),
      );
      ball.bounceOnTable();
      expect(ball.vel.x, closeTo(1.0, 0.001));
      expect(ball.vel.z, closeTo(-0.4 * TtConstants.edgeVzFactor, 0.001));
    });
  });

  group('TtBall.netStringHit', () {
    test('string hit applies vx = -vx * 0.65 and counts as rising', () {
      final ball = TtBall(pos: Vec3(0.0, 0.5, 1.0), vel: Vec3(3.0, 0, 0.5));
      expect(ball.netStringHit(), isTrue);
      expect(
        ball.vel.x,
        closeTo(-3.0 * TtConstants.stringHitRestitution, 0.01),
      );
    });

    test('string hit while falling does not net', () {
      final ball = TtBall(pos: Vec3(0.1, 0.5, 1.0), vel: Vec3(3.0, 0, -0.5));
      expect(ball.netStringHit(), isFalse);
      expect(
        ball.vel.x,
        closeTo(-3.0 * TtConstants.stringHitRestitution, 0.01),
      );
    });

    test('no string hit outside the string', () {
      final ball = TtBall(pos: Vec3(0.3, 0.5, 1.0), vel: Vec3(3.0, 0, 0.5));
      expect(ball.netStringHit(), isFalse);
      expect(ball.vel, closeToVec3(Vec3(3.0, 0, 0.5)));
    });
  });

  group('TtBall.netPostHit', () {
    test('post hit applies vx = -vx * 0.30 and vy *= 0.7', () {
      final ball = TtBall(
        pos: Vec3(0.19, 0.5, TtConstants.netPostZ),
        vel: Vec3(3.0, 2.0, 1.0),
      );
      expect(ball.netPostHit(), isTrue);
      expect(
        ball.vel.x,
        closeTo(-3.0 * TtConstants.postHitRestitution, 0.01),
      );
      expect(ball.vel.y, closeTo(2.0 * TtConstants.postHitVyDamp, 0.01));
    });

    test('no post hit between the posts', () {
      final ball = TtBall(
        pos: Vec3(0.0, 0.5, TtConstants.netPostZ),
        vel: Vec3(3.0, 2.0, 1.0),
      );
      expect(ball.netPostHit(), isFalse);
      expect(ball.vel, closeToVec3(Vec3(3.0, 2.0, 1.0)));
    });
  });

  group('TtBall.outOfBounds', () {
    test('z below the slab is out of bounds', () {
      final ball = TtBall();
      ball.pos = Vec3(0, 0, -0.005);
      expect(ball.outOfBounds(), isFalse);
      ball.pos = Vec3(0, 0, -0.006);
      expect(ball.outOfBounds(), isTrue);
    });

    test('past the table lines while crossing is out of bounds', () {
      final ball = TtBall();
      ball.pos = Vec3(1.37, 0, 0.05);
      expect(ball.outOfBounds(), isFalse);
      ball.pos = Vec3(1.38, 0, 0.05);
      expect(ball.outOfBounds(), isTrue);
      ball.pos = Vec3(0, 0.7625, 0.05);
      expect(ball.outOfBounds(), isFalse);
      ball.pos = Vec3(0, 0.7626, 0.05);
      expect(ball.outOfBounds(), isTrue);
    });
  });

  group('TtBall.paddleLaunchFromDelta', () {
    test('launch angle in ±22° and speed in [4.0, 8.0]', () {
      const swipes = [
        Vec2(0, 1),
        Vec2(0, -1),
        Vec2(1, 0),
        Vec2(-1, 0),
        Vec2(1, 10),
        Vec2(-2, -1),
        Vec2(3, -4),
      ];
      for (final swipe in swipes) {
        for (final power in [0.0, 0.25, 0.5, 1.0]) {
          final launch = TtBall().paddleLaunchFromDelta(
            PaddleDelta(
              offsetFromCenter: Vec2(0, 0),
              swipeDirection: swipe,
              power: power,
            ),
          );
          final angle = TtMath.toDeg(
            math.atan2(launch.y - TtConstants.paddleHeight, launch.x),
          );
          expect(
            angle,
            inInclusiveRange(-TtConstants.launchMaxAngleDeg,
                TtConstants.launchMaxAngleDeg),
            reason: 'swipe $swipe power $power launch $launch',
          );
          final speed = math.sqrt(
            launch.x * launch.x +
                (launch.y - TtConstants.paddleHeight) *
                    (launch.y - TtConstants.paddleHeight),
          );
          expect(speed, inInclusiveRange(4.0, 8.0),
              reason: 'swipe $swipe power $power');
        }
      }
    });

    test('follows the GDD formula for angle and speed', () {
      final launch = TtBall().paddleLaunchFromDelta(
        const PaddleDelta(
          offsetFromCenter: Vec2(0, 0),
          swipeDirection: Vec2(0, 1),
          power: 1.0,
        ),
      );
      final angleRad = TtMath.toRad(TtConstants.launchMaxAngleDeg);
      expect(launch.x, closeTo(6.2 * math.cos(angleRad), 0.01));
      expect(
        launch.y,
        closeTo(6.2 * math.sin(angleRad) + TtConstants.paddleHeight, 0.01),
      );
    });
  });

  group('TtBall.applyPaddleSpin', () {
    test('swipe up with power > 0.55 gives topspin', () {
      final ball = TtBall();
      ball.applyPaddleSpin(
        const PaddleDelta(
          offsetFromCenter: Vec2(0, 0),
          swipeDirection: Vec2(0, 1),
          power: 0.8,
        ),
      );
      expect(ball.spin.y, closeTo(TtConstants.topspinSpinY, 0.001));
    });

    test('swipe up with power <= 0.55 gives no topspin', () {
      final ball = TtBall();
      ball.applyPaddleSpin(
        const PaddleDelta(
          offsetFromCenter: Vec2(0, 0),
          swipeDirection: Vec2(0, 1),
          power: 0.5,
        ),
      );
      expect(ball.spin.y, closeTo(0.0, 0.001));
    });

    test('gentle normal swipe gives backspin -1.0', () {
      final ball = TtBall();
      ball.applyPaddleSpin(
        const PaddleDelta(
          offsetFromCenter: Vec2(0, 0),
          swipeDirection: Vec2(1, 0),
          power: 0.2,
        ),
      );
      expect(ball.spin.y, closeTo(TtConstants.gentleBackspinY, 0.001));
    });
  });

  group('TtBall.decaySpin', () {
    test('decays as 0.88^t per second (GDD §4)', () {
      final ball = TtBall(spin: Vec3(8.0, 0, 0));
      ball.decaySpin(1.0);
      expect(ball.spin.x, closeTo(8.0 * 0.88, 0.05));
    });
  });

  group('TtBall.paddleTouch', () {
    test('ball within 0.30 of the paddle center counts as touched', () {
      final ball = TtBall(pos: Vec3(0, 0.1, 0));
      expect(ball.paddleTouch(Vec3(0, 0, 0)), isTrue);
      expect(ball.paddleTouch(Vec3(0, 0, 0.31)), isFalse);
    });
  });
}
