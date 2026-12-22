import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/portal.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import 'assessment_service.dart';
import 'report_download_stub.dart'
    if (dart.library.io) 'report_download_io.dart'
    if (dart.library.html) 'report_download_web.dart';

export 'report_download_stub.dart'
    if (dart.library.io) 'report_download_io.dart'
    if (dart.library.html) 'report_download_web.dart';

/// One logged learning activity, flattened for the report.
class ReportActivity {
  const ReportActivity({
    required this.title,
    required this.club,
    required this.date,
    required this.modeLabel,
    required this.modeIcon,
    required this.verified,
    required this.points,
  });

  final String title;
  final String club;
  final DateTime date;
  final String modeLabel;
  final IconData modeIcon;
  final bool verified;
  final int points;
}

/// One assessment session summary.
class ReportAssessment {
  const ReportAssessment({
    required this.concept,
    required this.total,
    required this.correct,
    required this.accuracy,
    required this.misconceptions,
    required this.mentorActions,
    required this.generatedAt,
  });

  final String concept;
  final int total;
  final int correct;
  final double accuracy;
  final List<String> misconceptions;
  final List<String> mentorActions;
  final DateTime generatedAt;
}

/// One mastery row.
class ReportMastery {
  const ReportMastery({
    required this.concept,
    required this.level,
    required this.label,
    required this.accuracy,
  });

  final String concept;
  final int level;
  final String label;
  final double accuracy;
}

/// The progress block of the report.
class ReportProgress {
  const ReportProgress({
    required this.clubsJoined,
    required this.milestonesDone,
    required this.milestonesTotal,
    required this.minutes,
    required this.weeklyGoal,
    required this.mastery,
    required this.overallPct,
  });

  final int clubsJoined;
  final int milestonesDone;
  final int milestonesTotal;
  final double minutes;
  final int weeklyGoal;
  final List<ReportMastery> mastery;

  /// 0..100 overall readiness across all tracked concepts.
  final double overallPct;
}

/// One confirmed piece of mentor feedback.
class ReportFeedback {
  const ReportFeedback({
    required this.club,
    required this.workTitle,
    required this.score,
    required this.scoreTotal,
    required this.feedback,
    required this.confirmedAt,
  });

  final String club;
  final String workTitle;
  final int score;
  final int scoreTotal;
  final String feedback;
  final DateTime confirmedAt;
}

/// An immutable snapshot of a learner's journey, ready to export.
class LearningReport {
  const LearningReport({
    required this.learnerName,
    required this.learnerInitials,
    required this.age,
    required this.generatedAt,
    required this.periodLabel,
    required this.reportId,
    required this.activities,
    required this.assessments,
    required this.progress,
    required this.challenges,
    required this.feedback,
    required this.nextSteps,
  });

  final String learnerName;
  final String learnerInitials;
  final int age;
  final DateTime generatedAt;
  final String periodLabel;
  final String reportId;
  final List<ReportActivity> activities;
  final List<ReportAssessment> assessments;
  final ReportProgress progress;
  final List<String> challenges;
  final List<ReportFeedback> feedback;
  final List<String> nextSteps;

  int get totalPoints =>
      activities.fold(0, (sum, a) => sum + a.points);

  int get verifiedCount => activities.where((a) => a.verified).length;

  double get avgAccuracy {
    final scored = assessments.where((a) => a.total > 0).toList();
    if (scored.isEmpty) return 0;
    return scored.fold<double>(0, (s, a) => s + a.accuracy) / scored.length;
  }
}

/// Builds the exportable learning-process report from live app state and
/// renders it as a print-ready HTML document or clean Markdown.
class LearningReportService {
  static final LearningReportService shared = LearningReportService._();
  LearningReportService._();

  static final DateFormat _df = DateFormat('d MMM yyyy');
  static final DateFormat _dfFull = DateFormat('d MMM yyyy, HH:mm');

  // ------------------------------------------------------------- build

