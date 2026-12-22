/// The adaptive engine: one mastery state, three projections.
///
/// The research is unambiguous that difficulty, age and time are not three
/// separate systems. They are three views of the same learner state:
///
///   * BKT answers "does this student know it?" — a probability, not a badge.
///   * The rung answers "what should we ask next?" — complexity rises one
///     element at a time (recognise → recall → apply → transfer → diagnose →
///     design), never by adding more words.
///   * FSRS answers "when should we ask again?" — a due date, capped at the
///     end of the school term so a review never lands in the holiday.
///
/// This file is deliberately pure Dart: no Flutter, no network, no clock
/// except the one passed in. That makes the rules testable on a laptop and
/// identical on a Redmi 13C. The server is expected to run the same rules in
/// Postgres; this is the client-side mirror used for instant feedback and
/// for the offline path.
///
/// Sources: research/r2-06-adaptive-learning-age-design.md (Corbett &
/// Anderson 1994; Pelánek 2016; FSRS; Wilson et al. 2019; Sweller et al.
/// 2019).
library;

/// Who the content is for. Age is a prior, never a gate: a 10-year-old
/// reading at B1 gets B1 text, and a struggling 15-year-old is never shown
/// "baby" content.
enum AgeBand { kid, teen, senior, adult }

/// The concrete settings for one age band.
///
/// These are the numbers the content generator and the UI both read. Keeping
/// them in one object means a mentor can override a club without the lesson
/// screen inventing its own rules.
class BandConfig {
  const BandConfig({
    required this.band,
    required this.label,
    required this.minAge,
    required this.maxAge,
    required this.sessionMinutes,
    required this.itemsPerConcept,
    required this.targetSuccess,
    required this.correctToAdvance,
    required this.startRung,
    required this.maxRung,
    required this.maxSentenceWords,
    required this.newWordsPerHundred,
    required this.readAloudByDefault,
    required this.cefr,
  });

  final AgeBand band;
  final String label;
  final int minAge;
  final int maxAge;

  /// A session should end while the student still has attention left.
  final int sessionMinutes;

  /// How many items a concept gets in one sitting.
  final int itemsPerConcept;

  /// The desirable-difficulty target. 0.85 for a 10-year-old (build the
  /// schema without floundering), 0.70 for an adult (effortful but solvable).
  final double targetSuccess;

  /// Correct answers in a row before the rung rises. Four for the youngest,
  /// because one lucky guess should not move a child up a level.
  final int correctToAdvance;

  /// Where a band enters the ladder and how high it can go.
  final int startRung;
  final int maxRung;

  /// Text contract, enforced by the linter before publish.
  final int maxSentenceWords;
  final int newWordsPerHundred;
  final bool readAloudByDefault;

  /// CEFR reference for the generated text.
  final String cefr;

  static const kid = BandConfig(
    band: AgeBand.kid,
    label: 'Ages 10–12',
    minAge: 10,
    maxAge: 12,
    sessionMinutes: 12,
    itemsPerConcept: 4,
    targetSuccess: 0.85,
    correctToAdvance: 4,
    startRung: 0,
    maxRung: 3,
    maxSentenceWords: 12,
    newWordsPerHundred: 3,
    readAloudByDefault: true,
    cefr: 'A2',
  );

  static const teen = BandConfig(
    band: AgeBand.teen,
    label: 'Ages 13–15',
    minAge: 13,
    maxAge: 15,
    sessionMinutes: 20,
    itemsPerConcept: 6,
    targetSuccess: 0.80,
    correctToAdvance: 3,
    startRung: 1,
    maxRung: 4,
    maxSentenceWords: 18,
    newWordsPerHundred: 5,
    readAloudByDefault: false,
    cefr: 'B1',
  );

