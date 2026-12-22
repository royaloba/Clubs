import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../games/table_tennis/carvers/tt_ball.dart';
import '../games/table_tennis/carvers/tt_crowd.dart';
import '../games/table_tennis/carvers/tt_mesh.dart';
import '../games/table_tennis/carvers/tt_net.dart';
import '../games/table_tennis/carvers/tt_rackets.dart';
import '../games/table_tennis/carvers/tt_table.dart';
import '../games/table_tennis/tt_game.dart';
import '../games/table_tennis/tt_math.dart';
import '../games/table_tennis/tt_physics.dart';
import '../games/table_tennis/tt_raster.dart';

/// Table Tennis game screen (phone, portrait).
///
/// See `docs/table_tennis_gdd.md` for the design: §2 view/camera, §6 touch
/// controls, §7 HUD, §8 performance, §9 colors. This file is the phone shell:
/// it wraps the pure-Dart software rasterizer (`TtRenderer`/`TtCamera`) and
/// the game state machine (`TableTennisGame`) with a per-frame loop, the
/// touch→game bridge and the HUD. The engine files are untouched.
class TableTennisScreen extends StatefulWidget {
  const TableTennisScreen({super.key});

  @override
  State<TableTennisScreen> createState() => _TableTennisScreenState();
}

/// The screen state: game, renderer, camera, HUD touch state and the loop.
/// The 3D scene is drawn by [_TtScenePainter].
class _TableTennisScreenState extends State<TableTennisScreen>
    with TickerProviderStateMixin {
  /// Game state machine (GDD §5).
  final TableTennisGame _game = TableTennisGame();

  /// Software rasterizer (GDD §2/§8); triangles are queued per frame.
  final TtRenderer _renderer = TtRenderer();

  /// Resting camera (GDD §2: `Vec3(0, 3.6, 7.5)`), moved by the damped follow.
  Vec3 _cam = Vec3(0, 3.6, 7.5);

  // -- Startup-cached meshes (GDD §8: built once, reused every frame). ------

  late final List<TtFace> _tableFaces = TtTableCarver().call();
  late final List<TtFace> _netFaces = TtNetCarver().call();
  late final List<TtFace> _racketFaces = TtPaddleCarver().call();
  late final List<TtFace> _ballFaces = TtBallCarver().call();
  late final List<TtFace> _crowdFaces = TtCrowdCarver().call();

  /// Faint shadow blobs on the table plane via `TtMesh.circle` (GDD §2/§8).
  late final List<TtFace> _shadowFaces = [
    ...TtMesh.circle(
      Vec3(0, 0.76, -0.35),
      0.3,
      C.inkSoft.withValues(alpha: 0.12),
    ),
    ...TtMesh.circle(
      Vec3(0, 0.76, 0.15),
      0.4,
      C.inkSoft.withValues(alpha: 0.10),
    ),
  ];

  // -- Per-frame loop (GDD §8: ~60 fps). ------------------------------------

  late AnimationController _loop;

  int _lastTickMs = 0;
  bool _paused = false;

  // -- Touch state (GDD §6). --------------------------------------------------

  bool _panActive = false;
  Offset _panStart = Offset.zero;
  Offset _panLast = Offset.zero;
  int _panStartMs = 0;
  Timer? _holdTimer;

  bool _charging = false; // tap-and-hold serve charge
  double _chargeMs = 0;
  bool _aimActive = false; // aim mode during a drag

  int _lastPointMs = 0;
  String? _overlayText;

  static const double _topBarH = 56.0;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..repeat();
    _loop.addListener(_onTick);
  }

  @override
  void dispose() {
    _loop.dispose();
    _holdTimer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- the frame

  /// Per-frame tick of the 60 fps loop: steps physics, moves the camera.
  void _onTick() {
    final nowMs = DateTime.now().microsecondsSinceEpoch ~/ 1000;
    final dt = _lastTickMs == 0 ? 0.0 : (nowMs - _lastTickMs) / 1000;
    _lastTickMs = nowMs;
    if (_paused) return;
    _game.tick((dt * 1000).round());
    _stepPhysics(dt);
    _moveCamera(dt);
    setState(() {});
  }

  /// Advances the ball each frame (GDD §4) and ends the rally when the ball
  /// leaves the table (point). [dt] is in seconds.
  void _stepPhysics(double dt) {
    final ball = _game.ball;
    if (ball == null || dt <= 0) return;
    ball.tick(dt);
    ball.bounceOnTable();
    ball.netStringHit();
    ball.netPostHit();
    ball.decaySpin(dt);
    if (ball.outOfBounds()) {
      // The screen has no rackets to miss, so out of bounds = the point goes
      // to the side that did not serve.
      final scoredHome = !_game.servingHome;
      _game.onPoint(scoredHome);
      _game.ball = null;
      if (_game.state == GameState.gameWon) {
        _game.onGameWon(scoredHome);
        _overlayText = _game.matchOver ? 'YOU WIN' : 'GAME OVER';
      }
      _lastPointMs = DateTime.now().millisecondsSinceEpoch;
    }
  }

  /// GDD §2: damped follow, `cam += (target - cam) * min(1, dt/0.22)`,
  /// toward `target = ballPos + Vec3(0, 0.55, -1.6)`.
  void _moveCamera(double dt) {
    final ball = _game.ball;
    if (ball == null) return;
    final target = ball.pos + Vec3(0, 0.55, -1.6);
    _cam = _cam + (target - _cam) * math.min(1.0, dt / 0.22);
  }

  // ---------------------------------------------------------- the touch map

  /// Hold timer before a drag becomes a "charge serve".
  static const int _holdMs = 420;

  void _onPanStart(DragStartDetails d) {
    _panActive = true;
    _panStart = d.globalPosition;
    _panLast = d.globalPosition;
    _panStartMs = DateTime.now().microsecondsSinceEpoch ~/ 1000;
    _charging = false;
    _chargeMs = 0;
    _holdTimer?.cancel();
    _holdTimer = Timer(Duration(milliseconds: _holdMs), () {
      if (!_panActive || !mounted) return;
      final dx = _panLast.dx - _panStart.dx;
      final dy = _panLast.dy - _panStart.dy;
      if (math.sqrt(dx * dx + dy * dy) > 24) return; // moved: aim, not serve
      setState(() => _charging = true);
      HapticFeedback.selectionClick();
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _panLast = d.globalPosition;
    final nowMs = DateTime.now().microsecondsSinceEpoch ~/ 1000;
    setState(() {
      if (_charging) {
        _chargeMs = (nowMs - _panStartMs).toDouble();
      } else {
        _aimActive = true;
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _holdTimer?.cancel();
    final charging = _charging;
    _panActive = false;
    setState(() {
      _charging = false;
      _aimActive = false;
    });
    final ball = _game.ball;
    if (charging || ball == null || _game.state == GameState.serving) {
      _launchFromPan(details, charging);
    }
  }

  void _onPanCancel() {
    _holdTimer?.cancel();
    _panActive = false;
    setState(() {
      _charging = false;
      _aimActive = false;
    });
  }

  /// Touch→game bridge (GDD §6): release while serving launches the ball via
  /// `applyPaddleInput(PaddleDelta(...))`.
  void _launchFromPan(DragEndDetails details, bool charging) {
    HapticFeedback.selectionClick();
    final v = details.velocity.pixelsPerSecond;
    final speed = math.sqrt(v.dx * v.dx + v.dy * v.dy);
    final swipe = speed == 0 ? Vec2(0, 1) : Vec2(v.dx / speed, v.dy / speed);
    final power = charging
        ? TtMath.clamp(_chargeMs / 1000, 0.05, 1.0)
        : TtMath.clamp(speed / 500, 0.05, 1.0);
    _game.applyPaddleInput(
      PaddleDelta(
        offsetFromCenter: Vec2(0, 0),
        swipeDirection: swipe,
        power: power,
        durationMs: charging ? _chargeMs.round() : 0,
      ),
    );
    setState(() {});
  }

  /// Double-tap: pause the rally (GDD §6, "Double-tap corner → pause").
  void _onDoubleTap() {
    setState(() => _paused = !_paused);
    HapticFeedback.selectionClick();
  }

  // -------------------------------------------------------------- the HUD

  void _togglePause() {
    setState(() => _paused = !_paused);
    HapticFeedback.selectionClick();
  }

  void _onRestartPressed() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restart game'),
        content: const Text('Score and games reset to 0–0.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(onPressed: _restart, child: const Text('Restart')),
        ],
      ),
    );
  }

  void _restart() {
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _game.reset();
      _game.ball = null;
      _charging = false;
      _chargeMs = 0;
      _aimActive = false;
      _overlayText = null;
      _lastPointMs = 0;
    });
  }

  void _onMenuPressed() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave Table Tennis?'),
        content: const Text("You'll return to Home when you leave."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  Color get _fgColor => context.text.bodyText.color!;
  Color get _mutedColor => context.text.bodyMuted.color!;
  TextStyle get _label => context.text.caption;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: context.text.surfaceLow,
      body: LayoutBuilder(
        builder: (context, box) {
          final gameSize = Size(
            box.maxWidth,
            math.max(0.0, box.maxHeight - pad.top - pad.bottom - _topBarH),
          );
          final width = box.maxWidth;
          return Stack(
            children: [
              // 1. Game area — the 3D scene, minus the top bar and safe areas.
              Positioned(
                top: pad.top,
                left: 0,
                right: 0,
                height: gameSize.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onDoubleTap: _onDoubleTap,
                  onPanStart: _onPanStart,
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  onPanCancel: _onPanCancel,
                  child: CustomPaint(
                    size: gameSize,
                    painter: _TtScenePainter(this),
                  ),
                ),
              ),
              // 2. Top bar: score (left), game state (center), buttons (right).
              Positioned(
                top: 0,
                left: 0,
                height: _topBarH,
                child: _topBar(width),
              ),
              // 3. Bottom "how to play" strip.
              Positioned(
                bottom: pad.bottom + C.s10,
                left: 0,
                right: 0,
                child: Text(
                  'Swipe up = lob · Drag right/left + swipe = aim · '
                  'Tap+hold = serve · Double-tap corner = pause',
                  textAlign: TextAlign.center,
                  style: _label.copyWith(
                    color: _mutedColor.withValues(alpha: 0.15),
                  ),
                ),
              ),
              // 4. YOU WIN / GAME OVER overlay with Restart + Menu.
              if (_overlayText != null)
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: C.s20,
                        vertical: C.s14,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.text.surfaceLow,
                          borderRadius: C.leaf(C.rXl),
                          border: Border.all(color: C.lineStrong),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _overlayText!,
                              style: C.h3.copyWith(
                                fontSize: 30,
                                color: _fgColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: C.s14),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _iconButton(
                                  icon: Icons.refresh_rounded,
                                  onTap: _onRestartPressed,
                                ),
                                const SizedBox(width: C.s10),
                                _iconButton(
                                  icon: Icons.menu_open_rounded,
                                  onTap: _onMenuPressed,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _iconButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: context.text.surfaceLow,
          shape: BoxShape.circle,
          border: Border.all(color: C.lineStrong),
        ),
        child: Icon(icon, size: 20, color: _fgColor),
      ),
    );
  }

  /// Top bar: score panel (left), game state (center), buttons (right).
  Widget _topBar(double width) {
    return Stack(
      fit: StackFit.loose,
      children: [
        Positioned(top: 0, left: 0, child: _scorePanel()),
        Positioned(
          top: 0,
          left: width * 0.25,
          width: width * 0.5,
          child: _centerPanel(),
        ),
        // Top-right cluster — placed top-right, ignoring system insets.
        Positioned(
          top: 0,
          right: 0,
          child: SizedBox(
            height: _topBarH,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _iconButton(
                  icon: _paused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                  onTap: _togglePause,
                ),
                const SizedBox(width: C.s12),
                _iconButton(icon: Icons.menu_rounded, onTap: _onMenuPressed),
                const SizedBox(width: C.s12),
                _iconButton(
                  icon: Icons.refresh_rounded,
                  onTap: _onRestartPressed,
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Top-LEFT score panel (GDD §7): Home vs Away + tiny game counter.
  Widget _scorePanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(C.s16, C.s14, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Home', style: _label.copyWith(color: _mutedColor)),
          Text(
            '${_game.homeScore}',
            style: C.h3.copyWith(fontSize: 20, color: _fgColor),
          ),
          const SizedBox(height: 2),
          Text('Away', style: _label.copyWith(color: _mutedColor)),
          Text(
            '${_game.awayScore}',
            style: C.h3.copyWith(fontSize: 20, color: _fgColor),
          ),
          if (_game.gamesHome + _game.gamesAway > 0) ...[
            const SizedBox(height: 2),
            Text(
              '${_game.gamesHome}–${_game.gamesAway}',
              style: _label.copyWith(color: _mutedColor, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  /// Top-CENTER game state panel (GDD §7): AIM chip, charge bar, SCORE fade
  /// chip.
  Widget _centerPanel() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final fade = _lastPointMs > 0
        ? math.max(0.0, 1.0 - (now - _lastPointMs) / 1200.0)
        : 0.0;
    return Stack(
      fit: StackFit.loose,
      children: [
        // SCORE text when a point is scored (fades after 1.2 s).
        if (fade > 0)
          Text(
            '${_game.homeScore}–${_game.awayScore}',
            style: _label.copyWith(color: _mutedColor.withValues(alpha: fade)),
          ),
        if (_charging) _bar('CHARGE', _chargeMs / 1000),
        if (_aimActive) _aimChip(),
      ],
    );
  }

  Widget _aimChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: C.blue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: C.blue, width: 1),
      ),
      child: Text('AIM', style: _label.copyWith(color: C.blue)),
    );
  }

  /// A label + thin bar (CHARGE fill / AIM power), anchored in the center.
  Widget _bar(String label, double fraction) {
    final bar = SizedBox(
      width: 84,
      height: 3,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Container(color: C.line),
          Container(width: 84 * fraction.clamp(0, 1), color: C.blue),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: _label.copyWith(color: _fgColor)),
        const SizedBox(height: 4),
        bar,
      ],
    );
  }
}

/// Draws the 3D scene with the software rasterizer: submits all carver
/// triangles (plus faint shadows), then `render(canvas, size)`.
class _TtScenePainter extends CustomPainter {
  const _TtScenePainter(this.state);

  final _TableTennisScreenState state;

  @override
  void paint(Canvas canvas, Size size) {
    final renderer = state._renderer;
    renderer.reset();
    // Painters' algorithm via the depth sort in TtRenderer.render.
    for (final f in state._tableFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    for (final f in state._netFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    for (final f in state._racketFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    for (final f in state._ballFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    for (final f in state._crowdFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    for (final f in state._shadowFaces) {
      renderer.submitTri(f.a, f.b, f.c, f.color);
    }
    renderer.camera = TtCamera(
      eye: state._cam,
      target: state._game.ball?.pos ?? TtCamera.defaultTarget,
      up: Vec3(0, 0, 1),
    );
    renderer.render(canvas, size);
  }

  @override
  bool shouldRepaint(_TtScenePainter old) => true;
}
