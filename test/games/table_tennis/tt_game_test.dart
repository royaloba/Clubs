import 'package:clubes/games/table_tennis/tt_game.dart';
import 'package:clubes/games/table_tennis/tt_physics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TableTennisGame serve alternation', () {
    test('serve flips every 2 points', () {
      final game = TableTennisGame();
      expect(game.servingHome, isTrue);
      expect(game.pointsForServe, 0);
      game.onPoint(true); // total 1: no flip yet
      expect(game.servingHome, isTrue);
      expect(game.pointsForServe, 0);
      game.onPoint(false); // total 2: flip
      expect(game.servingHome, isFalse);
      expect(game.pointsForServe, 1);
      game.onPoint(true); // total 3: no flip yet
      expect(game.servingHome, isFalse);
      game.onPoint(false); // total 4: flip
      expect(game.servingHome, isTrue);
      expect(game.pointsForServe, 0);
    });
  });

  group('TableTennisGame scoring', () {
    test('wins at 21 when ahead by 2 (21–19)', () {
      final game = TableTennisGame();
      for (var i = 0; i < 19; i++) {
        game.onPoint(false);
      }
      for (var i = 0; i < 21; i++) {
        game.onPoint(true);
      }
      expect(game.homeScore, 21);
      expect(game.awayScore, 19);
      expect(game.state, GameState.gameWon);
    });

    test('deuce: continues past 20 while not +2', () {
      final game = TableTennisGame();
      for (var i = 0; i < 20; i++) {
        game.onPoint(true);
      }
      for (var i = 0; i < 20; i++) {
        game.onPoint(false);
      }
      expect(game.homeScore, 20);
      expect(game.awayScore, 20);
      expect(game.state, isNot(GameState.gameWon));
      game.onPoint(true); // 21–20
      expect(game.state, isNot(GameState.gameWon));
      game.onPoint(false); // 21–21
      expect(game.state, isNot(GameState.gameWon));
      game.onPoint(true); // 22–21
      expect(game.state, isNot(GameState.gameWon));
      game.onPoint(true); // 23–21
      expect(game.state, GameState.gameWon);
      expect(game.homeScore, 23);
    });
  });

  group('TableTennisGame series', () {
    test('match over when a side wins 2 of the series', () {
      final game = TableTennisGame();
      expect(game.gamesInSeries, 3);
      expect(game.matchOver, isFalse);
      game.onGameWon(true);
      expect(game.gamesHome, 1);
      expect(game.matchOver, isFalse);
      expect(game.state, GameState.serving);
      game.onGameWon(false);
      expect(game.gamesAway, 1);
      expect(game.matchOver, isFalse);
      game.onGameWon(true);
      expect(game.gamesHome, 2);
      expect(game.matchOver, isTrue);
      expect(game.state, GameState.matchOver);
      expect(game.homeScore, 0);
      expect(game.awayScore, 0);
    });
  });

  group('TableTennisGame reset and serialization', () {
    test('reset restores zeros', () {
      final game = TableTennisGame()
        ..homeScore = 3
        ..awayScore = 2
        ..gamesHome = 1
        ..gamesAway = 0
        ..pointsForServe = 1
        ..servingHome = false
        ..totalTimeMs = 987
        ..state = GameState.pointScored;
      game.reset();
      expect(game.homeScore, 0);
      expect(game.awayScore, 0);
      expect(game.gamesHome, 0);
      expect(game.gamesAway, 0);
      expect(game.pointsForServe, 0);
      expect(game.servingHome, isTrue);
      expect(game.totalTimeMs, 0);
      expect(game.state, GameState.serving);
    });

    test('toJson/fromJson round-trip restores the state', () {
      final game = TableTennisGame()
        ..homeScore = 9
        ..awayScore = 4
        ..gamesHome = 2
        ..gamesAway = 1
        ..pointsForServe = 1
        ..servingHome = false
        ..totalTimeMs = 4321
        ..gamesInSeries = 5
        ..state = GameState.playing;
      final restored = TableTennisGame.fromJson(game.toJson());
      expect(restored.homeScore, 9);
      expect(restored.awayScore, 4);
      expect(restored.gamesHome, 2);
      expect(restored.gamesAway, 1);
      expect(restored.pointsForServe, 1);
      expect(restored.servingHome, isFalse);
      expect(restored.totalTimeMs, 4321);
      expect(restored.gamesInSeries, 5);
      expect(restored.state, GameState.playing);
    });
  });

  group('TableTennisGame touch bridge', () {
    test('applyPaddleInput launches a ball and runs the render loop', () {
      renderLoopRunning = false;
      final game = TableTennisGame();
      game.applyPaddleInput(
        PaddleDelta(
          offsetFromCenter: Vec2(0.1, -0.2),
          swipeDirection: Vec2(0.8, 0.1),
          power: 0.7,
        ),
      );
      expect(game.ball, isNotNull);
      expect(renderLoopRunning, isTrue);
      stopRenderLoop();
    });
  });
}