  static const senior = BandConfig(
    band: AgeBand.senior,
    label: 'Ages 16–18',
    minAge: 16,
    maxAge: 18,
    sessionMinutes: 30,
    itemsPerConcept: 8,
    targetSuccess: 0.75,
    correctToAdvance: 3,
    startRung: 2,
    maxRung: 5,
    maxSentenceWords: 22,
    newWordsPerHundred: 6,
    readAloudByDefault: false,
    cefr: 'B2',
  );

  static const adult = BandConfig(
    band: AgeBand.adult,
    label: 'Adults',
    minAge: 19,
    maxAge: 120,
    sessionMinutes: 35,
    itemsPerConcept: 10,
    targetSuccess: 0.70,
    correctToAdvance: 3,
    startRung: 3,
    maxRung: 5,
    maxSentenceWords: 25,
    newWordsPerHundred: 8,
    readAloudByDefault: false,
    cefr: 'B2/C1',
  );

  static const all = [kid, teen, senior, adult];

  static BandConfig fromAge(int age) {
    if (age <= 12) return kid;
    if (age <= 15) return teen;
    if (age <= 18) return senior;
    return adult;
  }

  static BandConfig fromName(String? name) => switch (name) {
        'kid' || '10-12' => kid,
        'teen' || '13-15' => teen,
        'senior' || '16-18' => senior,
        'adult' || '19+' => adult,
        _ => teen,
      };
}

/// The four BKT parameters. The defaults come from the band table in the
/// research; a school can tune them later without a code change.
class BktParams {
  const BktParams({
    required this.prior,
    required this.learn,
    required this.guess,
    required this.slip,
  });

  /// P(knows it before the first attempt).
  final double prior;

  /// P(learns it on this opportunity).
  final double learn;

  /// P(correct | does not know). Set by item type: 0.25 for a 3-option
  /// multiple choice, 0.05 for a constructed response.
  final double guess;

  /// P(wrong | knows it).
  final double slip;

  static const kid = BktParams(prior: 0.10, learn: 0.18, guess: 0.25, slip: 0.10);
  static const teen = BktParams(prior: 0.15, learn: 0.22, guess: 0.25, slip: 0.08);
  static const senior =
      BktParams(prior: 0.20, learn: 0.25, guess: 0.25, slip: 0.07);
  static const adult = BktParams(prior: 0.25, learn: 0.28, guess: 0.25, slip: 0.06);

  static BktParams forBand(AgeBand band) => switch (band) {
        AgeBand.kid => kid,
        AgeBand.teen => teen,
        AgeBand.senior => senior,
        AgeBand.adult => adult,
      };
}

/// What the UI and the mentor dashboard read.
///
/// [level] is a derived 0–3 value kept for the existing screens and the
/// Logbook. [probability] is the real state. Never let a streak alone set
/// mastery: it ignores item difficulty and prior knowledge.
class MasterySnapshot {
  const MasterySnapshot({
    required this.probability,
    required this.level,
    required this.attempts,
    required this.correct,
    required this.streak,
    required this.rung,
    required this.wrongInARow,
    required this.needsHelp,
    required this.shouldReTeach,
    this.dueAt,
  });

  final double probability;

  /// 0 New, 1 Learning, 2 Practising, 3 Mastered.
  final int level;
  final int attempts;
  final int correct;
  final int streak;

  /// 0 recognise, 1 recall, 2 apply, 3 transfer, 4 diagnose, 5 design.
  final int rung;
  final int wrongInARow;
  final bool needsHelp;
  final bool shouldReTeach;
  final DateTime? dueAt;

  static const fresh = MasterySnapshot(
    probability: 0,
    level: 0,
    attempts: 0,
    correct: 0,
    streak: 0,
    rung: 0,
    wrongInARow: 0,
    needsHelp: false,
    shouldReTeach: false,
  );

  static MasterySnapshot initial(BandConfig band) => MasterySnapshot(
        probability: 0,
        level: 0,
        attempts: 0,
        correct: 0,
        streak: 0,
        rung: band.startRung,
        wrongInARow: 0,
        needsHelp: false,
        shouldReTeach: false,
      );

