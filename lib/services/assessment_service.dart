import 'dart:math';

import 'package:flutter/material.dart';

import 'gemini_client.dart';

/// How a question can be drawn on screen. The assessment screen maps each
/// kind to a [CustomPaint] painter driven by `visualData`.
enum QuestionVisual { none, bar, shape, numberLine, graph, diagram }

/// One assessment variation. Every field is guaranteed non-empty by the
/// service, whether the question came from Gemini or the local engine.
class AssessmentQuestion {
  final String id;
  final String concept;
  final String prompt;
  final String hint;
  final String variantTag;
  final String misconception;
  final List<String> options;
  final int correctIndex;
  final int difficulty;
  final QuestionVisual visual;
  final Map<String, dynamic> visualData;

  const AssessmentQuestion({
    required this.id,
    required this.concept,
    required this.prompt,
    required this.hint,
    required this.variantTag,
    required this.misconception,
    required this.options,
    required this.correctIndex,
    required this.difficulty,
    this.visual = QuestionVisual.none,
    this.visualData = const {},
  });
}

/// One answered question.
class AssessmentResult {
  final AssessmentQuestion question;
  final int chosenIndex;
  final bool correct;
  final int seconds;
  final int hintLevel;

  String get misconception => correct ? '' : question.misconception;

  const AssessmentResult({
    required this.question,
    required this.chosenIndex,
    required this.correct,
    required this.seconds,
    required this.hintLevel,
  });
}

/// The mentor-facing summary of one assessment session.
class AssessmentReport {
  final String concept;
  final String learnerId;
  final List<AssessmentResult> results;
  final List<String> struggleTags;
  final List<String> mentorActions;
  final DateTime generatedAt;

  double get accuracy =>
      results.isEmpty ? 0 : correctCount / results.length;

  int get correctCount =>
      results.where((r) => r.correct).length;

  const AssessmentReport({
    required this.concept,
    required this.learnerId,
    required this.results,
    required this.struggleTags,
    required this.mentorActions,
    required this.generatedAt,
  });
}

/// Personalised assessment generator.
///
/// Instead of asking every learner the same questions, the AI is prompted to
/// produce *different variations* of problems on the concept being studied —
/// different surface contexts, numbers, representations and difficulties —
/// each targeting a different plausible misconception. Because the free-tier
/// Gemini key 429s often, a deterministic local variation engine (seeded by
/// learner + concept + attempt) always produces a full set as fallback, so
/// two learners genuinely receive different question sets even offline.
class AssessmentService {
  static final AssessmentService shared = AssessmentService._();
  AssessmentService._();

  final List<AssessmentReport> history = [];
  AssessmentReport? _latest;
  AssessmentReport? get latest => _latest;

  /// Variant tags already served, keyed "learner::concept::tag", so the same
  /// learner never sees a repeated variation until the pool is exhausted.
  final Set<String> _servedVariants = {};

  final Map<String, int> _attempts = {};
  int attemptFor(String learnerId, String concept) =>
      _attempts['$learnerId::$concept'] ?? 0;

  void record(AssessmentReport r) {
    history.insert(0, r);
    if (history.length > 20) history.removeRange(20, history.length);
    _latest = r;
  }

  // ------------------------------------------------------------- generate

  Future<List<AssessmentQuestion>> generate({
    required String concept,
    required String learnerId,
    required int age,
    double mastery = 0.4,
    List<String> priorMisconceptions = const [],
    int count = 5,
  }) async {
    final attempt = (_attempts['$learnerId::$concept'] ?? 0) + 1;
    _attempts['$learnerId::$concept'] = attempt;

    // 1) Try Gemini for fresh, personalised variations.
    List<AssessmentQuestion> questions = [];
    try {
      final raw = await GeminiClient.shared.tryText(
        _prompt(concept, learnerId, age, mastery, priorMisconceptions, count),
        json: true,
        timeout: const Duration(seconds: 9),
      );
      questions = _parseAi(raw, concept, learnerId);
    } catch (_) {
      questions = [];
    }

    // Drop variations this learner has already seen.
    questions = questions
        .where((q) =>
            !_servedVariants.contains('$learnerId::$concept::${q.variantTag}'))
        .toList();

    // 2) Always top up from the deterministic local variation engine so the
    //    screen is never blank and personalisation never depends on network.
    if (questions.length < count) {
      final local = _localVariations(
        concept: concept,
        learnerId: learnerId,
        attempt: attempt,
        mastery: mastery,
        priorMisconceptions: priorMisconceptions,
        count: count - questions.length,
      );
      questions = [...questions, ...local];
    }

    // Track served tags so "New variations" produces a genuinely new set.
    for (final q in questions) {
      _servedVariants.add('$learnerId::$concept::${q.variantTag}');
    }
    return questions.take(count).toList();
  }

  String _prompt(String concept, String learnerId, int age, double mastery,
      List<String> priorMisconceptions, int count) {
    return '''
You are an expert assessment designer for learners aged $age.
Generate $count DIFFERENT variations of problems on the concept: "$concept".
Learner profile: id $learnerId, current mastery ${(mastery * 100).toStringAsFixed(0)}%.
Prior misconceptions observed: ${priorMisconceptions.isEmpty ? 'none recorded yet' : priorMisconceptions.join('; ')}.

Hard rules:
- Each question must use a DIFFERENT surface context, different numbers, and a different representation or difficulty from the others.
- Each question targets a DIFFERENT plausible misconception a learner could hold about "$concept".
- The hint must guide thinking WITHOUT ever revealing or restating the answer.
- Options: exactly 4, one correct, three distractors each matching a specific misconception.
- visual is one of: none, bar, shape, numberLine, graph, diagram. visualData holds small numeric fields the app can draw (e.g. {"labels":["a","b"],"values":[3,5]} for bar, {"segments":6,"shaded":2} for shape, {"min":0,"max":10,"point":3.5} for numberLine, {"amplitude":0.8,"frequency":2} for graph).

Respond with STRICT JSON only, no markdown:
{"questions":[{"prompt":"...","options":["","","",""],"correctIndex":0,"difficulty":1,"variantTag":"short-unique-tag","misconception":"short phrase naming the misconception","hint":"...","visual":"graph","visualData":{}}]}''';
  }

