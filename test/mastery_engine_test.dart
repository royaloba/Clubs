import 'package:clubes/services/mastery_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 10, 22, 9);

  group('Age bands', () {
    test('age maps to the four bands at the right boundaries', () {
      expect(BandConfig.fromAge(10).band, AgeBand.kid);
      expect(BandConfig.fromAge(12).band, AgeBand.kid);
      expect(BandConfig.fromAge(13).band, AgeBand.teen);
      expect(BandConfig.fromAge(15).band, AgeBand.teen);
      expect(BandConfig.fromAge(16).band, AgeBand.senior);
      expect(BandConfig.fromAge(18).band, AgeBand.senior);
      expect(BandConfig.fromAge(19).band, AgeBand.adult);
      expect(BandConfig.fromAge(40).band, AgeBand.adult);
    });

    test('the youngest band gets the shortest session and the most support', () {
      expect(BandConfig.kid.sessionMinutes, lessThan(BandConfig.adult.sessionMinutes));
      expect(BandConfig.kid.correctToAdvance,
          greaterThanOrEqualTo(BandConfig.adult.correctToAdvance));
      expect(BandConfig.kid.maxRung, lessThan(BandConfig.adult.maxRung));
      expect(BandConfig.kid.readAloudByDefault, isTrue);
      expect(BandConfig.kid.targetSuccess, greaterThan(BandConfig.adult.targetSuccess));
    });

    test('a band parses from the profile name without throwing', () {
      expect(BandConfig.fromName('kid').band, AgeBand.kid);
      expect(BandConfig.fromName('nonsense').band, AgeBand.teen);
    });
  });

  group('BKT', () {
    test('a correct answer raises the probability above the prior', () {
      final before = MasterySnapshot.initial(BandConfig.kid);
      final after = MasteryEngine.observe(
        prior: before,
        correct: true,
        band: BandConfig.kid,
        now: now,
      );
      expect(after.probability, greaterThan(0.25));
      expect(after.attempts, 1);
      expect(after.correct, 1);
      expect(after.streak, 1);
    });

    test('a wrong answer never raises the probability above the prior', () {
      final before = MasterySnapshot.initial(BandConfig.kid);
      final after = MasteryEngine.observe(
        prior: before,
        correct: false,
        band: BandConfig.kid,
        now: now,
      );
      expect(after.probability, lessThan(BktParams.kid.prior));
      expect(after.wrongInARow, 1);
      expect(after.streak, 0);
    });

    test('a lucky 3-option guess counts less than a constructed response', () {
      final before = MasterySnapshot.initial(BandConfig.teen);
      final guessed = MasteryEngine.observe(
        prior: before,
        correct: true,
        band: BandConfig.teen,
        itemType: 'mcq3',
        now: now,
      );
      final constructed = MasteryEngine.observe(
        prior: before,
        correct: true,
        band: BandConfig.teen,
        itemType: 'numeric',
        now: now,
      );
      expect(constructed.probability, greaterThan(guessed.probability));
    });

    test('a bottom-out hint does not count toward mastery', () {
      final before = MasterySnapshot.initial(BandConfig.kid);
      final after = MasteryEngine.observe(
        prior: before,
        correct: true,
        band: BandConfig.kid,
        hintLevel: 3,
        now: now,
      );
      expect(after.correct, 0);
      expect(after.streak, 0);
      expect(after.level, 0);
    });
  });

  group('The difficulty ladder', () {
    test('four correct in a row move a 10-year-old up one rung', () {
      var s = MasterySnapshot.initial(BandConfig.kid);
      for (var i = 0; i < 4; i++) {
        s = MasteryEngine.observe(
          prior: s,
          correct: true,
          band: BandConfig.kid,
          itemType: 'mcq3',
          now: now,
        );
      }
      expect(s.rung, 1);
      expect(s.streak, 4);
      expect(s.level, greaterThanOrEqualTo(1));
    });

    test('an adult advances after three correct, not four', () {
      var s = MasterySnapshot.initial(BandConfig.adult);
      for (var i = 0; i < 3; i++) {
        s = MasteryEngine.observe(
          prior: s,
          correct: true,
          band: BandConfig.adult,
          itemType: 'numeric',
          now: now,
        );
      }
      expect(s.rung, greaterThan(BandConfig.adult.startRung));
    });

    test('two wrong in a row step the rung back down and flag help', () {
      var s = MasterySnapshot.initial(BandConfig.teen).copyWith(rung: 2);
      s = MasteryEngine.observe(
        prior: s,
        correct: false,
        band: BandConfig.teen,
        now: now,
      );
      expect(s.rung, 2);
      expect(s.needsHelp, isFalse);
      s = MasteryEngine.observe(
        prior: s,
        correct: false,
        band: BandConfig.teen,
        now: now,
      );
      expect(s.rung, 1);
      expect(s.needsHelp, isTrue);
      expect(MasteryEngine.shouldEscalate(s), isTrue);
    });

    test('three wrong in a row ask the mentor to switch representation', () {
      var s = MasterySnapshot.initial(BandConfig.teen).copyWith(rung: 1);
      for (var i = 0; i < 3; i++) {
        s = MasteryEngine.observe(
          prior: s,
          correct: false,
          band: BandConfig.teen,
          now: now,
        );
      }
      expect(s.shouldReTeach, isTrue);
      expect(s.mentorHint, contains('diagram'));
    });

    test('the rung never goes below zero or above the band ceiling', () {
      var s = MasterySnapshot.initial(BandConfig.kid);
      for (var i = 0; i < 6; i++) {
        s = MasteryEngine.observe(
          prior: s,
          correct: false,
          band: BandConfig.kid,
          now: now,
        );
      }
      expect(s.rung, 0);

      var up = MasterySnapshot.initial(BandConfig.adult).copyWith(rung: 5);
      up = MasteryEngine.observe(
        prior: up,
        correct: true,
        band: BandConfig.adult,
        now: now,
      );
      expect(up.rung, 5);
    });
  });

  group('Review scheduling', () {
    test('a low-confidence concept comes back sooner than a mastered one', () {
      final weak = MasteryEngine.observe(
        prior: MasterySnapshot.initial(BandConfig.teen),
        correct: false,
        band: BandConfig.teen,
        now: now,
      );
      final strong = MasteryEngine.observe(
        prior: MasterySnapshot.initial(BandConfig.teen).copyWith(
          probability: 0.9,
          correct: 4,
          streak: 4,
          level: 2,
          attempts: 4,
        ),
        correct: true,
        band: BandConfig.teen,
        now: now,
      );
      expect(weak.dueAt!.isBefore(strong.dueAt!), isTrue);
    });

    test('a review never lands beyond the end of term', () {
      final s = MasteryEngine.observe(
        prior: MasterySnapshot.initial(BandConfig.adult).copyWith(
          probability: 0.9,
          correct: 5,
          streak: 5,
          level: 3,
          attempts: 5,
        ),
        correct: true,
        band: BandConfig.adult,
        now: now,
        termHorizon: const Duration(days: 5),
      );
      expect(s.dueAt!.difference(now).inDays, lessThanOrEqualTo(5));
    });
  });

  group('Mastery labels', () {
    test('the derived level is always one of the four UI labels', () {
      for (var i = 0; i <= 10; i++) {
        final s = MasterySnapshot.initial(BandConfig.teen)
            .copyWith(level: i, probability: i / 10);
        expect(['New', 'Learning', 'Practising', 'Mastered'], contains(s.label));
      }
    });

    test('rung labels read as a ladder, not jargon', () {
      expect(MasteryEngine.rungLabel(0), 'Recognise');
      expect(MasteryEngine.rungLabel(5), 'Design');
      expect(MasteryEngine.rungLabel(99), 'Design');
    });
  });
}

