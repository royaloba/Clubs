import 'tt_physics.dart';

/// Lifecycle states of a table-tennis game.
enum GameState {
  /// The game is in a serve; the initial state after [TableTennisGame.reset].
  serving,

  /// The rally is in play between scored points.
  playing,

  /// A point was just scored; the serve alternates on the next point.
  pointScored,

  /// The game is over; call [TableTennisGame.onGameWon] to tally it.
  gameWon,

  /// The series is over; one side has won the series.
  matchOver,
}

/// The table-tennis game state machine (GDD §5).
class TableTennisGame {
  /// Home side score (rally-point style).
  int homeScore = 0;

  /// Away side score.
  int awayScore = 0;

  /// Games won by the home side of the series (0..2).
  int gamesHome = 0;

  /// Games won by the away side of the series (0..2).
  int gamesAway = 0;

  /// 0–1; flips every 2 points as the serve alternates.
  int pointsForServe = 0;

  /// Which side is serving.
  bool servingHome = true;

  /// Accumulated game time, in milliseconds.
  int totalTimeMs = 0;

  /// Best-of series length (default: best of 3).
  int gamesInSeries = 3;

  /// Current lifecycle state.
  GameState state = GameState.serving;

  /// The physics-side ball handle; see [TtBall].
  TtBall? ball;

  /// Touch→physics bridge: launches the ball for [delta] via
  /// `launchFromPaddle` and starts/stops the render loop.
  void applyPaddleInput(PaddleDelta delta) {
    ball = launchFromPaddle(delta);
    if (ball == null) {
      stopRenderLoop();
    } else {
      startRenderLoop();
    }
  }

  /// Scores a point for the home side when [home] is true, else the away
  /// side. Wins the game when the side is ≥2 points ahead at ≥21 (deuce:
  /// continues while `score >= 21 && score - other >= 2`).
  void onPoint(bool home) {
    if (home) {
      homeScore++;
    } else {
      awayScore++;
    }
    final myScore = home ? homeScore : awayScore;
    final otherScore = home ? awayScore : homeScore;
    if (myScore >= 21 && myScore - otherScore >= 2) {
      state = GameState.gameWon;
    } else {
      // The first scored point of the game marks pointScored; later ones
      // mean the rally is playing.
      state =
          state == GameState.serving ? GameState.pointScored : GameState.playing;
      // Serve alternates every 2 points: flip when the total crosses a
      // multiple of 2.
      final total = homeScore + awayScore;
      if (total > 0 && total % 2 == 0) {
        pointsForServe = 1 - pointsForServe;
        servingHome = !servingHome;
      }
    }
  }

  /// Tallies the game for the winning side: increments `gamesHome`/
  /// `gamesAway`, resets the scores, and sets [state] to
  /// [GameState.matchOver] when the series is won.
  void onGameWon(bool home) {
    if (home) {
      gamesHome++;
    } else {
      gamesAway++;
    }
    homeScore = 0;
    awayScore = 0;
    pointsForServe = 0;
    state = matchOver ? GameState.matchOver : GameState.serving;
  }

  /// True when one side has won the series (2 of 3 by default).
  bool get matchOver => gamesHome == 2 || gamesAway == 2;

  /// Restores a fresh game: zeroes the progress fields and returns to
  /// [GameState.serving].
  void reset() {
    homeScore = 0;
    awayScore = 0;
    gamesHome = 0;
    gamesAway = 0;
    pointsForServe = 0;
    servingHome = true;
    totalTimeMs = 0;
    state = GameState.serving;
  }

  /// Serializes the game state for tests and resumable state.
  Map<String, dynamic> toJson() => {
        'homeScore': homeScore,
        'awayScore': awayScore,
        'gamesHome': gamesHome,
        'gamesAway': gamesAway,
        'pointsForServe': pointsForServe,
        'servingHome': servingHome,
        'totalTimeMs': totalTimeMs,
        'gamesInSeries': gamesInSeries,
        'state': state.name,
      };

  /// Restores a game from [json] produced by [toJson].
  static TableTennisGame fromJson(Map<String, dynamic> json) =>
      TableTennisGame()
        ..homeScore = json['homeScore'] as int
        ..awayScore = json['awayScore'] as int
        ..gamesHome = json['gamesHome'] as int
        ..gamesAway = json['gamesAway'] as int
        ..pointsForServe = json['pointsForServe'] as int
        ..servingHome = json['servingHome'] as bool
        ..totalTimeMs = json['totalTimeMs'] as int
        ..gamesInSeries = json['gamesInSeries'] as int
        ..state = GameState.values.firstWhere(
              (s) => s.name == json['state'],
              orElse: () => GameState.serving,
            );

  /// Adds [dtMs] to [totalTimeMs].
  void tick(int dtMs) => totalTimeMs += dtMs;
}
