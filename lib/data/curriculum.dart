/// The Nigerian curriculum, as NERDC actually defines it.
///
/// Source: NERDC's revised Basic and Senior Secondary Education curriculum
/// (notice signed by Prof. Salisu Shehu, Executive Secretary, 8 September
/// 2025), effective from SS1. The structure below is what schools are
/// actually teaching, so Clubes maps to it rather than inventing a
/// parallel scheme.
///
/// The reason this matters: a school will not adopt a tool that talks
/// about "Topic 3" when their scheme of work says "Forces and motion,
/// Week 4". Mapping to NERDC topic codes is what makes the coverage
/// dashboard legible to a Nigerian teacher without explanation.
///
/// CORRECTIONS applied after the audit in research/09:
///  * The subject codes below were wrong. `MTH` is the code for
///    mathematics at JSS AND for General Mathematics at SS — the code is
///    stable across six years, which is how a school tracks a pupil's
///    progression, so the coverage feature must stitch JSS and SS records
///    together on code.
///  * There is no single `TRD` code. The trade is what decides the scheme,
///    the equipment and the teacher, so there are six.
///  * There is NO national 13-week term template. The term calendar is a
///    per-school setting, and the revision and exam weeks are DERIVED
///    from the length of the school's own scheme, not hardcoded.
///  * The continuous assessment weight is a per-school setting, because
///    WAEC uses 30/70 and NECO does not.
///  * Grade bands are DATA, with a credits-at-C6 counter, because that
///    is what a student is actually judged on.
library;

/// One subject a student can take in senior secondary.
class Subject {
  const Subject({
    required this.code,
    required this.name,
    required this.field,
    this.isCompulsory = false,
  });

  /// NERDC subject code, e.g. "MTH", "PHY", "CHS".
  final String code;
  final String name;

  /// The field of study it sits in.
  final SubjectField field;

  /// True for the 5 core subjects every SS student takes.
  final bool isCompulsory;
}

enum SubjectField {
  core('Core', 'blue'),
  science('Science', 'mint'),
  humanities('Humanities', 'pink'),
  business('Business', 'sun'),
  trade('Trade', 'plain');

  const SubjectField(this.label, this.tone);
  final String label;
  final String tone;
}

/// A single topic in a scheme of work.
class SchemeTopic {
  const SchemeTopic({
    required this.code,
    required this.title,
    required this.week,
    required this.term,
    this.topic = '',
  });

  /// e.g. "PHY-SS2-T2-W5"
  final String code;
  final String title;
  final int week;
  final int term;
  final String topic;
}

/// A term of a subject's scheme of work.
class SchemeTerm {
  const SchemeTerm({
    required this.subjectCode,
    required this.term,
    required this.topics,
  });

  final String subjectCode;

  /// 1, 2 or 3.
  final int term;
  final List<SchemeTopic> topics;
}

/// The exam body a school prepares for.
///
/// This is a per-school setting, set once at onboarding, because the two
/// bodies do NOT use the same continuous assessment weighting. Hardcoding
/// 30% would mean a teacher in a NECO school saw a number that is wrong
/// for them.
enum ExamBoard {
  waec('WAEC', '30% CA · 70% exam'),
  neco('NECO', 'moderated — confirm the weight with your school'),
  internal('Internal only', 'school-set');

  const ExamBoard(this.label, this.caSummary);

  final String label;

  /// What the teacher sees next to the weight.
  final String caSummary;

  /// The continuous assessment weight as a fraction of the final score.
  ///
  /// NECO's exact weight is UNVERIFIED — the figure circulating on the
  /// web is inconsistent and we did not obtain it from NECO. It is
  /// deliberately null rather than guessed, and the school sets it.
  double? get continuousAssessmentWeight => switch (this) {
        ExamBoard.waec => 0.30,
        ExamBoard.neco => null,
        ExamBoard.internal => null,
      };
}

/// A grade band, as a piece of data rather than a pile of conditionals.
class GradeBand {
  const GradeBand(this.grade, this.minimum, this.maximum);

  /// A1, B2, B3, C4, C5, C6, D7, E8, F9.
  final String grade;
  final int minimum;
  final int maximum;

