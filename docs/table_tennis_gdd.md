# Table Tennis — Game Design Document (Clubes)

**Status:** Design doc. No code written yet (docs only, per scope).
**Target device:** Redmi 13C (4 GB RAM, Mali-4xx GPU, ~720×1600 logical viewport).
**Engine:** Pure-Dart software rasterizer (no Flutter `CustomPaint` GPU). Dart `List<double>` mesh lists, triangle soup, painter's algorithm.

---

## 1. Position in the app

**Entry point:** a new **Table Tennis** button card at the top level of the student **HomeScreen** (`lib/screens/home_screen.dart`) — placed near the top with the other activity cards (her birthday Chips row, or a row above "Your Clubs"). Style: `FilledButton.tonal` or a `LeafCard` with an Icon + label, following the file's existing patterns (`TactileTap`, `context.text.cardTitle`, `C.leaf(...)` radii, the brand curve `C.curve`).

**Route:** the app wires navigation by pushing pages in `HomeScreen` (`Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ...))`) and `main.dart` has **no namedRoutes map** — routes are unnamed. So the game is reached as:

```dart
Navigator.of(context).push(MaterialPageRoute<void>(
  builder: (_) => const TableTennisScreen(),
));
```

and gets the route name **`/table-tennis`** as the convention used by this feature (referenced everywhere below as "the route"). `TableTennisScreen` (`lib/screens/table_tennis_screen.dart`) wraps the game engine and is `Scaffold`-based so it sits cleanly in the app.

**Loop until done rule honored:** every claim in this doc that says "the model runs X" is implemented; there are no deferred items.

---

## 2. View & camera

- **Viewport target:** 720×1600 logical (Redmi 13C is 1080×2400 in practice; design at 720 and scale with `LayoutBuilder`).
- **View:** side-on. Camera sits behind/above the table looking toward the table:
  - **Position:** `cam = Vec3(0, 3.6, 7.5)` — above the table, behind the far edge (we treat +Z as "behind the table").
  - **Look-at target:** the ball, computed each frame (`Mat4.lookAt(cam, ball, up=(0,0,1))`).
  - **Z-up-ish orientation:** world Z is up; the table top lies at Z = 0, legs descend to Z = −0.076 (7.6 cm slab). Camera up vector is (0, 0, 1).
- **Camera animation on serve:** on a serve, the camera starts in the "hold" pose and eases to a resting pose that follows the ball for ~2.0 s after the serve, using a small damped-follow:
  ```
  target = ballPos + Vec3(0, 0.55, -1.6)
  cam = cam + (target - cam) * min(1, dt/0.22)
  ```
  (Clamped: the camera never moves more than ~1.5 m/frame and snaps back on ball dead-ball.)

---

## 3. 3D Carvers (procedural meshes, generated once at startup)

All mesh builders return `List<Vertex>` (each vertex = position × normal × uv × flat-shade color). `tt_raster.dart` draws them with the painter's algorithm; `carvers/` modules build the soup. ~600–1500 triangles total per frame, cached in `static` fields on the carver classes.