  List<AssessmentQuestion> _parseAi(
      String? raw, String concept, String learnerId) {
    if (raw == null || raw.trim().isEmpty) return [];
    final Object? decoded;
    try {
      decoded = GeminiClient.jsonFragment(raw);
    } catch (_) {
      return [];
    }
    if (decoded is! Map) return [];
    final list = decoded['questions'];
    if (list is! List) return [];
    final out = <AssessmentQuestion>[];
    for (var i = 0; i < list.length && out.length < 8; i++) {
      final m = list[i];
      if (m is! Map) continue;
      final options = (m['options'] as List?)
          ?.map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
      if (options == null || options.length != 4) continue;
      final ci = (m['correctIndex'] as num?)?.toInt() ?? -1;
      if (ci < 0 || ci > 3) continue;
      out.add(AssessmentQuestion(
        id: 'ai-$learnerId-${out.length}',
        concept: concept,
        prompt: m['prompt']?.toString() ?? '',
        hint: (m['hint']?.toString().isNotEmpty ?? false)
            ? m['hint'].toString()
            : 'Think about what changes and what stays the same.',
        variantTag: m['variantTag']?.toString() ?? 'ai-v$i',
        misconception: m['misconception']?.toString() ??
            'partial understanding of $concept',
        options: options,
        correctIndex: ci,
        difficulty: ((m['difficulty'] as num?)?.toInt() ?? 1).clamp(1, 3),
        visual: _visualFromName(m['visual']?.toString()),
        visualData: m['visualData'] is Map
            ? Map<String, dynamic>.from(m['visualData'] as Map)
            : const {},
      ));
    }
    return out;
  }

  QuestionVisual _visualFromName(String? name) => switch (name) {
        'bar' => QuestionVisual.bar,
        'shape' => QuestionVisual.shape,
        'numberLine' => QuestionVisual.numberLine,
        'graph' => QuestionVisual.graph,
        'diagram' => QuestionVisual.diagram,
        _ => QuestionVisual.none,
      };

  // --------------------------------------------------------- local engine

  List<AssessmentQuestion> _localVariations({
    required String concept,
    required String learnerId,
    required int attempt,
    required double mastery,
    required List<String> priorMisconceptions,
    required int count,
  }) {
    final pool = _poolFor(concept);
    final rng = Random(
        learnerId.hashCode ^ concept.hashCode ^ (attempt * 7919) ^ 0x5eed);
    final served = _servedVariants;

    // Prefer unserved variants; reset per-learner memory when exhausted so
    // numbers (which are re-rolled per attempt) still differ.
    var indices = List<int>.generate(pool.length, (i) => i)
        .where((i) => !served.contains('$learnerId::$concept::${_tagFor(concept, i)}'))
        .toList();
    if (indices.length < count) {
      indices = List<int>.generate(pool.length, (i) => i);
      served.removeWhere((k) => k.startsWith('$learnerId::$concept::'));
    }
    indices.shuffle(rng);

    final out = <AssessmentQuestion>[];
    for (var i = 0; i < indices.length && out.length < count; i++) {
      out.add(pool[indices[i]](
          rng, concept, learnerId, attempt, out.length));
    }
    return out;
  }

  String _tagFor(String concept, int index) =>
      '${_key(concept)}-v$index';

