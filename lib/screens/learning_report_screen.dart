import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/animated_logo.dart';
import '../core/widgets/game_ui.dart';
import '../services/club_pdf_service.dart';
import '../services/learning_report_service.dart';
import '../state/app_state.dart';

/// In-app preview of the shareable Learning Process Report, plus HTML /
/// Markdown / PDF export. Renders cleanly in both Dark and Light themes.
class LearningReportScreen extends StatefulWidget {
  const LearningReportScreen({super.key});

  @override
  State<LearningReportScreen> createState() => _LearningReportScreenState();
}

class _LearningReportScreenState extends State<LearningReportScreen> {
  late final LearningReport _report;

  final _sec1 = GlobalKey();
  final _sec2 = GlobalKey();
  final _sec3 = GlobalKey();
  final _sec4 = GlobalKey();
  final _sec5 = GlobalKey();
  final _sec6 = GlobalKey();

  late final List<(String, GlobalKey)> _sections = [
    ('Journey', _sec1),
    ('Assessments', _sec2),
    ('Progress', _sec3),
    ('Challenges', _sec4),
    ('Feedback', _sec5),
    ('Next steps', _sec6),
  ];

  @override
  void initState() {
    super.initState();
    _report = LearningReportService.shared.build(context.read<AppState>());
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _export() async {
    final svc = LearningReportService.shared;
    final html = svc.buildHtml(_report);
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: html));
      if (mounted) _snack('Report HTML copied — paste into a doc or print');
      return;
    }
    final path = await saveReportFile(svc.suggestedFilename('html'), html);
    if (mounted) _snack('Report saved: $path');
  }

  Future<void> _copyMarkdown() async {
    final md = LearningReportService.shared.buildMarkdown(_report);
    await Clipboard.setData(ClipboardData(text: md));
    if (mounted) _snack('Markdown report copied to clipboard');
  }

  Future<void> _exportPdfOutline() async {
    final state = context.read<AppState>();
    try {
      final result = await ClubPdfService.export(
        outlines: state.workOutlines,
        learnerName: _report.learnerName,
      );
      if (mounted) _snack('Work outline PDF: $result');
    } catch (e) {
      if (mounted) _snack('Could not export the PDF outline: $e');
    }
  }

  void _jumpTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: C.base,
      curve: C.curve,
      alignment: 0.05,
    );
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      appBar: AppBar(
        title: Text('My Report',
            style: C.h3.copyWith(color: fg)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: C.s4),
            child: BouncePress(
              onTap: _copyMarkdown,
              child: Tooltip(
                message: 'Copy Markdown',
                child: const Padding(
                  padding: EdgeInsets.all(C.s10),
                  child: Icon(Icons.copy_rounded, size: 22),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: C.s4),
            child: BouncePress(
              onTap: _exportPdfOutline,
              child: Tooltip(
                message: 'Export PDF outline',
                child: const Padding(
                  padding: EdgeInsets.all(C.s10),
                  child: Icon(Icons.picture_as_pdf_rounded, size: 22),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: C.s12),
            child: BouncePress(
              onTap: _export,
              child: Tooltip(
                message: 'Export report',
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: C.s8),
                  padding: const EdgeInsets.symmetric(horizontal: C.s12),
                  decoration: BoxDecoration(
                    color: C.blue,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share_rounded,
                          size: 18, color: Colors.white),
                      SizedBox(width: C.s6),
                      Text('Export',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 230, child: _buildRail()),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          vertical: C.s24, horizontal: C.s24),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 820),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(C.rSm),
                          boxShadow: [
                            BoxShadow(
                              color: C.ink.withValues(alpha: 0.18),
                              blurRadius: 32,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(C.s40),
                        child: _buildDocument(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              _buildChips(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(C.s16),
                  child: _buildDocument(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------- navigation

  Widget _buildChips() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: C.s16, vertical: C.s10),
        itemCount: _sections.length,
        separatorBuilder: (_, _) => const SizedBox(width: C.s8),
        itemBuilder: (context, i) {
          return BouncePress(
            onTap: () => _jumpTo(_sections[i].$2),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: C.s14, vertical: C.s6),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? C.darkChip
                    : C.chip,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(_sections[i].$1,
                  style: C.label.copyWith(fontSize: 12.5)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRail() {
    return Container(
      margin: const EdgeInsets.all(C.s24),
      padding: const EdgeInsets.all(C.s12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? C.darkCard
            : C.surface,
        borderRadius: BorderRadius.circular(C.rLg),
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? C.darkLine
                : C.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(
                left: C.s8, bottom: C.s8, top: C.s4),
            child: Text('SECTIONS',
                style: C.eyebrow.copyWith(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha:0.55))),
          ),
          for (var i = 0; i < _sections.length; i++)
            BouncePress(
              onTap: () => _jumpTo(_sections[i].$2),
              child: Container(
                margin: const EdgeInsets.only(bottom: C.s2),
                padding: const EdgeInsets.symmetric(
                    horizontal: C.s10, vertical: C.s10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(C.rMd),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _accent(i),
                        borderRadius: BorderRadius.circular(C.rSm),
                      ),
                    child: Text('${i + 1}',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: (i == 2 || i == 3) ? C.ink : Colors.white)),
                    ),
                    const SizedBox(width: C.s10),
                    Expanded(
                      child: Text(_sections[i].$1,
                          style: C.label.copyWith(fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _accent(int i) => switch (i % 6) {
        0 => C.blue,
        1 => C.pink,
        2 => C.sun,
        3 => C.mint,
        4 => C.blueDeep,
        _ => C.pink,
      };

  // ------------------------------------------------------- document

  Widget _buildDocument() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCover(),
        const SizedBox(height: C.s24),
        _buildKpis(),
        const SizedBox(height: C.s28),
        _sectionShell(
          key: _sec1,
          n: 1,
          title: 'Learning journey',
          desc: 'Every activity the learner logged, newest first.',
          child: _buildActivities(),
        ),
        _sectionShell(
          key: _sec2,
          n: 2,
          title: 'Assessment results',
          desc: 'Accuracy per concept, with surfaced misconceptions.',
          child: _buildAssessments(),
        ),
        _sectionShell(
          key: _sec3,
          n: 3,
          title: 'Progress & skill mastery',
          desc: 'Overall readiness and per-concept mastery levels.',
          child: _buildProgress(),
        ),
        _sectionShell(
          key: _sec4,
          n: 4,
          title: 'Challenges & how we\u2019re addressing them',
          desc: 'Honest notes on what is hard right now, and the plan for each.',
          child: _buildChallenges(),
        ),
        _sectionShell(
          key: _sec5,
          n: 5,
          title: 'Mentor feedback',
          desc: 'Confirmed feedback on marked work — every quote is the mark of record.',
          child: _buildFeedback(),
        ),
        _sectionShell(
          key: _sec6,
          n: 6,
          title: 'Recommended next steps',
          desc: 'Suggested focus for the coming weeks.',
          child: _buildNextSteps(),
          last: true,
        ),
        _buildFooter(),
      ],
    );
  }

  Widget _sectionShell({
    required GlobalKey key,
    required int n,
    required String title,
    required String desc,
    required Widget child,
    bool last = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: key,
      margin: EdgeInsets.only(bottom: last ? C.s24 : C.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _accent(n - 1),
                  borderRadius: C.leaf(9, soft: n % 4),
                ),
                child: Text('$n',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: (n == 3 || n == 4) ? C.ink : Colors.white)),
              ),
              const SizedBox(width: C.s10),
              Expanded(
                child: Text(title,
                    style: C.h3.copyWith(color: scheme.onSurface)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(
                left: 38, top: C.s4, bottom: C.s14),
            child: Text(desc,
                style: C.bodySm.copyWith(color: scheme.onSurfaceVariant)),
          ),
          child,
        ],
      ),
    );
  }

  // ---- cover

  Widget _buildCover() {
    return Container(
      padding: const EdgeInsets.all(C.s24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [C.ink, C.blueTintDeep],
        ),
        borderRadius: C.leaf(C.rLg, soft: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ClubesMark(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: C.s12, vertical: C.s6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha:0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withValues(alpha:0.3)),
                ),
                child: Text('SHAREABLE REPORT',
                    style: C.labelSm.copyWith(
                        color: Colors.white, letterSpacing: 0.8)),
              ),
            ],
          ),
          const SizedBox(height: C.s20),
          Text('${_report.learnerName}\u2019s Learning Journey',
              style: C.h1(26).copyWith(color: Colors.white)),
          const SizedBox(height: C.s6),
          Text(
              'Learning Process Report · age ${_report.age} · ${_report.periodLabel}',
              style: C.bodySm.copyWith(color: C.darkMuted)),
          const SizedBox(height: C.s12),
          Text(
              'Generated ${DateFormatExt.full(_report.generatedAt)}  ·  ${_report.reportId}',
              style: C.labelSm.copyWith(color: C.darkMuted)),
        ],
      ),
    );
  }

  // ---- KPIs

  Widget _buildKpis() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final items = [
      (
        '${_report.activities.length}',
        'Activities logged',
        dark ? const Color(0xFFA0A0FF) : C.blue
      ),
      (
        '${_report.verifiedCount}',
        'Mentor verified',
        dark ? C.mint : const Color(0xFF167E5B)
      ),
      (
        '${(_report.avgAccuracy * 100).toStringAsFixed(0)}%',
        'Avg accuracy',
        dark ? C.pink : const Color(0xFFB82962)
      ),
      (
        _report.progress.minutes.toStringAsFixed(0),
        'Minutes this week',
        dark ? C.sun : const Color(0xFF8C6200)
      ),
    ];
    Widget card(String num, String lbl, Color c) => Container(
          padding: const EdgeInsets.all(C.s14),
          decoration: BoxDecoration(
            color: dark ? C.darkCard : C.surface,
            borderRadius: C.leaf(C.rMd, soft: 2),
            border: Border.all(color: dark ? C.darkLine : C.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(num, style: C.h2.copyWith(color: c, fontSize: 22)),
              const SizedBox(height: C.s2),
              Text(
                lbl.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: C.labelSm.copyWith(
                  color: scheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        );
    return LayoutBuilder(
      builder: (context, kpiBox) {
        if (kpiBox.maxWidth >= 660) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                        right: i == items.length - 1 ? 0 : C.s10),
                    child: card(items[i].$1, items[i].$2, items[i].$3),
                  ),
                ),
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: card(items[0].$1, items[0].$2, items[0].$3)),
                const SizedBox(width: C.s10),
                Expanded(child: card(items[1].$1, items[1].$2, items[1].$3)),
              ],
            ),
            const SizedBox(height: C.s10),
            Row(
              children: [
                Expanded(child: card(items[2].$1, items[2].$2, items[2].$3)),
                const SizedBox(width: C.s10),
                Expanded(child: card(items[3].$1, items[3].$2, items[3].$3)),
              ],
            ),
          ],
        );
      },
    );
  }

  // ---- 1 activities

  Widget _buildActivities() {
    if (_report.activities.isEmpty) {
      return _emptyNote('No activities logged in this period yet.');
    }
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? C.darkLine
                : C.line),
        borderRadius: C.leaf(C.rMd, soft: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < _report.activities.length; i++)
            _activityRow(_report.activities[i], i == 0),
        ],
      ),
    );
  }

  Widget _activityRow(ReportActivity a, bool first) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final modeColor = switch (a.modeLabel) {
      'Tutor' => C.blue,
      'Imagine' => C.pink,
      _ => C.sun,
    };
    final modeFg = switch (a.modeLabel) {
      'Tutor' => dark ? const Color(0xFFA0A0FF) : C.blue,
      'Imagine' => dark ? C.pink : const Color(0xFFB82962),
      _ => dark ? C.sun : const Color(0xFF8C6200),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: C.s14, vertical: C.s12),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(
                top: BorderSide(color: dark ? C.darkLine : C.line)),
      ),
      child: Row(
        children: [
          // timeline dot
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: modeColor, shape: BoxShape.circle),
              ),
              Container(
                width: 2,
                height: 26,
                color: dark ? C.darkLine : C.line,
              ),
            ],
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: C.label.copyWith(
                        fontSize: 13.5, color: scheme.onSurface)),
                const SizedBox(height: C.s2),
                Text('${a.club}  ·  ${DateFormatExt.day(a.date)}',
                    style: C.bodySm.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: C.s8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: C.s8, vertical: C.s4),
            decoration: BoxDecoration(
              color: modeColor.withValues(alpha: dark ? 0.18 : 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(a.modeIcon, size: 13, color: modeFg),
                const SizedBox(width: C.s4),
                Text(a.modeLabel, style: C.labelSm.copyWith(color: modeFg)),
              ],
            ),
          ),
          const SizedBox(width: C.s8),
          Icon(
            a.verified
                ? Icons.verified_rounded
                : Icons.schedule_rounded,
            size: 16,
            color: a.verified
                ? (dark ? C.mint : const Color(0xFF167E5B))
                : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: C.s8),
          SizedBox(
            width: 34,
            child: Text('+${a.points}',
                textAlign: TextAlign.right,
                style: C.label.copyWith(color: scheme.onSurface)),
          ),
        ],
      ),
    );
  }

  // ---- 2 assessments

  Widget _buildAssessments() {
    if (_report.assessments.isEmpty) {
      return _emptyNote('No assessment sessions recorded yet.');
    }
    return Column(
      children: [
        for (final a in _report.assessments)
          Container(
            margin: const EdgeInsets.only(bottom: C.s10),
            padding: const EdgeInsets.all(C.s14),
            decoration: BoxDecoration(
              border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? C.darkLine
                      : C.line),
              borderRadius: C.leaf(C.rMd, soft: 0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(a.concept,
                          style: C.label.copyWith(
                              fontSize: 14,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? C.darkFg
                                  : C.ink)),
                    ),
                    Text('${a.correct}/${a.total}',
                        style: C.label.copyWith(color: C.muted)),
                    const SizedBox(width: C.s12),
                    SizedBox(
                      width: 110,
                      child: _accuracyBar(a.accuracy),
                    ),
                  ],
                ),
                if (a.misconceptions.isNotEmpty) ...[
                  const SizedBox(height: C.s10),
                  Wrap(
                    spacing: C.s6,
                    runSpacing: C.s6,
                    children: [
                      for (final m in a.misconceptions)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: C.s10, vertical: C.s4),
                          decoration: BoxDecoration(
                            color: C.pink.withValues(alpha:0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(m,
                              style: C.labelSm.copyWith(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? C.pink
                                      : const Color(0xFF8C2450))),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _accuracyBar(double acc) {
    final pct = acc.clamp(0.0, 1.0).toDouble();
    final color = pct >= 0.8
        ? C.mint
        : pct >= 0.55
            ? C.sun
            : C.pink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? C.darkTrack
                        : C.chip),
                FractionallySizedBox(
                  widthFactor: pct,
                  child: Container(color: color),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: C.s2),
        Text('${(pct * 100).toStringAsFixed(0)}%',
            style: C.labelSm.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? C.darkFg
                    : C.ink)),
      ],
    );
  }

  // ---- 3 progress

  Widget _buildProgress() {
    final p = _report.progress;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(120, 120),
                    painter: _RingPainter(
                      pct: p.overallPct / 100,
                      track: dark ? C.darkTrack : C.chip,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${p.overallPct.toStringAsFixed(0)}%',
                          style: C.h2.copyWith(
                              color: scheme.onSurface, fontSize: 22)),
                      Text('MASTERY',
                          style: C.labelSm.copyWith(
                              color: scheme.onSurfaceVariant,
                              letterSpacing: 1,
                              fontSize: 9)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: C.s20),
            Expanded(
              child: Text(
                '${p.clubsJoined} club${p.clubsJoined == 1 ? '' : 's'} joined · '
                '${p.milestonesDone}/${p.milestonesTotal} milestones complete · '
                '${p.minutes.toStringAsFixed(0)}/${p.weeklyGoal} weekly minutes '
                '(${p.weeklyGoal == 0 ? 0 : ((p.minutes / p.weeklyGoal).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}% of goal).',
                style: C.body.copyWith(color: scheme.onSurface),
              ),
            ),
          ],
        ),
        const SizedBox(height: C.s16),
        if (p.mastery.isEmpty)
          _emptyNote(
              'No mastery records yet — mastery grows through Assess sessions.')
        else
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: dark ? C.darkLine : C.line),
              borderRadius: C.leaf(C.rMd, soft: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < p.mastery.length; i++)
                  _masteryRow(p.mastery[i], i == 0),
              ],
            ),
          ),
      ],
    );
  }

  Widget _masteryRow(ReportMastery m, bool first) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final levelColor = m.level >= 3
        ? C.mint
        : m.level >= 2
            ? C.blue
            : C.sun;
    final levelFg = m.level >= 3
        ? (dark ? C.mint : const Color(0xFF167E5B))
        : m.level >= 2
            ? (dark ? const Color(0xFFA0A0FF) : C.blue)
            : (dark ? C.sun : const Color(0xFF8C6200));
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: C.s14, vertical: C.s10),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: dark ? C.darkLine : C.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(m.concept,
                style: C.label.copyWith(
                    fontSize: 13.5, color: scheme.onSurface)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: C.s8, vertical: C.s4),
            decoration: BoxDecoration(
              color: levelColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(m.label,
                style: C.labelSm.copyWith(color: levelFg)),
          ),
          const SizedBox(width: C.s12),
          SizedBox(width: 90, child: _accuracyBar(m.accuracy)),
        ],
      ),
    );
  }

  // ---- 4 challenges

  Widget _buildChallenges() {
    return Column(
      children: [
        for (var i = 0; i < _report.challenges.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: C.s8),
            padding: const EdgeInsets.all(C.s12),
            decoration: BoxDecoration(
              color: _accent(i).withValues(alpha:0.08),
              borderRadius: C.leaf(C.rMd, soft: i % 4),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _accent(i).withValues(alpha:0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    switch (i % 3) {
                      0 => Icons.flag_rounded,
                      1 => Icons.psychology_alt_rounded,
                      _ => Icons.hourglass_top_rounded,
                    },
                    size: 16,
                    color: _accent(i),
                  ),
                ),
                const SizedBox(width: C.s10),
                Expanded(
                  child: Text(_report.challenges[i],
                      style: C.bodySm.copyWith(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? C.darkFg
                                  : C.inkSoft)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ---- 5 feedback

  Widget _buildFeedback() {
    if (_report.feedback.isEmpty) {
      return _emptyNote(
          'No confirmed mentor feedback yet — quotes appear once the mentor confirms a mark.');
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final verifiedColor = dark ? C.mint : const Color(0xFF167E5B);
    return Column(
      children: [
        for (final f in _report.feedback)
          Padding(
            padding: const EdgeInsets.only(bottom: C.s10),
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(C.rMd),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(C.s16),
                decoration: BoxDecoration(
                  color: dark ? C.darkCard : C.paper,
                  border: const Border(
                    left: BorderSide(color: C.blue, width: 4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\u201C${f.feedback}\u201D',
                      style: C.body.copyWith(
                        fontStyle: FontStyle.italic,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: C.s10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${f.club} · ${f.workTitle} · score ${f.score}/${f.scoreTotal}',
                            style: C.labelSm.copyWith(
                                color: scheme.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: C.s8),
                        Icon(Icons.verified_rounded,
                            size: 14, color: verifiedColor),
                        const SizedBox(width: C.s4),
                        Text(
                          'Confirmed ${DateFormatExt.day(f.confirmedAt)}',
                          style: C.labelSm.copyWith(color: verifiedColor),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ---- 6 next steps

  Widget _buildNextSteps() {
    return Container(
      padding: const EdgeInsets.all(C.s16),
      decoration: BoxDecoration(
        border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? C.darkLine
                : C.line),
        borderRadius: C.leaf(C.rMd, soft: 3),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _report.nextSteps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: C.s10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: C.blue.withValues(alpha:0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Text('${i + 1}',
                        style: C.labelSm.copyWith(color: C.blue)),
                  ),
                  const SizedBox(width: C.s10),
                  Expanded(
                    child: Text(_report.nextSteps[i],
                        style: C.bodySm.copyWith(
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? C.darkFg
                                : C.inkSoft)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---- footer

  Widget _buildFooter() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.only(top: C.s14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: dark ? C.darkLine : C.line),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 14, color: muted),
          const SizedBox(width: C.s6),
          Expanded(
            child: Text(
              'Private until shared by the learner. This report contains only what the learner chose to log.',
              style: C.labelSm.copyWith(color: muted),
            ),
          ),
          const SizedBox(width: C.s8),
          Text(_report.reportId, style: C.labelSm.copyWith(color: muted)),
        ],
      ),
    );
  }

  Widget _emptyNote(String msg) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: C.s8),
      child: Text(msg,
          style: C.bodySm.copyWith(fontStyle: FontStyle.italic, color: muted)),
    );
  }
}

// ------------------------------------------------------------- helpers

/// Small date formatting helpers (intl is available app-wide).
class DateFormatExt {
  DateFormatExt._();

  static String full(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}, '
        '${two(d.hour)}:${two(d.minute)}';
  }

  static String day(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

/// Draws the mastery progress ring.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.pct, required this.track});

  final double pct;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = pct >= 0.8
          ? C.mint
          : pct >= 0.55
              ? C.blue
              : C.sun;
    final sweep = 2 * 3.14159265 * pct.clamp(0.0, 1.0).toDouble();
    canvas.drawArc(rect, -3.14159265 / 2, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.pct != pct || old.track != track;
}
