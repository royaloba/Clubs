import 'package:clubes/services/mastery_engine.dart';
import 'package:clubes/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Assess writes through the adaptive engine', () {
    test('a correct answer updates the Mastery row and probability', () {
      final state = AppState(testMode: true);
      state.masterySnapshots['Control loops'] = MasterySnapshot.initial(state.band);
      final before = state.masteryFor('Control loops')!;
      final after = state.observeMastery(
        concept: 'Control loops',
        correct: true,
        itemType: 'mcq4',
      );

      expect(after.attempts, before.attempts + 1);
      expect(after.probability, greaterThan(before.probability));
      final row = state.mastery.firstWhere((m) => m.concept == 'Control loops');
      expect(row.accuracy, after.probability);
      expect(row.level, after.level);
    });

    test('a bottom-out hint is logged but does not move mastery', () {
      final state = AppState(testMode: true);
      state.masterySnapshots['Control loops'] = MasterySnapshot.initial(state.band);
      final before = state.masteryFor('Control loops')!;
      final after = state.observeMastery(
        concept: 'Control loops',
        correct: true,
        hintLevel: 3,
      );

      expect(after.attempts, before.attempts + 1);
      expect(after.probability, before.probability);
      expect(after.level, before.level);
      expect(after.rung, before.rung);
    });
  });
}