  LearningReport build(AppState state) {
    final now = DateTime.now();

    // --- activities
    final activities = <ReportActivity>[];
    for (final e in state.logEntries) {
      activities.add(ReportActivity(
        title: e.title,
        club: e.clubTitle,
        date: e.completedAt,
        modeLabel: e.mode.label,
        modeIcon: e.mode.icon,
        verified: e.verifiedByMentor,
        points: e.points,
      ));
    }
    activities.sort((a, b) => b.date.compareTo(a.date));

    // --- assessments (read-only view over AssessmentService history)
    final assessments = <ReportAssessment>[];
    for (final r in AssessmentService.shared.history) {
      final misconceptions = <String>[];
      for (final res in r.results) {
        final m = res.misconception.trim();
        if (m.isEmpty) continue;
        if (!misconceptions.any((e) => e.toLowerCase() == m.toLowerCase())) {
          misconceptions.add(m);
        }
      }
      assessments.add(ReportAssessment(
        concept: r.concept,
        total: r.results.length,
        correct: r.correctCount,
        accuracy: r.accuracy,
        misconceptions: misconceptions,
        mentorActions: List<String>.from(r.mentorActions),
        generatedAt: r.generatedAt,
      ));
    }

    // --- progress
    final masteryRows = state.mastery
        .map((m) => ReportMastery(
              concept: m.concept,
              level: m.level.clamp(0, 3).toInt(),
              label: m.label,
              accuracy: m.accuracy.clamp(0.0, 1.0).toDouble(),
            ))
        .toList()
      ..sort((a, b) => b.accuracy.compareTo(a.accuracy));

    final overall = masteryRows.isEmpty
        ? state.clubProgress * 100
        : masteryRows.fold<double>(0, (s, m) => s + m.accuracy) /
                masteryRows.length *
                100;

    final progress = ReportProgress(
      clubsJoined: state.myClubs.length,
      milestonesDone: state.milestones.where((m) => m.done).length,
      milestonesTotal: state.milestones.length,
      minutes: state.weekMinutes,
      weeklyGoal: state.weeklyGoal,
      mastery: masteryRows,
      overallPct: overall.clamp(0.0, 100.0).toDouble(),
    );

    // --- challenges: low mastery + misconception tags + unconfirmed work
    final challenges = <String>[];
    for (final m in masteryRows) {
      if (m.accuracy < 0.55 || m.level <= 1) {
        challenges.add(
            'Still building confidence in "${m.concept}" (${(m.accuracy * 100).toStringAsFixed(0)}% accuracy, ${m.label.toLowerCase()})');
      }
    }
    for (final a in assessments) {
      for (final t in a.misconceptions.take(2)) {
        final c =
            'Recurring pattern in ${a.concept}: $t';
        if (!challenges.any((e) => e.toLowerCase() == c.toLowerCase())) {
          challenges.add(c);
        }
      }
    }
    final drafts = state.submissions.where((s) => !s.isConfirmed).length;
    if (drafts > 0) {
      challenges.add(
          '$drafts piece${drafts == 1 ? '' : 's'} of work still awaiting mentor confirmation');
    }
    if (challenges.isEmpty) {
      challenges.add(
          'No significant challenges recorded this period — steady progress across all tracked concepts.');
    }

    // --- mentor feedback: confirmed submissions only (a draft is not a mark)
    final feedback = <ReportFeedback>[];
    for (final s in state.confirmedSubmissions) {
      final text =
          s.teacherFeedback.trim().isNotEmpty ? s.teacherFeedback : s.aiFeedback;
      feedback.add(ReportFeedback(
        club: s.clubTitle,
        workTitle: s.assignment,
        score: s.markOfRecord ?? s.aiScore,
        scoreTotal: s.teacherMarks.isNotEmpty
            ? s.teacherMarks.length
            : s.aiMarks.length,
        feedback: text.trim(),
        confirmedAt: s.confirmedAt!,
      ));
    }
    feedback.sort((a, b) => b.confirmedAt.compareTo(a.confirmedAt));

    // --- next steps: mentor actions + derived coaching steps
    final nextSteps = <String>[];
    for (final a in assessments) {
      for (final action in a.mentorActions) {
        if (!nextSteps
            .any((e) => e.toLowerCase() == action.toLowerCase())) {
          nextSteps.add(action);
        }
      }
    }
    final remaining = progress.milestonesTotal - progress.milestonesDone;
    if (remaining > 0) {
      nextSteps.add(
          'Complete the $remaining remaining milestone${remaining == 1 ? '' : 's'} across joined clubs');
    }
    if (progress.minutes < progress.weeklyGoal) {
      final left = (progress.weeklyGoal - progress.minutes).round();
      nextSteps.add(
          'Log $left more minutes this week to reach the ${progress.weeklyGoal}-minute goal');
    }
    if (drafts > 0) {
      nextSteps.add(
          'Ask the mentor to review and confirm the $drafts pending submission${drafts == 1 ? '' : 's'}');
    }
    if (nextSteps.isEmpty) {
      nextSteps.add(
          'Keep the momentum — try one fresh Assess session on a mastered concept to lock it in');
    }

    // --- period label
    DateTime? earliest;
    for (final a in activities) {
      if (earliest == null || a.date.isBefore(earliest)) earliest = a.date;
    }
    for (final f in feedback) {
      if (earliest == null || f.confirmedAt.isBefore(earliest)) {
        earliest = f.confirmedAt;
      }
    }
    final periodLabel = earliest == null
        ? 'All time'
        : '${_df.format(earliest)} – ${_df.format(now)}';

    final id =
        'CLR-${DateFormat('yyyyMMdd').format(now)}-${(state.user.initials).toUpperCase()}';

    return LearningReport(
      learnerName: state.user.name.trim().isEmpty
          ? 'Learner'
          : state.user.name.trim(),
      learnerInitials: state.user.initials,
      age: state.age,
      generatedAt: now,
      periodLabel: periodLabel,
      reportId: id,
      activities: activities,
      assessments: assessments,
      progress: progress,
      challenges: challenges.take(6).toList(),
      feedback: feedback,
      nextSteps: nextSteps.take(6).toList(),
    );
  }