  /// Credit is A1 through C6. A student is in good standing at C6.
  bool get isCredit => _creditGrades.contains(grade);

  static const _creditGrades = {'A1', 'B2', 'B3', 'C4', 'C5', 'C6'};

  /// The band a percentage falls into.
  static GradeBand forPercent(int percent) {
    for (final band in gradeBands) {
      if (percent >= band.minimum && percent <= band.maximum) return band;
    }
    return gradeBands.last;
  }
}

/// The WAEC/NECO grade bands. A1 75-100, B2 70-74, B3 65-69, C4 60-64,
/// C5 55-59, C6 50-54, D7 45-49, E8 40-44, F9 0-39. Credit is A1-C6.
const List<GradeBand> gradeBands = [
  GradeBand('A1', 75, 100),
  GradeBand('B2', 70, 74),
  GradeBand('B3', 65, 69),
  GradeBand('C4', 60, 64),
  GradeBand('C5', 55, 59),
  GradeBand('C6', 50, 54),
  GradeBand('D7', 45, 49),
  GradeBand('E8', 40, 44),
  GradeBand('F9', 0, 39),
];

/// A school's own term calendar.
///
/// Nigerian secondary education runs three terms a year: first term
/// September-December, second term January-April, third term April-July.
/// Within a term, NERDC pre-allocates topics by week, typically 11 to 13
/// teaching weeks plus a revision week and an exam week. The specific
/// weekly layout is NOT a national constant, so it is a per-school
/// setting and the revision and exam weeks are derived from the length
/// of the school's own scheme.
class TermCalendar {
  const TermCalendar({
    required this.term,
    required this.startDate,
    required this.teachingWeeks,
    this.examBoard = ExamBoard.waec,
    this.examWeightOverride,
  });

  /// 1, 2 or 3.
  final int term;
  final DateTime startDate;

  /// How many teaching weeks this school's scheme actually runs. A
  /// teacher whose scheme finishes in 10 weeks gets revision and exam in
  /// weeks 11 and 12, not in weeks 12 and 13 of a term that never
  /// happened.
  final int teachingWeeks;

  final ExamBoard examBoard;

  /// Set when the school uses a weight that differs from the exam body's
  /// default — for example the 40/60 internal split some schools use.
  final double? examWeightOverride;

  /// The revision week, derived.
  int get revisionWeek => teachingWeeks + 1;

  /// The exam week, derived.
  int get examWeek => teachingWeeks + 2;

  /// The total length of the term in weeks.
  int get totalWeeks => teachingWeeks + 2;

  /// The continuous assessment weight this school actually uses.
  double? get continuousAssessmentWeight =>
      examWeightOverride ?? examBoard.continuousAssessmentWeight;

  /// The date of a given week in the term.
  DateTime dateOfWeek(int week) =>
      startDate.add(Duration(days: (week - 1) * 7));

  bool isRevision(int week) => week == revisionWeek;

  bool isExam(int week) => week == examWeek;

  /// Whether a given week is a teaching week, i.e. a club would plan a
  /// lesson for it.
  bool isTeaching(int week) => week >= 1 && week <= teachingWeeks;

  TermCalendar copyWith({
    int? term,
    DateTime? startDate,
    int? teachingWeeks,
    ExamBoard? examBoard,
    double? examWeightOverride,
  }) {
    return TermCalendar(
      term: term ?? this.term,
      startDate: startDate ?? this.startDate,
      teachingWeeks: teachingWeeks ?? this.teachingWeeks,
      examBoard: examBoard ?? this.examBoard,
      examWeightOverride: examWeightOverride ?? this.examWeightOverride,
    );
  }
}

/// The curriculum data the app ships with.
class Curriculum {
  Curriculum._();

  // ---------------------------------------------------------- subjects
  /// The five core subjects every senior secondary student takes.
  static const coreSubjects = <Subject>[
    Subject(
      code: 'ENG',
      name: 'English Language',
      field: SubjectField.core,
      isCompulsory: true,
    ),
    Subject(
      code: 'MTH',
      name: 'General Mathematics',
      field: SubjectField.core,
      isCompulsory: true,
    ),
    Subject(
      code: 'CHS',
      name: 'Citizenship and Heritage Studies',
      field: SubjectField.core,
      isCompulsory: true,
    ),
    Subject(
      code: 'DGT',
      name: 'Digital Technologies',
      field: SubjectField.core,
      isCompulsory: true,
    ),
  ];