  String get label => const ['New', 'Learning', 'Practising', 'Mastered']
      [level.clamp(0, 3)];

  /// A short sentence a mentor can act on, not a statistic.
  String get mentorHint {
    if (shouldReTeach) {
      return 'Switch the explanation: try a diagram or a story, not more text.';
    }
    if (needsHelp) return 'Stuck twice — send a 30-second voice note.';
    if (level >= 3) return 'Mastered. Give a transfer task in a new context.';
    if (wrongInARow > 0) return 'One wrong. Hold the rung and show a worked example.';
    return 'On track. Keep the next item one step harder.';
  }

  MasterySnapshot copyWith({
    double? probability,
    int? level,
    int? attempts,
    int? correct,
    int? streak,
    int? rung,
    int? wrongInARow,
    bool? needsHelp,
    bool? shouldReTeach,
    DateTime? dueAt,
  }) =>
      MasterySnapshot(
        probability: probability ?? this.probability,
        level: level ?? this.level,
        attempts: attempts ?? this.attempts,
        correct: correct ?? this.correct,
        streak: streak ?? this.streak,
        rung: rung ?? this.rung,
        wrongInARow: wrongInARow ?? this.wrongInARow,
        needsHelp: needsHelp ?? this.needsHelp,
        shouldReTeach: shouldReTeach ?? this.shouldReTeach,
        dueAt: dueAt ?? this.dueAt,
      );
}

/// Pure functions. Every one takes the prior state and returns the next.
class MasteryEngine {
  const MasteryEngine._();

  /// A const handle so callers can write `MasteryEngine.instance.observe`.
  static const instance = MasteryEngine._();

  /// One observation through BKT, then the rung and the review date.
  ///
  /// [itemType] changes the guess rate: a 3-option MCQ is guessable, a
  /// constructed response is not. [hintLevel] 0 = none, 1 = conceptual,
  /// 2 = procedural, 3 = bottom-out. A bottom-out hint means the item does
  /// not count toward mastery.
  static MasterySnapshot observe({
    required MasterySnapshot prior,
    required bool correct,
    required BandConfig band,
    BktParams? params,
    String itemType = 'mcq3',
    int hintLevel = 0,
    DateTime? now,
    Duration? termHorizon,
  }) {
    final p = params ?? BktParams.forBand(band.band);
    final guess = _guessFor(itemType, p.guess);
    final before = prior.probability <= 0 ? p.prior : prior.probability;
    final countsForMastery = hintLevel < 3;

    // A bottom-out hint is a supported answer, not evidence the student can
    // do it alone. It is logged (attempts + 1) but it must not move the
    // probability, the level or the rung. This is the assistance dilemma:
    // help that removes the thinking also removes the learning signal.
    if (!countsForMastery) {
      return prior.copyWith(attempts: prior.attempts + 1);
    }

    // BKT evidence step.
    final observed = correct
        ? (before * (1 - p.slip)) /
            ((before * (1 - p.slip)) + ((1 - before) * guess))
        : (before * p.slip) /
            ((before * p.slip) + ((1 - before) * (1 - guess)));

    // Learning opportunity. A wrong answer is a weaker opportunity than a
    // right one, so the learn rate is damped: a child who guesses wrong must
    // never watch their mastery bar go UP. (Standard BKT applies T after
    // every opportunity; in a child-facing UI that reads as a bug.)
    final learn = correct ? p.learn : p.learn * 0.25;
    var probability = observed + (1 - observed) * learn;
    probability = probability.clamp(0.0, 0.99).toDouble();

    final attempts = prior.attempts + 1;
    final correctCount = prior.correct + (correct ? 1 : 0);
    final streak = correct ? prior.streak + 1 : 0;
    final wrongInARow = correct ? 0 : prior.wrongInARow + 1;

    // The rung moves on a run of correct answers at a high enough
    // probability, and steps down after two wrong in a row. Complexity is
    // added one element at a time, never by adding more words.
    var rung = prior.rung;
    if (correct &&
        countsForMastery &&
        streak >= band.correctToAdvance &&
        probability >= 0.80 &&
        rung < band.maxRung) {
      rung += 1;
    } else if (wrongInARow >= 2 && rung > 0) {
      rung -= 1;
    }

    final level = _levelFor(
      probability: probability,
      streak: streak,
      attempts: attempts,
      correct: correctCount,
      rung: rung,
      band: band,
    );

    final shouldReTeach = wrongInARow >= 3;
    final needsHelp = wrongInARow >= 2;

    // A concept is "mastered" only with p >= 0.85, at least 3 correct, and
    // no bottom-out hint. Otherwise the level can rise but the review date
    // stays close.
    final dueAt = _nextReview(
      now: now ?? DateTime.now(),
      probability: probability,
      level: level,
      band: band,
      termHorizon: termHorizon,
    );

    return MasterySnapshot(
      probability: probability,
      level: level,
      attempts: attempts,
      correct: correctCount,
      streak: streak,
      rung: rung,
      wrongInARow: wrongInARow,
      needsHelp: needsHelp,
      shouldReTeach: shouldReTeach,
      dueAt: dueAt,
    );
  }

