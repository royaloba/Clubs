import 'package:clubes/models/models.dart';
import 'package:clubes/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppState seededState() {
    final state = AppState(testMode: true);
    state.upsertSubmission(
      Submission(
        id: 's_1',
        clubId: 'c_physics',
        clubTitle: 'Physics & Circuits Lab',
        studentName: 'Ada Okoro',
        assignment: "Ohm's Law Lab",
        capturedAt: DateTime(2026, 11, 25),
        confidence: 0.92,
        aiMarks: const [true, true, true, false],
        aiFeedback: 'Clear working; double-check unit label.',
      ),
    );
    return state;
  }

  group('The teacher mark is the mark of record', () {
    test('an AI draft has no mark of record', () {
      final state = seededState();
      final draft = state.submissions.firstWhere((s) => s.id == 's_1');

      expect(draft.isConfirmed, isFalse);
      expect(draft.markOfRecord, isNull);
      expect(draft.aiScore, 3);
    });

    test('confirming stores the mentor score, not the AI score', () {
      final state = seededState();
      final confirmed = state.confirmSubmission(
        id: 's_1',
        teacherMarks: const [true, true, true, false],
        teacherFeedback: 'Good working. Fix the unit.',
      );

      expect(confirmed.isConfirmed, isTrue);
      expect(confirmed.markOfRecord, 3);
      expect(confirmed.aiScore, 3);
      expect(confirmed.teacherMarks, const [true, true, true, false]);
      expect(confirmed.teacherFeedback, 'Good working. Fix the unit.');
      expect(
        state.submissions.firstWhere((s) => s.id == 's_1').isConfirmed,
        isTrue,
      );
    });

    test('a confirmed submission leaves the pending queue', () {
      final state = seededState();
      final before = state.pendingSubmissions.length;
      state.confirmSubmission(
        id: 's_1',
        teacherMarks: const [true, true, true, true],
        teacherFeedback: 'Confirmed.',
      );
      expect(state.pendingSubmissions.length, before - 1);
      expect(state.confirmedSubmissions.any((s) => s.id == 's_1'), isTrue);
    });

    test('a confirmed parent view never exposes a draft', () {
      final state = seededState();
      final draft = state.submissions.firstWhere((s) => s.id == 's_1');
      expect(state.submissionsForClub(draft.clubId), isEmpty);

      state.confirmSubmission(
        id: draft.id,
        teacherMarks: const [true, true, true, true],
        teacherFeedback: 'Confirmed.',
      );
      expect(state.submissionsForClub(draft.clubId).single.id, draft.id);
    });
  });
}
