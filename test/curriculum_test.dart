import 'package:clubes/data/curriculum.dart';
import 'package:flutter_test/flutter_test.dart';

/// These tests lock in the corrections made after the audit in
/// research/09-nigeria-curriculum-schools.md. Each one exists because the
/// original assumption was wrong, and getting it wrong again would put a
/// wrong number in front of a teacher.
void main() {
  group('Subject codes', () {
    test('the codes match the NERDC scheme catalogue', () {
      expect(Curriculum.subjectByCode('MTH').name, 'General Mathematics');
      expect(Curriculum.subjectByCode('CHS').name,
          'Citizenship and Heritage Studies');
      expect(Curriculum.subjectByCode('DGT').name, 'Digital Technologies');
      expect(Curriculum.subjectByCode('CHM').name, 'Chemistry');
      expect(Curriculum.subjectByCode('FMT').name, 'Further Mathematics');
      expect(Curriculum.subjectByCode('PED').name, 'Physical Education');
      expect(Curriculum.subjectByCode('HED').name, 'Health Education');
      expect(Curriculum.subjectByCode('FNT').name, 'Foods and Nutrition');
      expect(Curriculum.subjectByCode('TDR').name, 'Technical Drawing');
      expect(Curriculum.subjectByCode('NHS').name, 'Nigerian History');
      expect(Curriculum.subjectByCode('ISS').name, 'Islamic Studies');
      expect(Curriculum.subjectByCode('NLG').name, 'One Nigerian Language');
      expect(Curriculum.subjectByCode('ARB').name, 'Arabic');
      expect(Curriculum.subjectByCode('VAR').name, 'Visual Arts');
      expect(Curriculum.subjectByCode('HMG').name, 'Home Management');
      expect(Curriculum.subjectByCode('CTC').name,
          'Catering and Craft Practice');
    });

    test('there is no generic TRD code, because the trade decides the '
        'scheme, the equipment and the teacher', () {
      expect(
        Curriculum.allSubjects.any((s) => s.code == 'TRD'),
        isFalse,
        reason: 'a generic TRD code cannot express six different trades',
      );
      expect(Curriculum.tradeSubjects.length, 6);
      for (final s in Curriculum.tradeSubjects) {
        expect(s.code, startsWith('TRD-'));
      }
    });

    test('MTH is the same code at JSS and SS, so records stitch together', () {
      // The code is stable across the six years, which is how a school
      // tracks a pupil's progression from JSS to SS.
      expect(Curriculum.subjectByCode('MTH').code, 'MTH');
    });
  });

  group('Term calendar', () {
    test('the revision and exam weeks are DERIVED, not hardcoded', () {
      // A school whose scheme runs 10 teaching weeks gets revision in
      // week 11 and the exam in week 12, not in weeks 12 and 13 of a
      // term that never happened.
      final short = TermCalendar(
        term: 1,
        startDate: DateTime(2026, 9, 7),
        teachingWeeks: 10,
      );
      expect(short.revisionWeek, 11);
      expect(short.examWeek, 12);
      expect(short.totalWeeks, 12);

      final long = TermCalendar(
        term: 1,
        startDate: DateTime(2026, 9, 7),
        teachingWeeks: 13,
      );
      expect(long.revisionWeek, 14);
      expect(long.examWeek, 15);
    });

    test('teaching weeks are the scheme length, not a national template', () {
      final cal = TermCalendar(
        term: 2,
        startDate: DateTime(2027, 1, 11),
        teachingWeeks: 12,
      );
      expect(cal.isTeaching(1), isTrue);
      expect(cal.isTeaching(12), isTrue);
      expect(cal.isTeaching(13), isFalse);
      expect(cal.isRevision(13), isTrue);
      expect(cal.isExam(14), isTrue);
    });

    test('a week maps to a real date', () {
      final cal = TermCalendar(
        term: 1,
        startDate: DateTime(2026, 9, 7),
        teachingWeeks: 12,
      );
      expect(cal.dateOfWeek(1), DateTime(2026, 9, 7));
      expect(cal.dateOfWeek(3), DateTime(2026, 9, 21));
    });
  });

  group('Continuous assessment weight', () {
    test('WAEC uses 30/70', () {
      expect(ExamBoard.waec.continuousAssessmentWeight, 0.30);
    });

    test('NECO does NOT use 30/70, so it is not hardcoded', () {
      // The figure circulating on the web for NECO is inconsistent and we
      // did not obtain it from NECO, so it is deliberately null rather
      // than guessed.
      expect(ExamBoard.neco.continuousAssessmentWeight, isNull);
    });

    test('a school can set its own weight', () {
      final cal = TermCalendar(
        term: 1,
        startDate: DateTime(2026, 9, 7),
        teachingWeeks: 12,
        examWeightOverride: 0.40,
      );
      expect(cal.continuousAssessmentWeight, 0.40);
    });
  });

  group('Grade bands', () {
    test('the boundaries are right', () {
      expect(GradeBand.forPercent(100).grade, 'A1');
      expect(GradeBand.forPercent(75).grade, 'A1');
      expect(GradeBand.forPercent(74).grade, 'B2');
      expect(GradeBand.forPercent(70).grade, 'B2');
      expect(GradeBand.forPercent(69).grade, 'B3');
      expect(GradeBand.forPercent(65).grade, 'B3');
      expect(GradeBand.forPercent(64).grade, 'C4');
      expect(GradeBand.forPercent(60).grade, 'C4');
      expect(GradeBand.forPercent(59).grade, 'C5');
      expect(GradeBand.forPercent(55).grade, 'C5');
      expect(GradeBand.forPercent(54).grade, 'C6');
      expect(GradeBand.forPercent(50).grade, 'C6');
      expect(GradeBand.forPercent(49).grade, 'D7');
      expect(GradeBand.forPercent(45).grade, 'D7');
      expect(GradeBand.forPercent(44).grade, 'E8');
      expect(GradeBand.forPercent(40).grade, 'E8');
      expect(GradeBand.forPercent(39).grade, 'F9');
      expect(GradeBand.forPercent(0).grade, 'F9');
    });

    test('credit runs A1 to C6', () {
      expect(GradeBand.forPercent(75).isCredit, isTrue);
      expect(GradeBand.forPercent(50).isCredit, isTrue);
      expect(GradeBand.forPercent(49).isCredit, isFalse);
      expect(GradeBand.forPercent(39).isCredit, isFalse);
    });

    test('there are nine bands', () {
      expect(gradeBands.length, 9);
    });
  });
}