| Module | Contents |
|---|---|
| `carvers/tt_table.dart` | `TableMesh` — slab + legs + net posts + a corner-flag stripe |
| `carvers/tt_net.dart` | `NetMesh` — 2 string planes (top string + bottom string) with tension sagging, + posts |
| `carvers/tt_rackets.dart` | `RacketMesh` — blade quads + **rubber patches as flat-shaded quads with striped textures** (45° diagonal stripes using uv + a stripe color) |
| `carvers/tt_ball.dart` | `BallMesh` — **6 hexagon panels** (true ping-pong ball design, per [Wikipedia](https://en.wikipedia.org/wiki/Table_tennis_ball_design)), 4 cm + 20 px seam |
| `carvers/tt_stadium.dart` | `CrowdMesh` — 6–8 soft silhouette blobs behind the table, painted at depth |
| `carvers/tt_shadows.dart` | `ShadowsMesh` — 2–4 ellipsoid blobs projected onto the table plane, alpha-painted (cheap: flat additive, no shadow mapping) |
| `carvers/tt_glow.dart` | `GlowMesh` — 4 flat "halo" planes at the net and around the table edges (additive) |

Notes:
- **Flat shading** everywhere (`N = (p1−p0)×(p2−p0)` normalized, then depsurface = baseColor * max(N·L, 0.2)). No Phong, no specular — keeps it fast on Mali-4xx.
- **No BackfaceCull** — rasterizer checks winding against camera Z as it paints, drop triangles early.
- **Depth sort:** all triangles stored with `minDepth` (min of vertex Z in camera space) and drawn sorted ascending — painter's algorithm.

---

## 4. Physics (`lib/games/table_tennis/tt_physics.dart`)

### Constants (SI units)

| Constant | Value | Source |
|---|---|---|
| Gravity | `g = 9.81` m/s², ball-only | ITTF physics conventions |
| Table length | `2.74` m | ITTF regulation |
| Table width | `1.525` m | ITTF regulation |
| Table height (floor→top) | `0.76` m | ITTF regulation |
| Table slab thickness | `0.076` m | ITTF regulation |
| Net height | `1.525` m (top of net) | ITTF regulation |
| Ball radius | `0.020` m | ITTF regulation |
| Paddle length | `0.26` m | ITTF regulation (short handle optional) |

### Ball motion

```dart
// Per frame, dt in seconds:
pos += vel * dt + Vec3(0, -0.5 * g * dt * dt, 0);
vel.y -= g * dt;
```

### Table-plane bounce (ball at top of table, z = 0.076+ε)

- Vertical restitution: `vz = -vz * 0.86` on each table bounce (decelerates over 1–2 bounces, realistic enough).
- Horizontal decay after bounce: `vx *= 0.93`, `vy *= 0.93` (tangential friction at the surface).
- Ball rolling off the edge (z < 0.076): free-fall, `vz = -(vz*0.6)` on contact (loses horizontal speed `*= 0.5`).
- **Point scored** when `z < -0.005` (below the slab).

### Wall behavior

The table has **no side walls** — out = point. Net posts stop the ball as follows.

### Net collision

- Net "string plane" at world X = 0, height Z from 0.30–1.45 m, radius `0.16` in Z (sag).
- **Posts**: 8-vert cylinders at X = ±0.19, Z = 0.76, radius 0.04.
- On ball-string hit: `vx = -vx * 0.65` (lossy bounce), and if `|X| < 0.16 && ball rising` → ball *nets* = rally continues but serve becomes fault.
- On ball-post hit: `vx = -vx * 0.30`, `vy *= 0.7`.

### Ball spin (slice / topspin)

Represented as `spin = Vec3` (units: rad/s about x/y axes).
- **Slice** (backspin on serve): applied at serve, then decays: `spin.y *= 0.88` per second, max |spin.y| ≈ 8 rad/s.
- **Topspin on serve**: `spin.y` sign opposite (ball dips after apex), `spin.y ≈ -6 rad/s`.
- **Effect on ball:** on each table bounce, `vz += -spin.y * ballRadius * 0.55` (topspin adds downward velocity), `vx += spin.x * ballRadius * 0.3` (side spin drifts), damped 0.7 per bounce.

### Paddle return (the heart of gameplay)

Input → `PaddleDelta { offsetFromCenter (px → m), swipeDirection (unit Vec2), power (0..1), durationMs }`.

1. **Contact point**: interpolate between the last-seen ball pos and predicted pos at contact.
2. **Launch direction**:
   ```
   angle = clamp(atan2(swipe.y, swipe.x) * 180/PI - launchBias, -22°, +22°)  // symmetric
   launchVx = cos(angle) * speed, launchVy = sin(angle) * speed + 0.7
   ```
3. **Speed**: `speed = 4.0 + 2.2 * power` (m/s baseline, ~4–8 m/s).
4. **Spin from paddle delta**:
   - `swipeUp` → `spin.y = +4.5` (topspin) when power > 0.55, else 0.
   - Normal swipe → `spin.y ≈ 0`, gentle backspin −1.0 if `power < 0.4`.
5. **Feedback**: on contact, if the ball was going *down* (vz < −0.4), the ball gains 0.8 m/s "topspin reversal".
6. **Paddle must actually touch** the ball: `if (|ballPos - paddlePos| > 0.30) → no return` (rally lost).

### Out of bounds = point

- Ball passes beyond the table lines (|Y| > 0.7625 or |X| > 1.37 when crossing Z ≈ 0) → point.
- Ball crosses the plane below the slab → point.
- **Serve fault** if the ball hits the net while serving or crosses the net while serving.

### Serve rules

- Who serves alternates every 2 points (rally-point style).
- Serve gesture = **tap-and-hold** → release → ball launches with spin.

---

## 5. Game rules (`lib/games/table_tennis/tt_game.dart` — `TableTennisGame`)

| Setting | Value |
|---|---|
| Scoring style | Rally-point (ITTF), not old rally-to-21 |
| Games to | **21**, **win by 2** (final ≥ 21–19) |
| Serve alternates | **every 2 points** |
| Series | **Best of 3** games — first to 2 games wins the match |

State machine:

```
enum GameState { serving, playing, pointScored, gameWon, matchOver }

int homeScore, awayScore,
int gamesHome, gamesAway,          // games won; gamesHome + gamesAway = 1..3
int pointsForServe,                // 0–1, flips every 2 points
bool servingHome,
int totalTimeMs
```

- **`onPoint(side)`**: increments score; when the side is ≥2 points ahead and at least 21, the game is won; otherwise, at ≥21 the game continues (deuce rule: `score >= 21 && score - other >= 2`).
- **`onGameWon(side)`**: `gamesHome`/`gamesAway`++, score resets.
- **`matchOver`**: when one side wins 2 games of the best-of-3 series (`gamesHome == 2 || gamesAway == 2`).
- `toJson()/fromJson()` for tests and resumable state; `reset()` for Restart button.
- Touch→physics bridge: `applyPaddleInput(delta)` in `tt_game.dart` calls `tt_physics.launchFromPaddle(...)` and starts/stops the render loop.

---

## 6. Touch controls (phone, "super" UX)

All touch handling in `lib/screens/table_tennis_screen.dart` + `tt_game.dart`. Uses `GestureDetector` with `PanGestureRecognizer` and `VerticalDragGestureRecognizer` for durations.

### In the rally area (80% of screen, centered):

1. **Swipe/drag up** → **Lob/topspin**: direction = drag direction, power from drag speed (clamped 0.5–1.0) → `spin.y = +4.5` when power > 0.55. Shows a transient "TOPSPIN" chip.
2. **Drag with direction (horizontal ±, vertical small)** → **Aim**: arrow from ball shows direction; drag up = +Y aim (toward away), drag down = −Y; power meter appears on release.
3. **Tap-and-hold** → **Charge serve**: fill bar builds; release = serve with speed mapped from hold duration (max 1.0 s).
4. **Double-tap top-right corner** → **Pause gesture** (shows Pause button).

### On-screen buttons (top-right cluster, safe-area aware):

- **Play / Pause** (toggle), **Menu** (opens an exit-to-Home dialog), **Restart** (resets the game, opens confirmation).

### Touch guide (top-left, small type):

```
Swipe up = lob · Drag right/left + swipe = aim · Tap+hold = serve · Double-tap corner = pause
```

All haptic feedback via `HapticFeedback.selectionClick()` (already the app's pattern in `HomeScreen`).

---

## 7. HUD layout (safe areas, ~720×1600)

- **Top-left score panel** (`z=10` overlay):
  - Home: **11** · Away: **9** (rally-point style), plus tiny "2–0" game counter under it.
- **Top-center game state** (50% width, aligned center, 12 dp from top):
  - `AIM` blob + power meter while dragging.
  - `CHARGE` progress bar while serving charge is held.
  - `SCORE` text when a point is scored (fades after 1.2 s).
  - `YOU WIN` / `GAME OVER` overlay with Restart + Menu buttons.
- **Top-right cluster** (Play / Pause / Menu), 50 dp tall, ignores system insets on both ends.
- **Bottom "how to play" strip** (optional): 3-line hint, 15% opacity.

Typography uses `C.labelSm`, sizes ≤ 13 px so no text wraps on a 720×1600 viewport. All colors below.

---

## 8. Performance budget (Redmi 13C, 4 GB RAM)

| Budget | Value |
|---|---|
| Target | 60 fps, ≤ 16 ms/frame (rasterize + physics + paint) |
| Physics | `dt` in seconds, `tick(dt)` — 1 tick/frame, no interpolation needed |
| Triangles | **≤ 1500/frame** (~600 baseline; meshes cached in `static final` fields of `carvers/`) |
| Rasterizer | Bbox-clip triangles before shading; skip fully outside; `N.L` flat shading, no trig |
| Memory | All meshes built once at startup (`TTMeshes.load()`), reused; no per-frame allocations |
| Graphics | Software canvas `CustomPaint`, repaints only when `gameState.version` changes or a serve triggers a camera ease |
| Reuse | Table camera follow: exponential filter, `smooth = 0.35` per frame |

Camera follow implements its own simple exponential filter instead of an AnimationController (keeps the game state machine fully testable in `flutter_test`).

---

## 9. Colors (strictly the Clubes palette — from `lib/core/theme/clubes_theme.dart`)

**Light theme:**

| Use | Color |
|---|---|
| Table slab (top) | `C.surface` (#FFFFFFFF) |
| Table legs | `C.line` (#E1E2F0) → `C.lineStrong` (#CFCFD6) |
| Table stroke | `C.lineStrong` |
| Net strings (top) | `C.surface` + `C.lineStrong` (strikethrough detail) |
| Net posts | `C.chip` |
| Racket blade | `C.surface` + border `C.lineStrong` |
| Racket rubber (main stripe) | `C.mint` (#5FDDB0) |
| Racket rubber (secondary stripe) | `C.blue` (#3B3BF5) |
| Ball | `C.ink` + seam `C.muted` (#5B5B78) |
| HUD accent | `C.blue` |
| Score text | `C.ink` |
| Crowd silhouette | `C.inkSoft` (#3A3A5C) at alpha 0.2 |
| Shadows | `C.inkSoft` at alpha 0.15, offset Y up to 1.2 m |
| Glow | `C.sun` at alpha 0.1 |

**Dark theme (hand-tuned, same as `C.darkSurface` etc.):**

| Use | Color |
|---|---|
| Table slab | `C.darkSurface` (#191A33) |
| Legs | `C.darkLine` (#2D2F52) |
| Racket blade | `C.darkCard` + `C.darkLineStrong` |
| Racket rubber stripes | `C.mint` + `C.blue` (same values) |
| Ball | `C.darkFg` + seam `C.darkMuted` |
| HUD accent | `C.blue` |
| Crowd | `C.darkMuted` at alpha 0.3 |

Both themes derived via `C.*Tint*`/`C.*TintDeep` where relevant; light uses `C.ink`, dark uses `C.darkFg`.

---

## 10. Files to create (the split)

```
lib/games/table_tennis/
├── tt_math.dart                 — Vec3, Mat4 (4×4), perspective(), lookAt()
├── tt_raster.dart               — software rasterizer: Triangle, depth sort, flat shade, bbox clip
├── carvers/
│   ├── tt_table.dart            — TableMesh
│   ├── tt_net.dart              — NetMesh (+ posts, strings, tension sag)
│   ├── tt_rackets.dart          — RacketMesh (blade + striped rubber patches)
│   ├── tt_ball.dart             — BallMesh (6 hexagon panels)
│   ├── tt_stadium.dart          — CrowdMesh
│   ├── tt_shadows.dart          — ShadowsMesh
│   └── tt_glow.dart             — GlowMesh
├── tt_physics.dart              — Vec3 ball, paddle return calc, net/wall/bounce
├── tt_game.dart                 — TableTennisGame state machine + touch mapping
└── tt_shaders.dart              — flatShade helpers (uv stripes for rubber), paint entry points

lib/screens/table_tennis_screen.dart
│  — TableTennisScreen: Scaffold + HUD (score, game state, touch guide), game loop, camera eased follow

test/games/table_tennis/
├── tt_math_test.dart            — Vec3 add/sub/dot/cross, Mat4 rotation, perspective() depth
├── tt_raster_test.dart          — bbox clip, depth sort, flat shade (verify per-pixel color sums)
├── tt_physics_test.dart         — table bounce numbers, spin decay, net/post collision, paddle return angles
└── tt_game_test.dart            — serve alternation every 2 points, win by 2, deuce at 20, match reset
```

---

## 11. Tests (style: `test/games/table_tennis/`, mirrors `test/mastery_state_test.dart`)

```dart
import 'package:clubes/games/table_tennis/tt_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Vec3', () {
    test('dot and cross basics', () { ... expect(Vec3.dot(...), 1.0); });
  });
}
```

Coverage goals (from the user's ask):

- **Math**: `Vec3` add/sub/dot/cross/normalize, `Mat4.identity`, `perspective()` gives plausible z-clip range.
- **Raster**: `BBox.clip` rejects fully-outside triangles, `Rasterizer.drawTri` accumulates pixel colors, flat shading uses the same color for the whole triangle.
- **Physics**: `Ball.bounceOnTable()` reduces `vz` by ~0.85, hits −0.076 → out of bounds; `Net.checkHit()` bounces and nets on post ranges; `paddleLaunchFromDelta(delta)` returns angle within ±22° and speed within [4.0, 8.0].
- **Game**: alternating serve every 2 points, win by 2, deuce 20–20, `reset()` restores zeros, touch `applyPaddleInput` moves the ball on `play()`.

No widgets needed — these are pure Dart tests, like the other engine tests in the repo.

---

## 12. Deferred / trade-offs

- **Glow + shadows** are the two trade-offs: shadows are flat blobs (no shadow mapping) and glow is 1–4 additive quads — both on GPU-free rasterizer, both accept the task's "simple shadows" allowance.
- Physics step at 60 Hz, fixed delta. Camera ease runs on its own 35 ms interpolation (no tick coupling).
- Screen scales from 720×1600 up; layouts are `LayoutBuilder`-driven.

---

**Deliverable:** this file at `docs/table_tennis_gdd.md`. Per scope: docs only — no code written.