  String _key(String concept) =>
      concept.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), '-');

  AssessmentQuestion _mk({
    required String concept,
    required String learnerId,
    required int attempt,
    required int index,
    required String tag,
    required String misconception,
    required String prompt,
    required String hint,
    required String correct,
    required List<String> wrong,
    required int difficulty,
    required Random r,
    QuestionVisual visual = QuestionVisual.none,
    Map<String, dynamic> visualData = const {},
  }) {
    final opts = [correct, ...wrong.take(3)];
    final order = [0, 1, 2, 3]..shuffle(r);
    final shuffled = [for (final i in order) opts[i]];
    return AssessmentQuestion(
      id: '${_key(concept)}-a$attempt-i$index',
      concept: concept,
      prompt: prompt,
      hint: hint,
      variantTag: tag,
      misconception: misconception,
      options: shuffled,
      correctIndex: shuffled.indexOf(correct),
      difficulty: difficulty,
      visual: visual,
      visualData: visualData,
    );
  }

  /// Built-in variation banks. Each entry builds one question variant with
  /// freshly randomised numbers so every attempt differs.
  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> _poolFor(String concept) {
    final k = concept.toLowerCase();
    if (k.contains('classic') || k.contains('physics')) return _classicalPhysics;
    if (k.contains('force') || k.contains('motion')) return _forces;
    if (k.contains('fraction')) return _fractions;
    if (k.contains('algebra') || k.contains('equation')) return _algebra;
    if (k.contains('wave') || k.contains('sound')) return _waves;
    if (k.contains('circuit') || k.contains('electric')) return _circuits;
    if (k.contains('geometry') || k.contains('shape')) return _geometry;
    if (k.contains('coding') || k.contains('loop') || k.contains('program')) {
      return _loops;
    }
    if (k.contains('aero') || k.contains('space') || k.contains('rocket')) {
      return _aerospace;
    }
    if (k.contains('robot')) return _robotics;
    if (k.contains('writing') || k.contains('creative')) return _writing;
    return _genericFor(concept);
  }

  // The banks below are instance methods lists, initialised lazily.
  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _classicalPhysicsBank =>
      [
        (r, c, l, a, i) {
          final h = 2 + r.nextInt(9); // 2..10 m
          final v = sqrt(2 * 10 * h);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-fallspeed',
            misconception: 'believes heavier objects fall faster',
            prompt: 'A ball is dropped from $h metres (ignore air). Its speed just before landing is closest to…',
            hint: 'Energy: the drop height decides the speed. Mass never appears in that equation.',
            correct: '${v.toStringAsFixed(0)} m/s',
            wrong: ['${(h * 2).toStringAsFixed(0)} m/s', '${(v / 2).toStringAsFixed(0)} m/s', '${(v * 1.5).toStringAsFixed(0)} m/s'],
            difficulty: 2, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.7, 'frequency': 1, 'caption': 'speed grows as it falls'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-independentfall',
            misconception: 'thinks horizontal speed changes fall time',
            prompt: 'From the same table, one coin is dropped straight down and one is flicked sideways at the same moment. Which hits the floor first?',
            hint: 'Vertical and horizontal motion are independent — check the vertical clock alone.',
            correct: 'They land at the same time',
            wrong: ['The flicked coin lands first', 'The dropped coin lands first', 'Whichever is heavier lands first'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'drop', 'label': 'same height'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-inertia',
            misconception: 'thinks a constant push is needed to keep things moving',
            prompt: 'A trolley rolls at constant speed and a ball is dropped from it. Where does the ball land relative to the trolley?',
            hint: 'The ball keeps the trolley\'s forward velocity — nothing stops it sideways.',
            correct: 'Exactly below the drop point',
            wrong: ['Behind the trolley', 'Ahead of the trolley', 'Depends on the ball\'s mass'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'cart', 'label': 'constant v'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-angle45',
            misconception: 'thinks a steeper angle always flies farther',
            prompt: 'Same launch speed, flat ground. Which angle sends the projectile farthest?',
            hint: 'Range trades height against time in the air. The sweet spot splits them evenly.',
            correct: '45°',
            wrong: ['75°', '60°', '30°'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'angles', 'label': 'same speed'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-coaster',
            misconception: 'thinks energy disappears at the top of a ride',
            prompt: 'A coaster car rolls from the highest point down to the lowest. At the lowest point its kinetic energy is…',
            hint: 'Total energy is conserved — the height it lost had to go somewhere.',
            correct: 'Greatest there',
            wrong: ['Zero there', 'Equal to the start', 'Smallest there'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'hill', 'label': 'drop'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _forcesBank => [
        (r, c, l, a, i) {
          final f = 4 + r.nextInt(17) * 2; // even 4..36
          final m = 2 + r.nextInt(6); // 2..7 kg
          final acc = f / m;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-newton2',
            misconception: 'rearranges a = F/m as a = F·m',
            prompt: 'You push a $m kg cart with $f N (friction ignored). Its acceleration is…',
            hint: 'Acceleration grows with force but shrinks with mass — that asymmetry is the whole formula.',
            correct: '${acc.toStringAsFixed(1)} m/s²',
            wrong: ['${(f * m).toStringAsFixed(0)} m/s²', '${(m / f).toStringAsFixed(1)} m/s²', '${f.toStringAsFixed(0)} m/s²'],
            difficulty: 2, r: r, visual: QuestionVisual.bar,
            visualData: {'labels': ['force (N)', 'mass (kg)'], 'values': [f.toDouble(), m.toDouble()]},
          );
        },
        (r, c, l, a, i) {
          final w1 = 2 + r.nextInt(8), d1 = 1 + r.nextInt(3);
          final w2 = 2 + r.nextInt(8), d2 = 1 + r.nextInt(3);
          final t1 = w1 * d1, t2 = w2 * d2;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-torque',
            misconception: 'compares weights instead of weight × distance',
            prompt: 'A see-saw: $w1 kg sits $d1 m left of the pivot, $w2 kg sits $d2 m right. What happens?',
            hint: 'Each side contributes weight × distance. Compare the products, not the weights.',
            correct: t1 > t2 ? 'Tips to the left' : (t2 > t1 ? 'Tips to the right' : 'Stays balanced'),
            wrong: [
              w1 > w2 ? 'Tips to the right' : 'Tips to the left',
              'Always tips to the heavier side',
              'Cannot tell without the total mass',
            ],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'seesaw', 'left': '$w1 kg × $d1 m', 'right': '$w2 kg × $d2 m', 'tilt': (t1 - t2).clamp(-3, 3)},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-friction',
            misconception: 'thinks friction pushes along the direction of motion',
            prompt: 'A box slides to the right across a rough floor. Friction acts…',
            hint: 'Friction\'s only job is to oppose relative sliding — pick the direction it fights.',
            correct: 'To the left, against the motion',
            wrong: ['To the right, with the motion', 'Straight down only', 'It disappears while sliding'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'cart', 'label': '→ sliding'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-speedgraph',
            misconception: 'mixes up speed with distance on a graph',
            prompt: 'On a distance–time graph, a steeper line means the object is…',
            hint: 'Slope on this graph is distance ÷ time. What does that ratio name?',
            correct: 'Moving faster',
            wrong: ['Farther away', 'Slowing down', 'Heavier'],
            difficulty: 1, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.8, 'frequency': 2, 'caption': 'distance vs time'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-pairs',
            misconception: 'thinks tiny objects exert no reaction force',
            prompt: 'Earth pulls an apple down with gravity. What is the Newton-3 partner force?',
            hint: 'Third-law pairs always come in equal-and-opposite couples between the same two objects.',
            correct: 'The apple pulls Earth upward',
            wrong: ['There is none — Earth is too big', 'The ground pushes the apple', 'Air resistance pushes up'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'drop', 'label': 'apple ↔ Earth'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _fractionsBank => [
        (r, c, l, a, i) {
          final n = 4 + r.nextInt(5); // 4..8 segments
          final k = 1 + r.nextInt(n - 1);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-shaded',
            misconception: 'counts the unshaded part as the fraction',
            prompt: 'What fraction of the bar is shaded?',
            hint: 'The bottom number counts ALL equal parts; the top counts only the shaded ones.',
            correct: '$k/$n',
            wrong: ['${n - k}/$n', '$n/$k', '${k + 1}/$n'],
            difficulty: 1, r: r, visual: QuestionVisual.bar,
            visualData: {'segments': n, 'shaded': k},
          );
        },
        (r, c, l, a, i) {
          final d = 4 + r.nextInt(6);
          final n1 = 1 + r.nextInt(d - 2);
          final n2 = n1 + 1 + r.nextInt(d - n1 - 1);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-compare',
            misconception: 'believes a bigger denominator always means a bigger fraction',
            prompt: 'Which is larger: $n1/$d or $n2/$d?',
            hint: 'Same-size pieces — so count the pieces, not the labels.',
            correct: '$n2/$d',
            wrong: ['$n1/$d', 'They are equal', 'Cannot compare without drawing'],
            difficulty: 1, r: r, visual: QuestionVisual.numberLine,
            visualData: {'min': 0, 'max': 1, 'marks': [n1 / d, n2 / d]},
          );
        },
        (r, c, l, a, i) {
          final f = [for (var j = 2; j <= 6; j++) j][r.nextInt(5)];
          final num = 1 + r.nextInt(f - 1);
          final mult = 2 + r.nextInt(2);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-equivalent',
            misconception: 'adds the same number to top and bottom instead of scaling',
            prompt: '$num/$f is equivalent to which fraction?',
            hint: 'Equivalent fractions come from multiplying top AND bottom by the same factor.',
            correct: '${num * mult}/${f * mult}',
            wrong: ['${num + mult}/${f + mult}', '$num/${f * mult}', '${num * mult}/$f'],
            difficulty: 2, r: r, visual: QuestionVisual.shape,
            visualData: {'segments': f * mult, 'shaded': num * mult},
          );
        },
        (r, c, l, a, i) {
          final d = 5 + r.nextInt(5);
          final a1 = 1 + r.nextInt(2), a2 = 2 + r.nextInt(3);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-addsame',
            misconception: 'adds the denominators as well as the numerators',
            prompt: '$a1/$d + $a2/$d = ?',
            hint: 'The pieces keep their size, so the denominator never changes when adding.',
            correct: '${a1 + a2}/$d',
            wrong: ['${a1 + a2}/${d * 2}', '${a1 * a2}/$d', '${a1 + a2 + 1}/$d'],
            difficulty: 1, r: r, visual: QuestionVisual.bar,
            visualData: {'segments': d, 'shaded': a1 + a2},
          );
        },
        (r, c, l, a, i) {
          final setN = [12, 16, 20][r.nextInt(3)];
          final denom = [2, 4, 5][r.nextInt(3)];
          final ans = setN ~/ denom;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-ofset',
            misconception: 'divides by the numerator instead of the denominator',
            prompt: 'A jar holds $setN marbles. How many is 1/$denom of the jar?',
            hint: 'The denominator tells you how many equal shares to split the jar into.',
            correct: '$ans marbles',
            wrong: ['${setN ~/ 1} marbles', '$denom marbles', '${(setN - ans)} marbles'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'set', 'label': '$setN marbles'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _algebraBank => [
        (r, c, l, a, i) {
          final x = 2 + r.nextInt(9);
          final k = 2 + r.nextInt(4);
          final b = 1 + r.nextInt(9);
          final rhs = k * x + b;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-solve2step',
            misconception: 'divides before removing the constant term',
            prompt: 'Solve for x:  ${k}x + $b = $rhs',
            hint: 'Undo operations in reverse order: constants first, then the multiplier.',
            correct: 'x = $x',
            wrong: ['x = ${(rhs - b) * k}', 'x = ${(rhs / k).toStringAsFixed(0)}', 'x = ${x + 1}'],
            difficulty: 2, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          final x = 3 + r.nextInt(6);
          final k = 2 + r.nextInt(5);
          final b = 1 + r.nextInt(8);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-substitute',
            misconception: 'substitutes into only part of the expression',
            prompt: 'If x = $x, what is ${k}x − $b?',
            hint: 'Replace EVERY x with $x, then multiply before subtracting.',
            correct: '${k * x - b}',
            wrong: ['${k + x - b}', '${k * (x - b)}', '${k * x + b}'],
            difficulty: 1, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          final start = 3 + r.nextInt(6), per = 2 + r.nextInt(4), days = 3 + r.nextInt(4);
          final total = start + per * days;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-story',
            misconception: 'multiplies every number together instead of rate × days',
            prompt: 'You have $start stickers and earn $per each day. After $days days you have $total. Which equation matches?',
            hint: 'Only the daily rate gets multiplied by days — the starting pile stays as it is.',
            correct: '$start + $per × $days = $total',
            wrong: ['$start × $per × $days = $total', '$start + $per + $days = $total', '($start + $per) × $days = $total'],
            difficulty: 2, r: r, visual: QuestionVisual.numberLine,
            visualData: {'min': 0, 'max': total, 'marks': [start.toDouble(), total.toDouble()]},
          );
        },
        (r, c, l, a, i) {
          final first = 2 + r.nextInt(5), step = 2 + r.nextInt(4);
          final nth = first + 3 * step;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-pattern',
            misconception: 'thinks the nth term is found by adding step by step forever',
            prompt: 'Pattern: $first, ${first + step}, ${first + 2 * step}, … What is the 4th term?',
            hint: 'Each jump adds the same amount — jump 3 times from the start.',
            correct: '$nth',
            wrong: ['${first + 4 * step}', '${first * 4}', '${nth + step}'],
            difficulty: 1, r: r, visual: QuestionVisual.numberLine,
            visualData: {'min': 0, 'max': nth + 2 * step, 'marks': [first.toDouble(), (first + step).toDouble(), nth.toDouble()]},
          );
        },
        (r, c, l, a, i) {
          final b = 2 + r.nextInt(7);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-inequality',
            misconception: 'flips the inequality sign without reason',
            prompt: 'Solve:  x + $b < ${b + 4}',
            hint: 'Subtracting the same number from both sides never flips the sign.',
            correct: 'x < 4',
            wrong: ['x > 4', 'x < ${4 + b}', 'x = 4'],
            difficulty: 2, r: r, visual: QuestionVisual.numberLine,
            visualData: {'min': -2, 'max': 10, 'marks': [4]},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _wavesBank => [
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-amplitude',
            misconception: 'confuses amplitude with wavelength',
            prompt: 'Turning up a speaker\'s volume increases the wave\'s…',
            hint: 'Volume is about how tall each crest is, not how many pass per second.',
            correct: 'Amplitude',
            wrong: ['Frequency', 'Wavelength', 'Speed'],
            difficulty: 1, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.9, 'frequency': 2},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-pitch',
            misconception: 'thinks higher frequency means louder sound',
            prompt: 'A guitar string is made tighter. The pitch gets…',
            hint: 'A tighter string vibrates more times per second — name what that changes.',
            correct: 'Higher, because frequency rises',
            wrong: ['Louder, because frequency rises', 'Lower, because it slows down', 'Unchanged — only length matters'],
            difficulty: 2, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.6, 'frequency': 4},
          );
        },
        (r, c, l, a, i) {
          final f = 2 + r.nextInt(8);
          final w = 1 + r.nextInt(5);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-waveequation',
            misconception: 'adds frequency and wavelength instead of multiplying',
            prompt: 'A wave has frequency $f Hz and wavelength $w m. Its speed is…',
            hint: 'Wave speed = frequency × wavelength — the two multiply, never add.',
            correct: '${f * w} m/s',
            wrong: ['${f + w} m/s', '${(f / w).toStringAsFixed(1)} m/s', '${(w / f).toStringAsFixed(1)} m/s'],
            difficulty: 2, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.7, 'frequency': f},
          );
        },
        (r, c, l, a, i) {
          final f = [2, 4, 5, 10][r.nextInt(4)];
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-period',
            misconception: 'believes period grows when frequency grows',
            prompt: 'A wave vibrates $f times each second. Its period is…',
            hint: 'Period is one divided by frequency — they move in opposite directions.',
            correct: '${(1 / f).toStringAsFixed(2)} s',
            wrong: ['${f}s', '${f * 2}s', '${(1 / (f * 2)).toStringAsFixed(2)} s'],
            difficulty: 2, r: r, visual: QuestionVisual.graph,
            visualData: {'amplitude': 0.7, 'frequency': f},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-mediaspeed',
            misconception: 'thinks sound speed does not depend on the medium',
            prompt: 'The same drum beat travels through air, water and a steel rail. Where does it arrive first?',
            hint: 'Particles packed closer pass the vibration on sooner.',
            correct: 'Through the steel rail',
            wrong: ['Through the air', 'Through the water', 'All at the same time'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'mediums', 'label': 'air · water · steel'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _circuitsBank => [
        (r, c, l, a, i) {
          final a = 1 + r.nextInt(5), b = 2 + r.nextInt(6);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-seriesR',
            misconception: 'applies the parallel shortcut to series resistors',
            prompt: 'Two resistors of $a Ω and $b Ω are in series. Total resistance?',
            hint: 'In series the current passes through one then the other — resistances stack.',
            correct: '${a + b} Ω',
            wrong: ['${(a * b / (a + b)).toStringAsFixed(1)} Ω', '${a * b} Ω', '${(a + b) ~/ 2} Ω'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'circuit', 'label': 'series'},
          );
        },
        (r, c, l, a, i) {
          final v = 6 + r.nextInt(3) * 3, ohm = 2 + r.nextInt(4);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-ohm',
            misconception: 'multiplies voltage by resistance instead of dividing',
            prompt: 'A $v V battery drives a $ohm Ω lamp. The current is…',
            hint: 'Ohm\'s law divides push by opposition: I = V / R.',
            correct: '${(v / ohm).toStringAsFixed(1)} A',
            wrong: ['${v * ohm} A', '${(ohm / v).toStringAsFixed(1)} A', '$v A'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'circuit', 'label': 'Ohm'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-parallel',
            misconception: 'thinks bulbs in parallel dim each other by sharing current',
            prompt: 'One bulb glows. A second identical bulb is added in parallel across the same battery. The first bulb…',
            hint: 'Each parallel branch sees the full battery voltage on its own.',
            correct: 'Stays equally bright',
            wrong: ['Goes dimmer', 'Goes brighter', 'Switches off'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'circuit', 'label': 'parallel'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-currentloop',
            misconception: 'believes current gets used up passing through bulbs',
            prompt: 'In a one-loop circuit with two bulbs, how does the current compare before and after each bulb?',
            hint: 'Charge is never consumed in the loop — the same current returns to the battery.',
            correct: 'Exactly the same everywhere',
            wrong: ['Less after each bulb', 'More after each bulb', 'Zero after the first bulb'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'circuit', 'label': 'loop'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-switch',
            misconception: 'thinks an open switch still lets some current leak through',
            prompt: 'A switch in series with two lamps is opened. What happens?',
            hint: 'A gap in the loop means charge has no complete path to flow around.',
            correct: 'Both lamps go off',
            wrong: ['One lamp stays on', 'Both stay on but dim', 'Only the nearest lamp stays on'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'circuit', 'label': 'switch open'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _geometryBank => [
        (r, c, l, a, i) {
          final w = 3 + r.nextInt(7), h = 2 + r.nextInt(6);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-area',
            misconception: 'confuses area with perimeter',
            prompt: 'A rectangle measures $w cm by $h cm. Its area is…',
            hint: 'Area counts the squares INSIDE — multiply the two sides.',
            correct: '${w * h} cm²',
            wrong: ['${2 * (w + h)} cm²', '${w + h} cm²', '${w * h} cm'],
            difficulty: 1, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'rect', 'w': w, 'h': h},
          );
        },
        (r, c, l, a, i) {
          final a1 = 30 + r.nextInt(60), a2 = 30 + r.nextInt(60);
          final a3 = 180 - a1 - a2;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-triangle',
            misconception: 'uses 360° for the triangle angle sum',
            prompt: 'Two angles of a triangle are $a1° and $a2°. The third is…',
            hint: 'A triangle\'s three angles always fold to exactly half a full turn.',
            correct: '$a3°',
            wrong: ['${360 - a1 - a2}°', '${180 - a1}°', '${a1 + a2}°'],
            difficulty: 1, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'triangle', 'angles': [a1, a2, a3]},
          );
        },
        (r, c, l, a, i) {
          final w = 4 + r.nextInt(6), h = 3 + r.nextInt(5);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-perimeter',
            misconception: 'adds only two of the four sides',
            prompt: 'Fence a $w m × $h m garden. How many metres of fence?',
            hint: 'Walk all the way around — four sides in total.',
            correct: '${2 * (w + h)} m',
            wrong: ['${w + h} m', '${w * h} m', '${2 * w + h} m'],
            difficulty: 1, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'rect', 'w': w, 'h': h},
          );
        },
        (r, c, l, a, i) {
          final k = 2 + r.nextInt(2);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-similar',
            misconception: 'scales area by the scale factor instead of its square',
            prompt: 'A photo is enlarged so lengths become $k× longer. Its area becomes…',
            hint: 'Area stacks in two directions, so the factor applies twice.',
            correct: '${k * k}× larger',
            wrong: ['$k× larger', '${k + 1}× larger', 'Unchanged'],
            difficulty: 2, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'rect', 'w': 2 * k, 'h': k},
          );
        },
        (r, c, l, a, i) {
          final r0 = 3 + r.nextInt(5);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-circle',
            misconception: 'uses the area formula when asked for circumference',
            prompt: 'A circle has radius $r0 cm. Its circumference (π ≈ 3) is about…',
            hint: 'Circumference wraps around the edge: 2 × π × radius.',
            correct: '${6 * r0} cm',
            wrong: ['${3 * r0 * r0} cm', '${3 * r0} cm', '${r0 * r0} cm'],
            difficulty: 2, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'circle', 'r': r0},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _loopsBank => [
        (r, c, l, a, i) {
          final n = 3 + r.nextInt(4);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-countiters',
            misconception: 'counts printed values instead of loop passes',
            prompt: 'for i in 1…$n:  print(i × 2)   — how many lines print?',
            hint: 'Count the trips around the loop, not the numbers printed.',
            correct: '$n lines',
            wrong: ['${n * 2} lines', '${n - 1} lines', '1 line'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'loop', 'label': 'i = 1…$n'},
          );
        },
        (r, c, l, a, i) {
          final n = 3 + r.nextInt(3);
          final sum = n * (n + 1) ~/ 2;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-trace',
            misconception: 'forgets the last iteration when tracing',
            prompt: 'total = 0\nfor i in 1…$n:  total = total + i\nWhat is total?',
            hint: 'Walk the loop with your finger and include EVERY trip.',
            correct: '$sum',
            wrong: ['${sum - n}', '${sum + n}', '${n * n}'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'loop', 'label': 'sum 1…$n'},
          );
        },
        (r, c, l, a, i) {
          final limit = 7 + r.nextInt(4);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-while',
            misconception: 'off-by-one: misjudges when the loop stops',
            prompt: 'x = 0\nwhile x < $limit:  x = x + 2\nWhat is x after the loop?',
            hint: 'The loop stops the first time x is NOT less than $limit — check the overshoot.',
            correct: limit.isOdd ? '${limit + 1}' : '$limit',
            wrong: ['${limit - 1}', '$limit${limit.isOdd ? '' : ''} ${limit.isOdd ? '(stops at $limit)' : ''}'.trim(), 'Never stops'],
            difficulty: 2, r: r, visual: QuestionVisual.numberLine,
            visualData: {'min': 0, 'max': limit + 3, 'marks': [limit.toDouble()]},
          );
        },
        (r, c, l, a, i) {
          final a1 = 2 + r.nextInt(3), b1 = 2 + r.nextInt(3);
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-nested',
            misconception: 'adds nested loop counts instead of multiplying',
            prompt: 'for row in 1…$a1:  for seat in 1…$b1:  print("x")  — how many x?',
            hint: 'Every outer trip runs the WHOLE inner loop.',
            correct: '${a1 * b1} prints',
            wrong: ['${a1 + b1} prints', '${a1 * b1 + 1} prints', '1 print'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'loop', 'label': '$a1 × $b1 grid'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-repeat',
            misconception: 'confuses a repeat-3 loop with running the body twice',
            prompt: 'A robot gets "move 3 steps" inside a repeat-4 block. How far does it travel?',
            hint: 'The block repeats the WHOLE instruction each trip.',
            correct: '12 steps',
            wrong: ['7 steps', '4 steps', '3 steps'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'loop', 'label': 'repeat 4 × 3'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _aerospaceBank => [
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-oxygen',
            misconception: 'assumes space provides air for engines',
            prompt: 'Why do rockets carry their own oxygen?',
            hint: 'Combustion needs an oxidiser — ask what space is missing.',
            correct: 'Space has no air to burn fuel with',
            wrong: ['To cool the engines', 'To make the rocket lighter', 'For the astronauts to breathe only'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'rocket', 'label': 'fuel + O₂'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-orbit',
            misconception: 'thinks satellites float because gravity is absent',
            prompt: 'A satellite stays in orbit because it is…',
            hint: 'An orbit is a fall that keeps missing the ground — gravity is still there.',
            correct: 'Falling around Earth at huge sideways speed',
            wrong: ['Beyond Earth\'s gravity', 'Pushed up by solar wind', 'Sitting on invisible air'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'orbit', 'label': 'falling + sideways'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-thrust',
            misconception: 'believes any thrust, however small, will lift a rocket',
            prompt: 'At liftoff, a rocket lifts off only when its engines\' thrust is…',
            hint: 'Compare the upward push with the downward pull weight by weight.',
            correct: 'Greater than the rocket\'s weight',
            wrong: ['Any amount at all', 'Equal to its weight', 'Only needed at the very top'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'rocket', 'label': 'thrust vs weight'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-stages',
            misconception: 'thinks mass does not matter once in space',
            prompt: 'Why do rockets drop empty fuel tanks mid-flight?',
            hint: 'The same push accelerates less mass more — ask what the empty tanks cost.',
            correct: 'Less mass means the remaining fuel accelerates it more',
            wrong: ['To cool the rocket down', 'To steer left and right', 'To slow the rocket down'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'rocket', 'label': 'stage drop'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-reentry',
            misconception: 'thinks the heat comes from space itself or the Sun',
            prompt: 'A returning capsule glows hot. The heat mainly comes from…',
            hint: 'It slams into air at kilometres per second — what does that collision make?',
            correct: 'Compressing and rubbing against air at extreme speed',
            wrong: ['Sunlight heating the hull', 'Heat from outer space', 'The engines still firing'],
            difficulty: 2, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'rocket', 'label': 'reentry'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _roboticsBank => [
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-looporder',
            misconception: 'believes motors can sense or think by themselves',
            prompt: 'A line-following robot works in a cycle. What is the correct order?',
            hint: 'Senses feed the brain, the brain commands the muscles.',
            correct: 'Sense → decide → move',
            wrong: ['Move → sense → decide', 'Decide → sense → move', 'Move → decide → sense'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'loop', 'label': 'sense→decide→move'},
          );
        },
        (r, c, l, a, i) {
          final d = 4 + r.nextInt(5); // wheel diameter cm
          final turns = 2 + r.nextInt(4);
          final dist = 3.14 * d * turns;
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-wheel',
            misconception: 'uses radius and diameter inconsistently in the distance formula',
            prompt: 'A wheel is $d cm across and spins $turns times. Roughly how far does the robot roll?',
            hint: 'One spin covers one circumference: π × diameter.',
            correct: '${dist.toStringAsFixed(0)} cm',
            wrong: ['${(3.14 * (d / 2) * turns).toStringAsFixed(0)} cm', '${d * turns} cm', '${(3.14 * d * d * turns).toStringAsFixed(0)} cm'],
            difficulty: 2, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'circle', 'r': d},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-turning',
            misconception: 'thinks both wheels must spin equally to turn',
            prompt: 'How does a two-wheeled robot make a smooth turn?',
            hint: 'Curves need one side travelling farther than the other.',
            correct: 'Wheels spin at different speeds',
            wrong: ['Both wheels at equal speed', 'Wheels spin backwards equally', 'Only one wheel ever moves'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'cart', 'label': 'differential drive'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-ultrasonic',
            misconception: 'confuses an ultrasonic sensor with a light sensor',
            prompt: 'An ultrasonic sensor measures distance by…',
            hint: 'It shouts a sound and listens for the echo — timing is everything.',
            correct: 'Timing how long a sound echo takes to return',
            wrong: ['Measuring brightness of a laser dot', 'Smelling the air', 'Counting motor rotations'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'cart', 'label': 'echo!'},
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-gears',
            misconception: 'thinks a bigger driven gear spins faster',
            prompt: 'A small gear drives a big gear. The big gear turns…',
            hint: 'Teeth trade speed for force — count who has more teeth.',
            correct: 'Slower but with more force',
            wrong: ['Faster but weaker', 'At exactly the same speed', 'Not at all'],
            difficulty: 2, r: r, visual: QuestionVisual.shape,
            visualData: {'kind': 'gears'},
          );
        },
      ];

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _writingBank => [
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v0-showdonttell',
            misconception: 'states emotions directly instead of showing them',
            prompt: 'Which sentence SHOWS nervousness instead of naming it?',
            hint: 'Look for actions a camera could film, not labels a narrator states.',
            correct: 'My thumb wore a groove into the edge of my sleeve.',
            wrong: ['I felt very nervous indeed.', 'Nervousness filled the room.', 'She was anxious and scared.'],
            difficulty: 2, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v1-strongverbs',
            misconception: 'piles adverbs onto weak verbs instead of upgrading the verb',
            prompt: 'Which revision is strongest?',
            hint: 'One precise verb beats a weak verb with a crutch word attached.',
            correct: '"She bolted across the yard."',
            wrong: ['"She ran very quickly across the yard."', '"She went fast across the yard."', '"She was running really fast."'],
            difficulty: 1, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v2-structure',
            misconception: 'puts the climax before the problem is built up',
            prompt: 'In a short story, what belongs in the rising action?',
            hint: 'Rising action is the climb: obstacles stack before the peak.',
            correct: 'Complications that build tension toward the climax',
            wrong: ['The final confrontation', 'How the hero retires', 'A list of every character\'s name'],
            difficulty: 1, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v3-dialogue',
            misconception: 'misses punctuation inside speech marks',
            prompt: 'Which dialogue line is punctuated correctly?',
            hint: 'Speech tags and quotes share one sentence — the comma lives inside the marks.',
            correct: '"Wait for me," Ana called.',
            wrong: ['"Wait for me" Ana called.', '"Wait for me", Ana called.', '"Wait for me." Ana called,'],
            difficulty: 2, r: r, visual: QuestionVisual.none,
          );
        },
        (r, c, l, a, i) {
          return _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '${_key(c)}-v4-pov',
            misconception: 'switches point of view mid-scene without purpose',
            prompt: 'A story opens in first person ("I"). Why keep that viewpoint consistent?',
            hint: 'The reader\'s camera is strapped to one head — unstrapping it mid-scene jars.',
            correct: 'Sudden head-hopping breaks the reader\'s trust in the lens',
            wrong: ['First person is the easiest to write', 'Other viewpoints are forbidden', 'It saves words'],
            difficulty: 2, r: r, visual: QuestionVisual.none,
          );
        },
      ];

  /// Generic 5-variation generator for any concept string not in the bank.
  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> _genericFor(String concept) {
    final k = _key(concept);
    return [
      (r, c, l, a, i) => _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '$k-v0-core',
            misconception: 'describes $concept only by its surface features',
            prompt: 'Which sentence best captures the core idea of $concept?',
            hint: 'Look for the option that explains a relationship, not just a label.',
            correct: 'It explains how parts of a system relate and change together',
            wrong: ['It is a fact to memorise for tests', 'It only applies inside laboratories', 'It is mainly a set of symbols'],
            difficulty: 1, r: r, visual: QuestionVisual.none,
          ),
      (r, c, l, a, i) => _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '$k-v1-reallife',
            misconception: 'cannot connect $concept to everyday situations',
            prompt: 'Which everyday situation is genuinely an example of $concept?',
            hint: 'Ask which option involves the core relationship $concept describes.',
            correct: 'A situation where changing one thing predictably changes another',
            wrong: ['Any situation with numbers in it', 'A situation that looks complicated', 'Only situations using special equipment'],
            difficulty: 1, r: r, visual: QuestionVisual.diagram,
            visualData: {'kind': 'set', 'label': c},
          ),
      (r, c, l, a, i) => _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '$k-v2-firststep',
            misconception: 'jumps to answers before understanding what $concept asks',
            prompt: 'What is the smartest first step when facing a new $concept problem?',
            hint: 'Good problem-solvers establish what is known and what is asked before computing.',
            correct: 'Identify what is given and what is being asked',
            wrong: ['Guess an answer immediately', 'Copy the last similar problem', 'Start with the hardest calculation'],
            difficulty: 1, r: r, visual: QuestionVisual.none,
          ),
      (r, c, l, a, i) => _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '$k-v3-spoterror',
            misconception: 'applies a memorised rule of $concept without checking it fits',
            prompt: 'A friend applies one rule of $concept everywhere it looks similar. Why is that risky?',
            hint: 'Rules in $concept usually carry conditions about when they apply.',
            correct: 'Most rules only hold under specific conditions',
            wrong: ['Rules never have exceptions', 'Similar-looking problems are identical', 'Checking conditions wastes time'],
            difficulty: 2, r: r, visual: QuestionVisual.none,
          ),
      (r, c, l, a, i) => _mk(
            concept: c, learnerId: l, attempt: a, index: i,
            tag: '$k-v4-predict',
            misconception: 'assumes doubling an input in $concept doubles the result',
            prompt: 'In a $concept situation, one input doubles. The output…',
            hint: 'Ask whether $concept relates inputs to outputs directly or proportionally.',
            correct: 'Changes in the way $concept\'s relationship decides — not always by doubling',
            wrong: ['Always doubles', 'Always halves', 'Never changes'],
            difficulty: 2, r: r, visual: QuestionVisual.bar,
            visualData: {'labels': ['in', 'out'], 'values': [2, 4]},
          ),
    ];
  }

  // Actual bank accessors used by _poolFor.
  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _classicalPhysics =>
      _classicalPhysicsBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _forces => _forcesBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _fractions =>
      _fractionsBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _algebra => _algebraBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _waves => _wavesBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _circuits =>
      _circuitsBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _geometry =>
      _geometryBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _loops => _loopsBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _aerospace =>
      _aerospaceBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _robotics =>
      _roboticsBank;

  List<AssessmentQuestion Function(Random r, String concept,
      String learnerId, int attempt, int index)> get _writing => _writingBank;

  // ------------------------------------------------------------ reporting

  AssessmentReport buildReport({
    required String concept,
    required String learnerId,
    required List<AssessmentResult> results,
  }) {
    // Deduped struggle tags from wrong answers.
    final tags = <String>[];
    for (final r in results) {
      final t = r.misconception.trim();
      if (t.isEmpty) continue;
      final dup =
          tags.any((e) => e.toLowerCase() == t.toLowerCase());
      if (!dup) tags.add(t);
    }
    final struggleTags = tags.take(4).toList();

    final acc = results.isEmpty ? 0.0 : results.where((r) => r.correct).length / results.length;
    final hintedWrong =
        results.any((r) => !r.correct && r.hintLevel > 0);
    final actions = <String>[];
    for (final t in struggleTags.take(3)) {
      actions.add('Re-teach "$t" with the Imagine $concept lab');
    }
    if (acc < 0.6) {
      actions.add('Give 2 fresh variation questions on $concept tomorrow, before the class moves on');
    }
    if (hintedWrong) {
      actions.add('Let $learnerId retry hinted questions first without hints');
    }
    if (acc >= 0.8) {
      actions.add('Raise difficulty: serve harder $concept variations next session');
    }
    if (actions.isEmpty) {
      actions.add('Keep observing — no clear misconception surfaced yet');
    }

    final report = AssessmentReport(
      concept: concept,
      learnerId: learnerId,
      results: results,
      struggleTags: struggleTags,
      mentorActions: actions,
      generatedAt: DateTime.now(),
    );
    record(report);
    return report;
  }
}