  // ------------------------------------------------------------- filename

  String suggestedFilename([String ext = 'html']) =>
      'clubes-learning-report-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.$ext';

  // ------------------------------------------------------------- HTML

  String buildHtml(LearningReport r) {
    final b = StringBuffer();
    b.writeln('<!DOCTYPE html>');
    b.writeln('<html lang="en"><head><meta charset="utf-8">');
    b.writeln(
        '<meta name="viewport" content="width=device-width, initial-scale=1">');
    b.writeln('<title>Learning Report — ${_esc(r.learnerName)}</title>');
    b.writeln('<style>');
    b.writeln('@page { size: A4; margin: 16mm; }');
    b.writeln('''
* { box-sizing: border-box; margin: 0; padding: 0; }
body { font-family: 'Segoe UI', 'Helvetica Neue', Arial, sans-serif; color: #15152E;
  background: #F6F7FF; font-size: 12.5px; line-height: 1.5; }
.page { max-width: 820px; margin: 24px auto; background: #fff; padding: 0 0 32px;
  box-shadow: 0 10px 40px rgba(21,21,46,.12); }
.cover { background: linear-gradient(135deg, #15152E 0%, #262A6B 100%);
  color: #fff; padding: 40px 44px 34px; }
.cover-top { display: flex; align-items: center; justify-content: space-between; margin-bottom: 26px; }
.badge { display: inline-block; background: rgba(255,255,255,.14); border: 1px solid rgba(255,255,255,.3);
  color: #fff; font-size: 10.5px; font-weight: 700; letter-spacing: .8px; text-transform: uppercase;
  padding: 5px 12px; border-radius: 999px; }
.cover h1 { font-size: 30px; font-weight: 800; letter-spacing: -0.5px; line-height: 1.15; margin-bottom: 6px; }
.cover .sub { color: #A9ABCB; font-size: 13px; }
.cover .meta { margin-top: 18px; color: #C9CBEE; font-size: 11.5px; }
.cover .meta span { margin-right: 18px; }
.body { padding: 30px 44px 0; }
.kpis { display: flex; gap: 12px; margin: -46px 44px 26px; position: relative; z-index: 2; }
.kpi { flex: 1; background: #fff; border: 1px solid #E1E2F0; border-radius: 14px; padding: 14px 16px;
  box-shadow: 0 4px 14px rgba(21,21,46,.08); }
.kpi .num { font-size: 22px; font-weight: 800; letter-spacing: -0.4px; }
.kpi .lbl { font-size: 10.5px; font-weight: 700; letter-spacing: .6px; text-transform: uppercase;
  color: #5B5B78; margin-top: 2px; }
h2.sec-title { font-size: 17px; font-weight: 800; letter-spacing: -0.2px; margin: 30px 0 4px;
  display: flex; align-items: center; gap: 10px; break-after: avoid; }
h2.sec-title .n { display: inline-flex; align-items: center; justify-content: center; width: 26px; height: 26px;
  border-radius: 8px; background: #3B3BF5; color: #fff; font-size: 13px; flex: none; }
.sec-desc { color: #5B5B78; font-size: 11.5px; margin: 0 0 14px 36px; }
table { width: 100%; border-collapse: collapse; margin-top: 6px; }
th { text-align: left; font-size: 10px; font-weight: 700; letter-spacing: .7px; text-transform: uppercase;
  color: #5B5B78; padding: 8px 10px; border-bottom: 2px solid #E1E2F0; }
td { padding: 9px 10px; border-bottom: 1px solid #E1E2F0; font-size: 12px; vertical-align: middle; }
tr { break-inside: avoid; }
.tag { display: inline-block; font-size: 10.5px; font-weight: 700; padding: 3px 9px;
  border-radius: 999px; margin: 2px 4px 2px 0; }
.tag.ok { background: #CFF7E7; color: #0C5B3C; }
.tag.warn { background: #FFF0B8; color: #6B5300; }
.tag.pink { background: #FFDAE8; color: #8C2450; }
.tag.blue { background: #DDE0FF; color: #262A9E; }
.bar { background: #E6E7F3; border-radius: 999px; height: 8px; width: 100%; overflow: hidden; }
.bar > div { height: 100%; border-radius: 999px; }
.acc-cell { display: flex; align-items: center; gap: 8px; min-width: 130px; }
.acc-num { font-weight: 700; font-size: 11.5px; width: 36px; text-align: right; flex: none; }
.card { border: 1px solid #E1E2F0; border-radius: 14px; padding: 16px 18px; margin-bottom: 12px;
  break-inside: avoid; }
.challenge { display: flex; gap: 12px; align-items: flex-start; padding: 12px 0;
  border-bottom: 1px solid #E1E2F0; break-inside: avoid; }
.challenge:last-child { border-bottom: none; }
.dot { width: 12px; height: 12px; border-radius: 50%; flex: none; margin-top: 4px; }
blockquote { border-left: 4px solid #3B3BF5; background: #F6F7FF; border-radius: 0 12px 12px 0;
  padding: 14px 18px; margin-bottom: 12px; break-inside: avoid; }
blockquote .fb { font-size: 13px; font-style: italic; color: #15152E; margin-bottom: 8px; }
blockquote .who { font-size: 11px; color: #5B5B78; font-weight: 700; }
ol.steps { margin: 6px 0 0 22px; }
ol.steps li { padding: 7px 0; border-bottom: 1px dashed #E1E2F0; font-size: 12.5px; break-inside: avoid; }
ol.steps li:last-child { border-bottom: none; }
.ring-row { display: flex; align-items: center; gap: 26px; margin: 8px 0 16px; }
.ring-cap { font-size: 11.5px; color: #5B5B78; max-width: 380px; }
.footer { margin: 36px 44px 0; padding: 14px 0 0; border-top: 1px solid #E1E2F0;
  color: #5B5B78; font-size: 10.5px; display: flex; justify-content: space-between; gap: 12px; }
.pagebreak { break-before: page; }
.empty { color: #5B5B78; font-style: italic; padding: 14px 0; }
@media print { .page { box-shadow: none; margin: 0; max-width: none; }
  .kpis { margin-left: 0; margin-right: 0; } body { background: #fff; } }''');
    b.writeln('</style></head><body>');
    b.writeln('<div class="page">');

    // ---- cover
    b.writeln('<div class="cover">');
    b.writeln('<div class="cover-top">');
    b.writeln(_markSvg());
    b.writeln('<span class="badge">Shareable report</span>');
    b.writeln('</div>');
    b.writeln('<h1>${_esc(r.learnerName)}&rsquo;s Learning Journey</h1>');
    b.writeln(
        '<div class="sub">Learning Process Report &middot; age ${r.age} &middot; ${_esc(r.periodLabel)}</div>');
    b.writeln('<div class="meta">');
    b.writeln('<span>Generated ${_esc(_dfFull.format(r.generatedAt))}</span>');
    b.writeln('<span>Report ID ${_esc(r.reportId)}</span>');
    b.writeln('<span>Clubes</span>');
    b.writeln('</div></div>');

    // ---- KPI strip
    b.writeln('<div class="kpis">');
    _kpi(b, '${r.activities.length}', 'Activities logged');
    _kpi(b, '${r.verifiedCount}', 'Mentor verified');
    _kpi(b, '${(r.avgAccuracy * 100).toStringAsFixed(0)}%', 'Avg accuracy');
    _kpi(b, r.progress.minutes.toStringAsFixed(0), 'Minutes this week');
    b.writeln('</div>');

    b.writeln('<div class="body">');

    // ---- 1 activities
    b.writeln(
        '<h2 class="sec-title"><span class="n">1</span>Learning journey</h2>');
    b.writeln('<p class="sec-desc">Every activity the learner logged, newest first.</p>');
    if (r.activities.isEmpty) {
      b.writeln('<p class="empty">No activities logged in this period yet.</p>');
    } else {
      b.writeln(
          '<table><tr><th>Activity</th><th>Club</th><th>Mode</th><th>Date</th><th>Status</th><th style="text-align:right">Points</th></tr>');
      for (final a in r.activities) {
        b.writeln('<tr><td><strong>${_esc(a.title)}</strong></td>');
        b.writeln('<td>${_esc(a.club)}</td>');
        b.writeln('<td><span class="tag blue">${_esc(a.modeLabel)}</span></td>');
        b.writeln('<td>${_esc(_df.format(a.date))}</td>');
        b.writeln('<td>${a.verified
            ? '<span class="tag ok">Verified</span>'
            : '<span class="tag warn">Pending</span>'}</td>');
        b.writeln('<td style="text-align:right;font-weight:700">${a.points}</td></tr>');
      }
      b.writeln('</table>');
    }

    // ---- 2 assessments
    b.writeln(
        '<h2 class="sec-title"><span class="n">2</span>Assessment results</h2>');
    b.writeln('<p class="sec-desc">Accuracy per concept, with the misconceptions each session surfaced.</p>');
    if (r.assessments.isEmpty) {
      b.writeln('<p class="empty">No assessment sessions recorded yet.</p>');
    } else {
      b.writeln(
          '<table><tr><th>Concept</th><th>Questions</th><th>Accuracy</th><th>Surfaced misconceptions</th></tr>');
      for (final a in r.assessments) {
        final pct = (a.accuracy * 100).round();
        final color = pct >= 80
            ? '#3BBF8E'
            : pct >= 55
                ? '#FFCF33'
                : '#FF6FA5';
        b.writeln('<tr><td><strong>${_esc(a.concept)}</strong></td>');
        b.writeln('<td>${a.correct}/${a.total}</td>');
        b.writeln(
            '<td><div class="acc-cell"><div class="bar"><div style="width:$pct%;background:$color"></div></div>'
            '<span class="acc-num">$pct%</span></div></td>');
        if (a.misconceptions.isEmpty) {
          b.writeln('<td><span class="tag ok">None observed</span></td>');
        } else {
          b.writeln('<td>${a.misconceptions
              .map((m) => '<span class="tag pink">${_esc(m)}</span>')
              .join('')}</td>');
        }
        b.writeln('</tr>');
      }
      b.writeln('</table>');
    }

    // ---- 3 progress
    b.writeln('<div class="pagebreak"></div>');
    b.writeln(
        '<h2 class="sec-title"><span class="n">3</span>Progress &amp; skill mastery</h2>');
    b.writeln('<p class="sec-desc">Overall readiness and per-concept mastery levels.</p>');
    final p = r.progress;
    final weeklyPct =
        p.weeklyGoal == 0 ? 0 : (p.minutes / p.weeklyGoal).clamp(0.0, 1.0);
    b.writeln('<div class="ring-row">');
    b.writeln(_ringSvg(p.overallPct));
    b.writeln(
        '<div class="ring-cap"><strong>${p.clubsJoined} club${p.clubsJoined == 1 ? '' : 's'}</strong> joined &middot; '
        '<strong>${p.milestonesDone}/${p.milestonesTotal}</strong> milestones complete &middot; '
        '<strong>${p.minutes.toStringAsFixed(0)}/${p.weeklyGoal}</strong> weekly minutes '
        '(${(weeklyPct * 100).toStringAsFixed(0)}% of goal).</div>');
    b.writeln('</div>');
    if (p.mastery.isEmpty) {
      b.writeln('<p class="empty">No mastery records yet — mastery grows as the learner works through Assess sessions.</p>');
    } else {
      b.writeln(
          '<table><tr><th>Concept</th><th>Level</th><th>Accuracy</th></tr>');
      for (final m in p.mastery) {
        final pct = (m.accuracy * 100).round();
        final color = m.level >= 3
            ? '#3BBF8E'
            : m.level >= 2
                ? '#3B3BF5'
                : '#FFCF33';
        b.writeln('<tr><td><strong>${_esc(m.concept)}</strong></td>');
        b.writeln('<td><span class="tag ${m.level >= 3
            ? 'ok'
            : m.level >= 2
                ? 'blue'
                : 'warn'}">${_esc(m.label)}</span></td>');
        b.writeln(
            '<td><div class="acc-cell"><div class="bar"><div style="width:$pct%;background:$color"></div></div>'
            '<span class="acc-num">$pct%</span></div></td></tr>');
      }
      b.writeln('</table>');
    }

    // ---- 4 challenges
    b.writeln(
        '<h2 class="sec-title"><span class="n">4</span>Challenges &amp; how we&rsquo;re addressing them</h2>');
    b.writeln('<p class="sec-desc">Honest notes on what is hard right now, and the plan for each.</p>');
    final colors = ['#FF6FA5', '#FFCF33', '#3B3BF5', '#5FDDB0', '#FF6FA5', '#FFCF33'];
    b.writeln('<div class="card">');
    for (var i = 0; i < r.challenges.length; i++) {
      b.writeln('<div class="challenge"><div class="dot" style="background:${colors[i % colors.length]}"></div>');
      b.writeln('<div><strong>${_esc(r.challenges[i])}</strong>');
      if (i < r.nextSteps.length) {
        b.writeln(
            '<div style="color:#5B5B78;font-size:11.5px;margin-top:3px">Addressing it: ${_esc(r.nextSteps[i])}</div>');
      }
      b.writeln('</div></div>');
    }
    b.writeln('</div>');

    // ---- 5 mentor feedback
    b.writeln(
        '<h2 class="sec-title"><span class="n">5</span>Mentor feedback</h2>');
    b.writeln('<p class="sec-desc">Confirmed feedback on marked work — every quote below is the mark of record.</p>');
    if (r.feedback.isEmpty) {
      b.writeln('<p class="empty">No confirmed mentor feedback yet. Feedback appears here once the mentor confirms a mark.</p>');
    } else {
      for (final f in r.feedback) {
        b.writeln('<blockquote>');
        b.writeln('<div class="fb">&ldquo;${_esc(f.feedback)}&rdquo;</div>');
        b.writeln(
            '<div class="who">${_esc(f.club)} &middot; ${_esc(f.workTitle)} &middot; score ${f.score}/${f.scoreTotal} &middot; '
            '<span class="tag ok">Confirmed ${_esc(_df.format(f.confirmedAt))}</span></div>');
        b.writeln('</blockquote>');
      }
    }

    // ---- 6 next steps
    b.writeln(
        '<h2 class="sec-title"><span class="n">6</span>Recommended next steps</h2>');
    b.writeln('<p class="sec-desc">Suggested focus for the coming weeks, drawn from mentor actions and progress data.</p>');
    b.writeln('<div class="card"><ol class="steps">');
    for (final s in r.nextSteps) {
      b.writeln('<li>${_esc(s)}</li>');
    }
    b.writeln('</ol></div>');

    b.writeln('</div>'); // body

    // ---- footer
    b.writeln('<div class="footer">');
    b.writeln(
        '<div>Private until shared by the learner. This report contains only what the learner chose to log.</div>');
    b.writeln('<div style="white-space:nowrap">${_esc(r.reportId)} &middot; Clubes</div>');
    b.writeln('</div>');

    b.writeln('</div></body></html>');
    return b.toString();
  }