  /// The review date. FSRS models stability, difficulty and retrievability;
  /// at Clubes scale the defaults are fine, and the term horizon matters
  /// more than the last decimal. A 10-year-old gets a short, light schedule.
  static DateTime _nextReview({
    required DateTime now,
    required double probability,
    required int level,
    required BandConfig band,
    Duration? termHorizon,
  }) {
    final baseDays = switch (band.band) {
      AgeBand.kid => 2.0,
      AgeBand.teen => 3.0,
      AgeBand.senior => 5.0,
      AgeBand.adult => 7.0,
    };

    // Low confidence comes back tomorrow; mastery stretches out.
    final factor = switch (level) {
      0 => 0.5,
      1 => 1.0,
      2 => 2.0,
      _ => 3.5,
    };
    var days = (baseDays * factor * (0.6 + probability)).clamp(1.0, 30.0);

    if (termHorizon != null) {
      final horizon = termHorizon.inHours / 24.0;
      if (horizon < 1) return now.add(const Duration(hours: 12));
      if (days > horizon) days = horizon;
    }
    return now.add(Duration(minutes: (days * 24 * 60).round()));
  }

  static int _levelFor({
    required double probability,
    required int streak,
    required int attempts,
    required int correct,
    required int rung,
    required BandConfig band,
  }) {
    if (probability >= 0.85 && correct >= 3 && streak >= 2) return 3;
    if (probability >= 0.70 && attempts >= 2) return 2;
    if (attempts > 0 && (probability >= 0.40 || correct >= 1)) return 1;
    return 0;
  }

  /// A 3-option MCQ has a 1-in-3 guess floor. A numeric or constructed
  /// response does not. Passing the wrong guess rate is how a quiz engine
  /// accidentally believes a lucky child.
  static double _guessFor(String itemType, double fallback) => switch (itemType) {
        'mcq3' => 0.25,
        'mcq4' => 0.20,
        'truefalse' => 0.50,
        'numeric' || 'short' || 'order' || 'spot_bug' => 0.05,
        _ => fallback,
      };

  /// The "stuck twice" rule from the brief, plus the slower patterns the
  /// research found. One mentor card per student per day, with evidence.
  static bool shouldEscalate(MasterySnapshot s) =>
      s.wrongInARow >= 2 ||
      s.probability < 0.35 && s.attempts >= 8 ||
      s.shouldReTeach;

  /// The next rung's label, for the student-facing "next step" card.
  static const rungLabels = [
    'Recognise',
    'Recall',
    'Apply',
    'Transfer',
    'Diagnose',
    'Design',
  ];

  static String rungLabel(int rung) =>
      rungLabels[rung.clamp(0, rungLabels.length - 1)];
}