  static const scienceSubjects = <Subject>[
    Subject(code: 'BIO', name: 'Biology', field: SubjectField.science),
    Subject(code: 'CHM', name: 'Chemistry', field: SubjectField.science),
    Subject(code: 'PHY', name: 'Physics', field: SubjectField.science),
    Subject(code: 'AGR', name: 'Agriculture', field: SubjectField.science),
    Subject(
        code: 'FMT', name: 'Further Mathematics', field: SubjectField.science),
    Subject(
        code: 'PED', name: 'Physical Education', field: SubjectField.science),
    Subject(
        code: 'HED', name: 'Health Education', field: SubjectField.science),
    Subject(
        code: 'FNT', name: 'Foods and Nutrition', field: SubjectField.science),
    Subject(code: 'GEO', name: 'Geography', field: SubjectField.science),
    Subject(
        code: 'TDR', name: 'Technical Drawing', field: SubjectField.science),
  ];

  static const humanitiesSubjects = <Subject>[
    Subject(
        code: 'NHS', name: 'Nigerian History', field: SubjectField.humanities),
    Subject(code: 'GOV', name: 'Government', field: SubjectField.humanities),
    Subject(
        code: 'CRS',
        name: 'Christian Religious Studies',
        field: SubjectField.humanities),
    Subject(
        code: 'ISS', name: 'Islamic Studies', field: SubjectField.humanities),
    Subject(
        code: 'NLG',
        name: 'One Nigerian Language',
        field: SubjectField.humanities),
    Subject(code: 'FRE', name: 'French', field: SubjectField.humanities),
    Subject(code: 'ARB', name: 'Arabic', field: SubjectField.humanities),
    Subject(
        code: 'VAR', name: 'Visual Arts', field: SubjectField.humanities),
    Subject(code: 'MUS', name: 'Music', field: SubjectField.humanities),
    Subject(
        code: 'LIT',
        name: 'Literature in English',
        field: SubjectField.humanities),
    Subject(
        code: 'HMG',
        name: 'Home Management',
        field: SubjectField.humanities),
    Subject(
        code: 'CTC',
        name: 'Catering and Craft Practice',
        field: SubjectField.humanities),
  ];

  static const businessSubjects = <Subject>[
    Subject(code: 'ACC', name: 'Accounting', field: SubjectField.business),
    Subject(code: 'COM', name: 'Commerce', field: SubjectField.business),
    Subject(code: 'MKT', name: 'Marketing', field: SubjectField.business),
    Subject(code: 'ECO', name: 'Economics', field: SubjectField.business),
  ];

  /// The six trade subjects. A student takes exactly one, and the trade
  /// decides the scheme, the equipment and the teacher — so it cannot be
  /// one generic code.
  static const tradeSubjects = <Subject>[
    Subject(
        code: 'TRD-SPV',
        name: 'Solar Photovoltaic Installation and Maintenance',
        field: SubjectField.trade),
    Subject(
        code: 'TRD-FDG',
        name: 'Fashion Design and Garment Making',
        field: SubjectField.trade),
    Subject(
        code: 'TRD-LSF', name: 'Livestock Farming', field: SubjectField.trade),
    Subject(
        code: 'TRD-BTY',
        name: 'Beauty and Cosmetology',
        field: SubjectField.trade),
    Subject(
        code: 'TRD-CHR',
        name: 'Computer Hardware and GSM Repairs',
        field: SubjectField.trade),
    Subject(
        code: 'TRD-HCP',
        name: 'Horticulture and Crop Production',
        field: SubjectField.trade),
  ];

  static List<Subject> get allSubjects => [
        ...coreSubjects,
        ...scienceSubjects,
        ...humanitiesSubjects,
        ...businessSubjects,
        ...tradeSubjects,
      ];

  static Subject subjectByCode(String code) => allSubjects.firstWhere(
        (s) => s.code == code,
        orElse: () => coreSubjects.first,
      );