  void _kpi(StringBuffer b, String num, String lbl) {
    b.writeln(
        '<div class="kpi"><div class="num">$num</div><div class="lbl">${_esc(lbl)}</div></div>');
  }

  /// The three-circle Clubes mark as inline SVG.
  String _markSvg() {
    return '<svg width="46" height="36" viewBox="0 0 38 30" xmlns="http://www.w3.org/2000/svg">'
        '<circle cx="13" cy="11" r="8.5" fill="#3B3BF5" opacity="0.92"/>'
        '<circle cx="25" cy="11" r="8.5" fill="#FF6FA5" opacity="0.92"/>'
        '<circle cx="19" cy="20" r="8.5" fill="#FFCF33" opacity="0.92"/>'
        '</svg>';
  }

  String _ringSvg(double pct) {
    const radius = 46.0;
    const circ = 2 * 3.14159265 * radius;
    final off = circ * (1 - pct / 100);
    final color = pct >= 80
        ? '#3BBF8E'
        : pct >= 55
            ? '#3B3BF5'
            : '#FFCF33';
    return '<svg width="120" height="120" viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
        '<circle cx="60" cy="60" r="$radius" fill="none" stroke="#E1E2F0" stroke-width="12"/>'
        '<circle cx="60" cy="60" r="$radius" fill="none" stroke="$color" stroke-width="12" '
        'stroke-linecap="round" stroke-dasharray="${circ.toStringAsFixed(1)}" '
        'stroke-dashoffset="${off.toStringAsFixed(1)}" transform="rotate(-90 60 60)"/>'
        '<text x="60" y="58" text-anchor="middle" font-size="20" font-weight="800" fill="#15152E" '
        'font-family="Segoe UI, Arial, sans-serif">${pct.toStringAsFixed(0)}%</text>'
        '<text x="60" y="76" text-anchor="middle" font-size="9" fill="#5B5B78" '
        'letter-spacing="1">MASTERY</text>'
        '</svg>';
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  // ------------------------------------------------------------- Markdown

  String buildMarkdown(LearningReport r) {
    final b = StringBuffer();
    b.writeln('# ${r.learnerName} — Learning Process Report');
    b.writeln();
    b.writeln(
        '**Report ID:** ${r.reportId}  |  **Generated:** ${_dfFull.format(r.generatedAt)}  |  **Period:** ${r.periodLabel}');
    b.writeln(
        '**Learner:** ${r.learnerName} (${r.learnerInitials}), age ${r.age}');
    b.writeln();

    b.writeln('## Overview');
    b.writeln();
    b.writeln('| Activities | Mentor verified | Avg accuracy | Minutes this week | Overall mastery |');
    b.writeln('|---:|---:|---:|---:|---:|');
    b.writeln('| ${r.activities.length} | ${r.verifiedCount} | '
        '${(r.avgAccuracy * 100).toStringAsFixed(0)}% | '
        '${r.progress.minutes.toStringAsFixed(0)} | '
        '${r.progress.overallPct.toStringAsFixed(0)}% |');
    b.writeln();

    b.writeln('## 1. Learning journey');
    b.writeln();
    if (r.activities.isEmpty) {
      b.writeln('_No activities logged in this period yet._');
    } else {
      b.writeln('| Activity | Club | Mode | Date | Status | Points |');
      b.writeln('|---|---|---|---|---|---:|');
      for (final a in r.activities) {
        b.writeln('| ${a.title} | ${a.club} | ${a.modeLabel} | '
            '${_df.format(a.date)} | ${a.verified ? 'Verified' : 'Pending'} | ${a.points} |');
      }
    }
    b.writeln();

    b.writeln('## 2. Assessment results');
    b.writeln();
    if (r.assessments.isEmpty) {
      b.writeln('_No assessment sessions recorded yet._');
    } else {
      for (final a in r.assessments) {
        b.writeln(
            '- **${a.concept}** — ${a.correct}/${a.total} correct '
            '(${(a.accuracy * 100).toStringAsFixed(0)}% accuracy)');
        if (a.misconceptions.isNotEmpty) {
          b.writeln(
              '  - Misconceptions surfaced: ${a.misconceptions.join('; ')}');
        }
      }
    }
    b.writeln();

    b.writeln('## 3. Progress & skill mastery');
    b.writeln();
    b.writeln(
        '${r.progress.clubsJoined} club(s) joined · ${r.progress.milestonesDone}/${r.progress.milestonesTotal} milestones · '
        '${r.progress.minutes.toStringAsFixed(0)}/${r.progress.weeklyGoal} weekly minutes.');
    b.writeln();
    if (r.progress.mastery.isNotEmpty) {
      b.writeln('| Concept | Level | Accuracy |');
      b.writeln('|---|---|---:|');
      for (final m in r.progress.mastery) {
        b.writeln('| ${m.concept} | ${m.label} | ${(m.accuracy * 100).toStringAsFixed(0)}% |');
      }
    } else {
      b.writeln('_No mastery records yet._');
    }
    b.writeln();

    b.writeln('## 4. Challenges & how we\'re addressing them');
    b.writeln();
    for (final c in r.challenges) {
      b.writeln('- $c');
    }
    b.writeln();

    b.writeln('## 5. Mentor feedback');
    b.writeln();
    if (r.feedback.isEmpty) {
      b.writeln('_No confirmed mentor feedback yet._');
    } else {
      for (final f in r.feedback) {
        b.writeln(
            '> "${f.feedback}"  \n> — ${f.club} · ${f.workTitle} · score ${f.score}/${f.scoreTotal} · '
            'Confirmed ${_df.format(f.confirmedAt)}');
        b.writeln();
      }
    }

    b.writeln('## 6. Recommended next steps');
    b.writeln();
    var i = 1;
    for (final s in r.nextSteps) {
      b.writeln('${i++}. $s');
    }
    b.writeln();
    b.writeln('---');
    b.writeln(
        '_Private until shared by the learner. This report contains only what the learner chose to log._');
    return b.toString();
  }

  // ------------------------------------------------------------- export

  /// Saves the HTML via the platform channel; on unsupported platforms it
  /// returns a guidance message instead of a path.
  Future<String> exportHtml(LearningReport r) =>
      saveReportFile(suggestedFilename('html'), buildHtml(r));

  // ---------------------------------------------------- club outline (MD)

  /// A per-club Markdown fallback of the PDF work outline: modules, completed
  /// work, confirmed mentor marks (mark of record only) and mentor feedback.
  /// Unconfirmed AI drafts are listed without a score, never as final marks.
  String buildClubOutlineMarkdown(
    List<ClubWorkOutline> outlines,
    String learnerName,
  ) {
    final name = learnerName.trim().isEmpty ? 'Learner' : learnerName.trim();
    final b = StringBuffer();
    b.writeln('# $name — Club work outline');
    b.writeln();
    b.writeln('**Generated:** ${_dfFull.format(DateTime.now())}');
    b.writeln();
    if (outlines.isEmpty) {
      b.writeln('_No club work recorded yet._');
      return b.toString();
    }
    for (final o in outlines) {
      b.writeln('## ${o.clubTitle}');
      b.writeln();
      b.writeln(
          'Mentor: ${o.mentorName} · Level ${o.level} · ${o.points} points · '
          '${o.verifiedCount} verified activities');
      b.writeln();
      if (o.modules.isNotEmpty) {
        b.writeln('### Modules covered');
        b.writeln();
        for (final m in o.modules) {
          b.writeln('- $m');
        }
        b.writeln();
      }
      if (o.logEntries.isNotEmpty) {
        b.writeln('### Completed work');
        b.writeln();
        b.writeln('| Activity | Date | Points | Status |');
        b.writeln('|---|---|---:|---|');
        for (final e in o.logEntries) {
          b.writeln(
              '| ${e.title} | ${_df.format(e.completedAt)} | ${e.points} | '
              '${e.verifiedByMentor ? 'Verified' : 'Pending'} |');
        }
        b.writeln();
      }
      final confirmed = o.submissions
          .where((s) => s.isConfirmed && s.markOfRecord != null)
          .toList()
        ..sort((a, b2) => b2.confirmedAt!.compareTo(a.confirmedAt!));
      if (confirmed.isNotEmpty) {
        b.writeln('### Confirmed mentor marks (mark of record)');
        b.writeln();
        for (final s in confirmed) {
          final total = s.teacherMarks.isEmpty
              ? s.aiMarks.length
              : s.teacherMarks.length;
          b.writeln(
              '- **${s.assignment}** — score ${s.markOfRecord}/$total · '
              'confirmed ${_df.format(s.confirmedAt!)}');
          if (s.teacherFeedback.trim().isNotEmpty) {
            b.writeln('  - "${s.teacherFeedback.trim()}"');
          }
        }
        b.writeln();
      }
      final drafts = o.submissions.where((s) => !s.isConfirmed).length;
      if (drafts > 0) {
        b.writeln(
            '_$drafts AI draft${drafts == 1 ? '' : 's'} — pending teacher '
            'confirmation; drafts carry no mark of record._');
        b.writeln();
      }
      if (o.mentorFeedback.isNotEmpty) {
        b.writeln('### Mentor feedback');
        b.writeln();
        for (final f in o.mentorFeedback) {
          b.writeln('- "$f"');
        }
        b.writeln();
      }
      b.writeln('---');
      b.writeln();
    }
    return b.toString();
  }
}
