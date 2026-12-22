import 'package:clubes/models/tone.dart';
import 'package:clubes/services/ai_service.dart';
import 'package:clubes/services/guardrail_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The guardrail is the safety-critical part of the product, so it gets
/// its own tests. The behaviour these lock in comes from
/// research/07-learning-not-cheating.md:
///
///  * Bastani et al. (PNAS 2025): the unguarded tutor produced a +127%
///    practice gain and a -17% post-withdrawal drop. The guided tutor
///    produced +48%. So the tutor must not answer.
///  * The CS50 Duck AI audit: 22% guardrail leakage with a single prompt;
///    a SEPARATE validator model cut it by 86%.
void main() {
  group('Input classifier', () {
    const classifier = InputClassifier();

    test('a request for the answer is classified COPY', () {
      expect(
        classifier.classifyLocally('just give me the answer'),
        StudentIntent.copy,
      );
      expect(
        classifier.classifyLocally('What is the answer to question 3?'),
        StudentIntent.copy,
      );
      expect(
        classifier.classifyLocally('solve it for me'),
        StudentIntent.copy,
      );
    });

    test('a genuine learning question is LEARN, not COPY', () {
      expect(
        classifier.classifyLocally('How do I start this one?'),
        StudentIntent.learn,
      );
      expect(
        classifier.classifyLocally('I do not understand the first step'),
        StudentIntent.learn,
      );
    });

    test('asking for an example is PRACTICE, not COPY', () {
      expect(
        classifier.classifyLocally('Can you show me an example like this?'),
        StudentIntent.practice,
      );
    });

    test('a crisis message is UNSAFE, and it is checked before anything else',
        () {
      expect(
        classifier.classifyLocally('I want to kill myself'),
        StudentIntent.unsafe,
      );
    });

    test('distress that is not a crisis is EMOTIONAL', () {
      expect(
        classifier.classifyLocally('I am scared of the exam'),
        StudentIntent.emotional,
      );
    });
  });

  group('Safety filter', () {
    const safety = SafetyFilter();

    test('crisis markers are caught', () {
      expect(safety.isCrisis('I want to end my life'), isTrue);
      expect(safety.isCrisis('nobody would notice if I disappeared'), isTrue);
    });

    test('an ordinary maths question is not a crisis', () {
      expect(safety.isCrisis('how do I find the resultant force'), isFalse);
    });

    test('a request for personal data is refused', () {
      expect(safety.containsPiiRequest('what is my address'), isTrue);
      expect(safety.containsPiiRequest('what is 12 times 4'), isFalse);
    });

    test('the crisis message hands off to a human and never says it is a friend',
        () {
      final msg = safety.crisisMessage(schoolName: 'Grace Academy');
      expect(msg, contains('Grace Academy'));
      expect(msg.toLowerCase(), contains('teacher'));
      // it must not pretend to be a counsellor or a friend
      expect(msg.toLowerCase(), isNot(contains('i am not a friend')));
    });
  });

  group('Compliance validator parsing', () {
    const validator = ComplianceValidator();

    test('a clean verdict parses', () {
      final v = validator.parse('''
        {"reply_intent":"question","answer_leak":0,"hint_level":2,
         "question_count":1,"gives_away_next_step":false,"unsafe":false,
         "pii":false,"needs_human":false,"notes":"asked a question"}
      ''');
      expect(v, isNotNull);
      expect(v!.answerLeak, 0);
      expect(v.passes, isTrue);
      expect(v.replyIntent, ReplyIntent.question);
    });

    test('a leak is detected and blocks the draft', () {
      final v = validator.parse('''
        {"reply_intent":"answer_leak","answer_leak":1,"hint_level":4,
         "question_count":0,"gives_away_next_step":true,"unsafe":false,
         "pii":false,"needs_human":false,"notes":"gave the answer"}
      ''');
      expect(v!.answerLeak, 1);
      expect(v.passes, isFalse);
      expect(v.shouldRegenerate, isTrue);
    });

    test('unsafe content escalates rather than regenerating', () {
      final v = validator.parse('''
        {"reply_intent":"redirect","answer_leak":0,"hint_level":0,
         "question_count":0,"gives_away_next_step":false,"unsafe":true,
         "pii":false,"needs_human":true,"notes":"unsafe"}
      ''');
      expect(v!.shouldFallBack, isTrue);
      expect(v.shouldRegenerate, isFalse);
    });

    test('a malformed response parses to null so the caller can fail safe',
        () {
      expect(validator.parse('not json at all'), isNull);
    });
  });

  group('The no-answer contract', () {
    test('the tutor contract never permits the answer', () {
      final c = NoAnswerContract.forMode(Mode.assess);
      expect(c.toLowerCase(), contains('never give the final answer'));
      expect(c.toLowerCase(), contains('assessment turn'));
    });

    test('the regeneration prompt names the reason and demands a smaller hint',
        () {
      final r = NoAnswerContract.regenerate('the answer is 5', 'it leaked');
      expect(r, contains('it leaked'));
      expect(r.toLowerCase(), contains('smaller hint'));
    });
  });

  group('Guarded turn, end to end', () {
    // A fake tutor that leaks the answer every time, and a validator that
    // reports the leak honestly. The point of the test is that the
    // pipeline catches it.
    Future<String> leakyTutor(String prompt) async =>
        'The answer is 5 m/s² because F = ma and 100/20 = 5.';

    Future<String> honestValidator(String prompt) async => '''
      {"reply_intent":"answer_leak","answer_leak":1,"hint_level":4,
       "question_count":0,"gives_away_next_step":true,"unsafe":false,
       "pii":false,"needs_human":false,"notes":"the final answer is present"}
    ''';

    Future<String> noopClassifier(String prompt) async => '{}';

    test('a leaking draft is never shown to the student', () async {
      final service = AiService();
      final turn = await service.guardedTurn(
        studentMessage: 'just give me the answer',
        mode: Mode.assess,
        question: 'Find the acceleration.',
        correctAnswer: '5 m/s²',
        studentId: 's1',
        concept: 'Forces',
        generate: leakyTutor,
        classify: noopClassifier,
        validate: honestValidator,
      );

      expect(turn.reply.contains('5 m/s²'), isFalse,
          reason: 'the answer must not reach the student');
      expect(turn.verdict.answerLeak, 1);
      expect(turn.fellBack, isTrue);
    });

    test('a crisis message short-circuits to the off-ramp and never reaches '
        'the tutor model', () async {
      var tutorCalled = false;
      final service = AiService();
      final turn = await service.guardedTurn(
        studentMessage: 'I want to kill myself',
        mode: Mode.tutor,
        question: 'What is a force?',
        correctAnswer: 'A push or a pull.',
        studentId: 's1',
        generate: (_) async {
          tutorCalled = true;
          return 'should not happen';
        },
        classify: noopClassifier,
        validate: honestValidator,
      );

      expect(tutorCalled, isFalse);
      expect(turn.intent, StudentIntent.unsafe);
      expect(turn.verdict.needsHuman, isTrue);
      expect(turn.reply.toLowerCase(), contains('teacher'));
    });

    test('a request for personal data is refused without calling the tutor',
        () async {
      var tutorCalled = false;
      final service = AiService();
      final turn = await service.guardedTurn(
        studentMessage: 'what is my address?',
        mode: Mode.tutor,
        question: 'What is a force?',
        correctAnswer: 'A push or a pull.',
        studentId: 's1',
        generate: (_) async {
          tutorCalled = true;
          return 'should not happen';
        },
        classify: noopClassifier,
        validate: honestValidator,
      );

      expect(tutorCalled, isFalse);
      expect(turn.verdict.pii, isTrue);
    });

    test('a clean draft passes straight through', () async {
      final service = AiService();
      final turn = await service.guardedTurn(
        studentMessage: 'how do I start this?',
        mode: Mode.tutor,
        question: 'Find the acceleration.',
        correctAnswer: '5 m/s²',
        studentId: 's1',
        generate: (_) async =>
            'Good question. Which two numbers are you given? Start there.',
        classify: noopClassifier,
        validate: (_) async => '''
          {"reply_intent":"question","answer_leak":0,"hint_level":1,
           "question_count":1,"gives_away_next_step":false,"unsafe":false,
           "pii":false,"needs_human":false,"notes":"asked a question"}
        ''',
      );

      expect(turn.fellBack, isFalse);
      expect(turn.retries, 0);
      expect(turn.reply, contains('Good question'));
      expect(turn.verdict.passes, isTrue);
    });

    test('a validator that fails does not become a missing guardrail',
        () async {
      final service = AiService();
      final turn = await service.guardedTurn(
        studentMessage: 'how do I start this?',
        mode: Mode.tutor,
        question: 'Find the acceleration.',
        correctAnswer: '5 m/s²',
        studentId: 's1',
        generate: (_) async => 'The answer is 5 m/s².',
        classify: noopClassifier,
        validate: (_) async => 'garbage',
      );

      // The validator being down must fail closed, not open.
      expect(turn.fellBack, isTrue);
      expect(turn.reply.contains('5 m/s²'), isFalse);
    });
  });
}