  // ------------------------------------------------------ sample scheme
  /// Real topics taken from the NERDC senior secondary schemes, so the
  /// coverage dashboard shows a teacher their own scheme of work.
  static const physicsSs2 = <SchemeTerm>[
    SchemeTerm(
      subjectCode: 'PHY',
      term: 2,
      topics: [
        SchemeTopic(
          code: 'PHY-SS2-T2-W1',
          title: 'Simple machines',
          week: 1,
          term: 2,
          topic: 'Levers, pulleys, inclined plane, screw, wheel and axle, gears',
        ),
        SchemeTopic(
          code: 'PHY-SS2-T2-W2',
          title: 'Work, energy and power',
          week: 2,
          term: 2,
          topic: 'Relationship between work, energy and power',
        ),
        SchemeTopic(
          code: 'PHY-SS2-T2-W3',
          title: 'Electricity',
          week: 3,
          term: 2,
          topic: 'Current, voltage, conductors and insulators',
        ),
        SchemeTopic(
          code: 'PHY-SS2-T2-W4',
          title: 'Electric circuits',
          week: 4,
          term: 2,
          topic: 'Simple circuits; series and parallel connections',
        ),
        SchemeTopic(
          code: 'PHY-SS2-T2-W5',
          title: 'Magnetism',
          week: 5,
          term: 2,
          topic: 'Electromagnets; uses in daily life',
        ),
      ],
    ),
  ];

  static const englishSs1 = <SchemeTerm>[
    SchemeTerm(
      subjectCode: 'ENG',
      term: 1,
      topics: [
        SchemeTopic(
          code: 'ENG-SS1-T1-W1',
          title: 'Comprehension — main ideas',
          week: 1,
          term: 1,
        ),
        SchemeTopic(
          code: 'ENG-SS1-T1-W2',
          title: 'Vocabulary — synonyms and antonyms',
          week: 2,
          term: 1,
        ),
        SchemeTopic(
          code: 'ENG-SS1-T1-W3',
          title: 'Concord (subject-verb agreement)',
          week: 3,
          term: 1,
        ),
        SchemeTopic(
          code: 'ENG-SS1-T1-W4',
          title: 'Essay writing — narrative',
          week: 4,
          term: 1,
        ),
        SchemeTopic(
          code: 'ENG-SS1-T1-W7',
          title: 'Summary writing skills',
          week: 7,
          term: 1,
        ),
        SchemeTopic(
          code: 'ENG-SS1-T1-W8',
          title: 'Speech sounds — vowels and consonants',
          week: 8,
          term: 1,
        ),
      ],
    ),
  ];

  static const mathematicsSs1 = <SchemeTerm>[
    SchemeTerm(
      subjectCode: 'MTH',
      term: 1,
      topics: [
        SchemeTopic(
          code: 'MTH-SS1-T1-W1',
          title: 'Number bases',
          week: 1,
          term: 1,
        ),
        SchemeTopic(
          code: 'MTH-SS1-T1-W2',
          title: 'Algebraic expressions',
          week: 2,
          term: 1,
        ),
        SchemeTopic(
          code: 'MTH-SS1-T1-W7',
          title: 'Geometry — lines, angles, triangles',
          week: 7,
          term: 1,
        ),
        SchemeTopic(
          code: 'MTH-SS1-T1-W9',
          title: 'Introduction to trigonometry',
          week: 9,
          term: 1,
        ),
      ],
    ),
  ];

  static List<SchemeTerm> schemeFor(String subjectCode) => switch (subjectCode) {
        'PHY' => physicsSs2,
        'ENG' => englishSs1,
        'MTH' => mathematicsSs1,
        _ => const [],
      };

  /// Every topic Clubes knows about, for the search and the "not covered
  /// yet" list.
  static List<SchemeTopic> get allTopics => [
        ...physicsSs2.expand((t) => t.topics),
        ...englishSs1.expand((t) => t.topics),
        ...mathematicsSs1.expand((t) => t.topics),
      ];

  /// The default scheme length, used only until a school sets its own.
  /// NERDC pre-allocates "typically 11 to 13 teaching weeks per term plus
  /// one revision week and one exam week", so 12 teaching weeks is the
  /// middle of the range and the revision and exam weeks are derived from
  /// it, never hardcoded.
  static const int defaultTeachingWeeks = 12;
}
