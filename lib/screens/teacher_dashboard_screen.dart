import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../data/curriculum.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import 'mentor_ingest_screen.dart';

/// One topic in a school scheme of work paired with live class standing.
class CurriculumTopic {
  const CurriculumTopic({
    required this.code,
    required this.title,
    required this.term,
    required this.week,
    required this.coverage,
    required this.mastered,
    required this.atRisk,
    this.isCore = true,
  });

  final String code;
  final String title;
  final String term;
  final int week;
  final double coverage;
  final int mastered;
  final int atRisk;
  final bool isCore;
}

/// A single student's standing in the class.
class StudentStanding {
  const StudentStanding({
    required this.name,
    required this.attendance,
    required this.masteredTopics,
    required this.totalTopics,
    required this.averagePercent,
    required this.lastActive,
    this.flag,
  });

  final String name;
  final double attendance;
  final int masteredTopics;
  final int totalTopics;
  final int averagePercent;
  final String lastActive;
  final String? flag;

  double get masteryRatio =>
      totalTopics == 0 ? 0 : masteredTopics / totalTopics;
}

/// Teacher class analytics wired to [Curriculum], per-school
/// [TermCalendar] (derived revision & exam weeks, WAEC 30/70 vs NECO null CA),
/// and working Export / Assign / Student Drilldown flows.
class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({
    super.key,
    this.clubId,
    this.embedded = false,
  });

  final String? clubId;
  final bool embedded;

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  String _subjectCode = 'PHY';
  TermCalendar _calendar = TermCalendar(
    term: 2,
    startDate: DateTime(2026, 1, 12),
    teachingWeeks: Curriculum.defaultTeachingWeeks,
    examBoard: ExamBoard.waec,
  );

  static const _students = <StudentStanding>[
    StudentStanding(
      name: 'Mariam A.',
      attendance: 0.94,
      masteredTopics: 6,
      totalTopics: 8,
      averagePercent: 72,
      lastActive: 'Today',
      flag: 'Stuck on forces',
    ),
    StudentStanding(
      name: 'Tobi N.',
      attendance: 0.81,
      masteredTopics: 5,
      totalTopics: 8,
      averagePercent: 64,
      lastActive: 'Today',
    ),
    StudentStanding(
      name: 'Chidi E.',
      attendance: 0.62,
      masteredTopics: 3,
      totalTopics: 8,
      averagePercent: 48,
      lastActive: '3 days ago',
      flag: 'Needs check-in',
    ),
    StudentStanding(
      name: 'Aisha B.',
      attendance: 0.97,
      masteredTopics: 8,
      totalTopics: 8,
      averagePercent: 86,
      lastActive: 'Today',
    ),
    StudentStanding(
      name: 'Yusuf D.',
      attendance: 0.55,
      masteredTopics: 2,
      totalTopics: 8,
      averagePercent: 42,
      lastActive: '6 days ago',
      flag: 'Not signing in',
    ),
  ];

  List<CurriculumTopic> _topicsForSubject(String code) {
    final subject = Curriculum.subjectByCode(code);
    final terms = Curriculum.schemeFor(code);
    if (terms.isEmpty) {
      return [
        CurriculumTopic(
          code: '$code-SS1-T${_calendar.term}-W1',
          title: '${subject.name} — Foundations',
          term: '${subject.name} · Term ${_calendar.term}',
          week: 1,
          coverage: 0.84,
          mastered: 28,
          atRisk: 4,
          isCore: subject.isCompulsory,
        ),
        CurriculumTopic(
          code: '$code-SS1-T${_calendar.term}-W2',
          title: '${subject.name} — Practical lab',
          term: '${subject.name} · Term ${_calendar.term}',
          week: 2,
          coverage: 0.42,
          mastered: 12,
          atRisk: 14,
          isCore: subject.isCompulsory,
        ),
      ];
    }

    const demoCoverages = [0.92, 0.78, 0.68, 0.31, 0.14, 0.0];
    const demoMastered = [34, 29, 22, 9, 5, 0];
    const demoAtRisk = [3, 6, 11, 18, 12, 0];

    final raw = terms.expand((t) => t.topics).toList(growable: false);
    return [
      for (var i = 0; i < raw.length; i++)
        CurriculumTopic(
          code: raw[i].code,
          title: raw[i].title,
          term: '${subject.name} · Term ${raw[i].term}',
          week: raw[i].week,
          coverage: demoCoverages[i % demoCoverages.length],
          mastered: demoMastered[i % demoMastered.length],
          atRisk: demoAtRisk[i % demoAtRisk.length],
          isCore: subject.isCompulsory,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Safe fallback prevents StateError when clubs or myClubs is empty.
    final fallbackId = state.myClubs.isNotEmpty
        ? state.myClubs.first.id
        : (state.clubs.isNotEmpty ? state.clubs.first.id : state.activeClubId);
    final club = state.clubById(widget.clubId ?? fallbackId);
    final subject = Curriculum.subjectByCode(_subjectCode);
    final topics = _topicsForSubject(_subjectCode);
    final nextGap = topics.reduce(
      (a, b) => a.atRisk >= b.atRisk ? a : b,
    );
    final avgCoverage = topics.isEmpty
        ? 0
        : ((topics.fold<double>(0, (s, t) => s + t.coverage) / topics.length) *
                100)
            .round();
    final flaggedCount = _students.where((s) => s.flag != null).length;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Class overview', style: context.text.cardTitle),
            Text(
              '${club.title} · ${subject.code}',
              style: context.text.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showTermSummarySheet(
              context,
              club: club,
              subject: subject,
              topics: topics,
              avgCoverage: avgCoverage,
            ),
            tooltip: 'Export term summary',
            icon: const Icon(Icons.ios_share_rounded, size: 20),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, C.s28),
        physics: const BouncingScrollPhysics(),
        children: [
          // --------------------------------------------------- summary strip
          Row(
            children: [
              Expanded(
                child: StatTile(
                  value: '${club.members}',
                  label: 'Students',
                  icon: Icons.groups_rounded,
                  tone: Tone.blue,
                ),
              ),
              const SizedBox(width: C.s8),
              Expanded(
                child: StatTile(
                  value: '$avgCoverage%',
                  label: 'Scheme covered',
                  icon: Icons.pie_chart_rounded,
                  tone: Tone.mint,
                ),
              ),
              const SizedBox(width: C.s8),
              Expanded(
                child: StatTile(
                  value: '$flaggedCount',
                  label: 'Need check-in',
                  icon: Icons.person_pin_rounded,
                  tone: Tone.pink,
                ),
              ),
            ],
          ),

          const SizedBox(height: C.s16),

          // ----------------------------------------- School TermCalendar
          LeafCard(
            radius: C.rLg,
            soft: 1,
            padding: const EdgeInsets.all(C.s14),
            border: Border.all(color: scheme.outline),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_month_rounded,
                        size: 16, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text('SCHOOL TERM CALENDAR',
                        style: context.text.eyebrow),
                  ],
                ),
                const SizedBox(height: C.s10),
                Wrap(
                  spacing: C.s6,
                  runSpacing: C.s6,
                  children: [
                    for (final code in const ['PHY', 'MTH', 'ENG', 'DGT', 'TRD-SPV', 'TRD-CHR'])
                      ChoiceChip(
                        label: Text(code),
                        selected: _subjectCode == code,
                        onSelected: (_) => setState(() => _subjectCode = code),
                      ),
                  ],
                ),
                const SizedBox(height: C.s10),
                Row(
                  children: [
                    for (final board in ExamBoard.values) ...[
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text(board.label)),
                          selected: _calendar.examBoard == board,
                          showCheckmark: false,
                          onSelected: (_) => setState(
                            () => _calendar = _calendar.copyWith(examBoard: board),
                          ),
                        ),
                      ),
                      if (board != ExamBoard.values.last)
                        const SizedBox(width: C.s6),
                    ],
                  ],
                ),
                const SizedBox(height: C.s10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_calendar.teachingWeeks} teaching wks · Revision wk ${_calendar.revisionWeek} · Exam wk ${_calendar.examWeek}',
                        style: context.text.caption,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fewer weeks',
                      visualDensity: VisualDensity.compact,
                      onPressed: _calendar.teachingWeeks <= 10
                          ? null
                          : () => setState(
                                () => _calendar = _calendar.copyWith(
                                  teachingWeeks: _calendar.teachingWeeks - 1,
                                ),
                              ),
                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
                    ),
                    IconButton(
                      tooltip: 'More weeks',
                      visualDensity: VisualDensity.compact,
                      onPressed: _calendar.teachingWeeks >= 13
                          ? null
                          : () => setState(
                                () => _calendar = _calendar.copyWith(
                                  teachingWeeks: _calendar.teachingWeeks + 1,
                                ),
                              ),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    ),
                  ],
                ),
                Text(
                  _calendar.continuousAssessmentWeight != null
                      ? '${_calendar.examBoard.label}: ${(_calendar.continuousAssessmentWeight! * 100).round()}% CA · ${((1 - _calendar.continuousAssessmentWeight!) * 100).round()}% exam'
                      : '${_calendar.examBoard.label}: ${_calendar.examBoard.caSummary}',
                  style: context.text.bodySmallMuted,
                ),
              ],
            ),
          ),

          // ------------------------------------------------- teach next
          const SizedBox(height: C.s16),
          LeafCard(
            tone: Tone.blue,
            radius: C.rLg,
            soft: 0,
            padding: const EdgeInsets.all(C.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.bolt_rounded, size: 16, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text('TEACH THIS NEXT', style: context.text.eyebrow),
                    const Spacer(),
                    Pill(text: nextGap.code, tone: Tone.plain, dense: true),
                  ],
                ),
                const SizedBox(height: C.s10),
                Text(nextGap.title, style: context.text.sectionTitle),
                const SizedBox(height: 4),
                Text(
                  '${(nextGap.coverage * 100).round()}% covered (Week ${nextGap.week}, ${nextGap.term}) with ${nextGap.atRisk} students behind.',
                  style: context.text.bodyMuted,
                ),
                const SizedBox(height: C.s14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MentorIngestScreen(clubId: club.id),
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Build a lesson'),
                      ),
                    ),
                    const SizedBox(width: C.s8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAssignTopicDialog(
                          context,
                          club: club,
                          topic: nextGap,
                        ),
                        icon: const Icon(Icons.groups_rounded, size: 18),
                        label: const Text('Assign to class'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ------------------------------------------------- curriculum map
          const SizedBox(height: C.s24),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${subject.name} (${subject.code})',
                  style: context.text.sectionTitle,
                ),
              ),
              Pill(
                text: 'Term ${_calendar.term}',
                tone: Tone.sun,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Coverage against the school scheme of work.',
            style: context.text.bodySmallMuted,
          ),
          const SizedBox(height: C.s12),

          for (final t in topics) _TopicRow(topic: t),

          // -------------------------------------------------- student table
          const SizedBox(height: C.s24),
          Row(
            children: [
              Expanded(child: Text('Students', style: context.text.sectionTitle)),
              TextButton(
                onPressed: () => _showAllStudentsSheet(context, club),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any student to see confirmed marks & AssistLog flags.',
            style: context.text.bodySmallMuted,
          ),
          const SizedBox(height: C.s12),

          LeafCard(
            radius: C.rLg,
            soft: 2,
            padding: EdgeInsets.zero,
            border: Border.all(color: scheme.outline),
            child: Column(
              children: [
                for (var i = 0; i < _students.length; i++) ...[
                  _StudentRow(
                    student: _students[i],
                    onTap: () => _showStudentDrilldownSheet(
                      context,
                      student: _students[i],
                      club: club,
                    ),
                  ),
                  if (i < _students.length - 1)
                    const Divider(height: 1, indent: C.s16, endIndent: C.s16),
                ],
              ],
            ),
          ),

          const SizedBox(height: C.s20),

          // ------------------------------------------------ export for admin
          LeafCard(
            tone: Tone.mint,
            radius: C.rLg,
            soft: 3,
            padding: const EdgeInsets.all(C.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.assignment_turned_in_rounded,
                      size: 17,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? C.mint
                          : const Color(0xFF1A9E72),
                    ),
                    const SizedBox(width: 6),
                    Text('FOR THE SCHOOL', style: context.text.eyebrow),
                  ],
                ),
                const SizedBox(height: C.s10),
                Text(
                  'One tap prepares a term summary for the head teacher: topics covered, exam board CA split, and students needing support.',
                  style: context.text.bodyMuted,
                ),
                const SizedBox(height: C.s12),
                OutlinedButton.icon(
                  onPressed: () => _showTermSummarySheet(
                    context,
                    club: club,
                    subject: subject,
                    topics: topics,
                    avgCoverage: avgCoverage,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 46),
                  ),
                  icon: const Icon(Icons.description_rounded, size: 18),
                  label: const Text('Send term summary'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAssignTopicDialog(
    BuildContext context, {
    required Club club,
    required CurriculumTopic topic,
  }) {
    final noteCtrl = TextEditingController(
      text:
          'Complete the Tutor path and 1 Assess check on ${topic.title} (${topic.code}) before Friday.',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign ${topic.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${topic.code} · ${club.title}',
              style: ctx.text.caption,
            ),
            const SizedBox(height: C.s12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Instructions for the class',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(C.rMd),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final state = ctx.read<AppState>();
              state.addMessage(
                ChatMessage(
                  id: 'msg_assign_${DateTime.now().microsecondsSinceEpoch}',
                  senderId: state.user.id,
                  senderName: state.user.name,
                  sentAt: DateTime.now(),
                  text:
                      '**Assigned (${topic.code}): ${topic.title}**\n\n${noteCtrl.text.trim()}',
                  fromMentor: true,
                ),
                clubId: club.id,
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Assigned ${topic.title} to ${club.title}.'),
                ),
              );
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    ).whenComplete(noteCtrl.dispose);
  }

  void _showTermSummarySheet(
    BuildContext context, {
    required Club club,
    required Subject subject,
    required List<CurriculumTopic> topics,
    required int avgCoverage,
  }) {
    final caLine = _calendar.continuousAssessmentWeight != null
        ? '${(_calendar.continuousAssessmentWeight! * 100).round()}% CA / ${((1 - _calendar.continuousAssessmentWeight!) * 100).round()}% Exam (${_calendar.examBoard.label})'
        : '${_calendar.examBoard.label} (${_calendar.examBoard.caSummary})';

    final summaryText = StringBuffer()
      ..writeln('CLUBES TERM SUMMARY — ${club.title}')
      ..writeln('Subject: ${subject.name} (${subject.code})')
      ..writeln(
          'Term ${_calendar.term}: ${_calendar.teachingWeeks} teaching wks · Revision Wk ${_calendar.revisionWeek} · Exam Wk ${_calendar.examWeek}')
      ..writeln('Assessment Split: $caLine')
      ..writeln('Average Scheme Coverage: $avgCoverage%')
      ..writeln('')
      ..writeln('Topics:');
    for (final t in topics) {
      summaryText.writeln(
          '- ${t.code} ${t.title}: ${(t.coverage * 100).round()}% covered (${t.atRisk} behind)');
    }
    summaryText
      ..writeln('')
      ..writeln(
          'Students needing support: ${_students.where((s) => s.flag != null).map((s) => '${s.name} (${s.flag})').join(', ')}');

    final summary = summaryText.toString().trim();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s20, 0, C.s20, C.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Term Summary Preview', style: ctx.text.sectionTitle),
              const SizedBox(height: 4),
              Text(
                'Ready to share with the Head Teacher or WhatsApp staff group.',
                style: ctx.text.bodySmallMuted,
              ),
              const SizedBox(height: C.s12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(C.s12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(C.rMd),
                  border: Border.all(color: Theme.of(ctx).colorScheme.outline),
                ),
                child: SelectableText(
                  summary,
                  style: ctx.text.bodyText.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(height: C.s14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: summary));
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Term summary copied — ready to share.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy term summary'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllStudentsSheet(BuildContext context, Club club) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(C.s16, 0, C.s16, C.s24),
          children: [
            Text('All students · ${club.title}', style: ctx.text.sectionTitle),
            const SizedBox(height: C.s12),
            for (final s in _students)
              _StudentRow(
                student: s,
                onTap: () {
                  Navigator.pop(ctx);
                  _showStudentDrilldownSheet(context, student: s, club: club);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showStudentDrilldownSheet(
    BuildContext context, {
    required StudentStanding student,
    required Club club,
  }) {
    final state = context.read<AppState>();
    final band = GradeBand.forPercent(student.averagePercent);
    final subs = state.submissions
        .where((s) => s.studentName == student.name && s.isConfirmed)
        .toList();
    final answerFlags = state.assistEvents
        .where((e) => e.clubId == club.id && e.level == 'answer')
        .toList();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s20, 0, C.s20, C.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Avatar(name: student.name, size: 46, seed: student.name.length),
                  const SizedBox(width: C.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student.name, style: ctx.text.sectionTitle),
                        Text(
                          '${student.masteredTopics}/${student.totalTopics} topics · Attendance ${(student.attendance * 100).round()}%',
                          style: ctx.text.bodySmallMuted,
                        ),
                      ],
                    ),
                  ),
                  Pill(
                    text: '${band.grade} (${student.averagePercent}%)',
                    tone: band.isCredit ? Tone.mint : Tone.pink,
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: C.s14),
              if (student.flag != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: C.s10),
                  child: Pill(
                    text: 'Attention: ${student.flag!}',
                    tone: Tone.pink,
                    icon: Icons.priority_high_rounded,
                  ),
                ),
              Text('CONFIRMED MARKS', style: ctx.text.eyebrow),
              const SizedBox(height: C.s6),
              if (subs.isEmpty)
                Text(
                  'No confirmed photo-marked scripts for ${student.name} yet.',
                  style: ctx.text.bodySmallMuted,
                )
              else
                for (final sub in subs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: C.s6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(sub.assignment, style: ctx.text.bodyText),
                        ),
                        Text(
                          '${sub.markOfRecord ?? 0}/${sub.teacherMarks.isNotEmpty ? sub.teacherMarks.length : sub.aiMarks.length}',
                          style: ctx.text.cardTitle,
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: C.s12),
              Text('ASSIST-LOG FLAGS', style: ctx.text.eyebrow),
              const SizedBox(height: C.s6),
              Text(
                answerFlags.isEmpty
                    ? 'No AssistLevel.answer requests flagged in ${club.title}.'
                    : '${answerFlags.length} direct Answer request(s) logged in ${club.title} (${answerFlags.first.topic}).',
                style: ctx.text.bodySmallMuted,
              ),
              const SizedBox(height: C.s16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    state.addMessage(
                      ChatMessage(
                        id: 'msg_enc_${DateTime.now().microsecondsSinceEpoch}',
                        senderId: state.user.id,
                        senderName: state.user.name,
                        sentAt: DateTime.now(),
                        text:
                            'Quick check-in for ${student.name}: review this week\'s first path step in ${club.title} and share any step that feels tricky!',
                        fromMentor: true,
                      ),
                      clubId: club.id,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Check-in note posted in ${club.title} chat.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.forum_rounded, size: 18),
                  label: const Text('Post check-in note to club'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic});
  final CurriculumTopic topic;

  @override
  Widget build(BuildContext context) {
    final tone = topic.atRisk > 12
        ? Tone.pink
        : (topic.coverage > 0.8 ? Tone.mint : Tone.sun);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pctColor = (!dark && tone == Tone.sun)
        ? const Color(0xFF7A5900)
        : tone.base;

    return Padding(
      padding: const EdgeInsets.only(bottom: C.s8),
      child: LeafCard(
        tone: tone,
        radius: C.rMd,
        soft: 1,
        padding: const EdgeInsets.all(C.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(topic.code, style: context.text.caption),
                const SizedBox(width: C.s8),
                Expanded(
                  child: Text(
                    topic.title,
                    style: context.text.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (topic.coverage == 0)
                  const Pill(text: 'Not started', tone: Tone.plain, dense: true)
                else
                  Text(
                    '${(topic.coverage * 100).round()}%',
                    style: C.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: pctColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: C.s8),
            MeterBar(value: topic.coverage, color: tone.base, height: 6),
            if (topic.atRisk > 0) ...[
              const SizedBox(height: C.s6),
              Text(
                'Wk ${topic.week} · ${topic.atRisk} students behind · ${topic.mastered} mastered',
                style: context.text.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.student, required this.onTap});
  final StudentStanding student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final flagged = student.flag != null;
    final band = GradeBand.forPercent(student.averagePercent);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: C.s14, vertical: C.s12),
        child: Row(
          children: [
            Avatar(name: student.name, size: 36, seed: student.name.length),
            const SizedBox(width: C.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.name, style: context.text.cardTitle),
                  const SizedBox(height: 2),
                  Text(
                    '${student.masteredTopics}/${student.totalTopics} topics · ${band.grade} · ${student.lastActive}',
                    style: context.text.caption,
                  ),
                ],
              ),
            ),
            if (flagged)
              Pill(text: student.flag!, tone: Tone.pink, dense: true)
            else
              Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: student.masteryRatio > 0.7 ? C.mint : C.sun,
              ),
          ],
        ),
      ),
    );
  }
}
