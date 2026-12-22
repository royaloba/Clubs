import 'package:flutter/material.dart';

import 'models.dart';
import 'tone.dart';

// ---------------------------------------------------------------------------
// Mentor accountability
// ---------------------------------------------------------------------------

/// Why a mentor was flagged. Kept as an enum so the safety queue can be
/// filtered without free-text parsing.
enum MentorReportCategory { unresponsive, poorExplanation, lateGrading, other }

extension MentorReportCategoryX on MentorReportCategory {
  String get label => switch (this) {
        MentorReportCategory.unresponsive => 'Unresponsive',
        MentorReportCategory.poorExplanation => 'Poor Explanation',
        MentorReportCategory.lateGrading => 'Late Grading',
        MentorReportCategory.other => 'Other',
      };

  IconData get icon => switch (this) {
        MentorReportCategory.unresponsive => Icons.notifications_off_outlined,
        MentorReportCategory.poorExplanation => Icons.question_mark_rounded,
        MentorReportCategory.lateGrading => Icons.schedule_rounded,
        MentorReportCategory.other => Icons.flag_outlined,
      };
}

/// A 1-5 star review of a mentor, left by a learner or parent inside a club.
class MentorReview {
  const MentorReview({
    required this.id,
    required this.clubId,
    required this.mentorId,
    required this.mentorName,
    required this.reviewerName,
    required this.stars,
    required this.createdAt,
    this.comment = '',
    this.reporterRole = UserRole.student,
  });

  final String id;
  final String clubId;
  final String mentorId;
  final String mentorName;
  final String reviewerName;
  final int stars;
  final String comment;
  final DateTime createdAt;
  final UserRole reporterRole;

  Map<String, dynamic> toJson() => {
        'id': id,
        'club_id': clubId,
        'mentor_id': mentorId,
        'reviewer_name': reviewerName,
        'stars': stars,
        'comment': comment,
        'reporter_role': reporterRole.name,
        'created_at': createdAt.toIso8601String(),
      };

  factory MentorReview.fromJson(Map<String, dynamic> json) => MentorReview(
        id: json['id'] as String? ?? '',
        clubId: json['club_id'] as String? ?? '',
        mentorId: json['mentor_id'] as String? ?? '',
        mentorName: json['mentor_name'] as String? ?? '',
        reviewerName: json['reviewer_name'] as String? ?? '',
        stars: (json['stars'] as num? ?? 0).toInt().clamp(1, 5),
        comment: json['comment'] as String? ?? '',
        reporterRole: UserRoleX.fromName(json['reporter_role'] as String?),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}

/// A flag raised against an underperforming mentor. Reports go to the
/// club's mentor/safety queue, never to a student DM (AGENTS.md).
class MentorReport {
  const MentorReport({
    required this.id,
    required this.clubId,
    required this.mentorId,
    required this.mentorName,
    required this.createdAt,
    this.categories = const [],
    this.comment = '',
    this.reporterRole = UserRole.student,
    this.status = 'open',
  });

  final String id;
  final String clubId;
  final String mentorId;
  final String mentorName;
  final List<MentorReportCategory> categories;
  final String comment;
  final UserRole reporterRole;
  final String status;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'club_id': clubId,
        'mentor_id': mentorId,
        'categories': categories.map((c) => c.name).toList(),
        'comment': comment,
        'reporter_role': reporterRole.name,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };
}

// ---------------------------------------------------------------------------
// Profile stats and PDF work outlines
// ---------------------------------------------------------------------------

/// Per-club level progression. The Profile badge shows no aggregate level;
/// tapping it opens a list of these.
class ClubLevelProgress {
  const ClubLevelProgress({
    required this.clubId,
    required this.clubTitle,
    required this.level,
    required this.progress,
    required this.points,
    required this.modulesDone,
    required this.modulesTotal,
  });

  final String clubId;
  final String clubTitle;
  final int level;
  final double progress;
  final int points;
  final int modulesDone;
  final int modulesTotal;
}

/// Points grouped by the club that awarded them.
class ClubPoints {
  const ClubPoints({
    required this.clubId,
    required this.clubTitle,
    required this.points,
    required this.entries,
  });

  final String clubId;
  final String clubTitle;
  final int points;
  final int entries;
}

/// Everything needed to render one club's section of a PDF work outline.
class ClubWorkOutline {
  const ClubWorkOutline({
    required this.clubId,
    required this.clubTitle,
    required this.mentorName,
    required this.level,
    required this.modules,
    required this.logEntries,
    required this.submissions,
    required this.points,
  });

  final String clubId;
  final String clubTitle;
  final String mentorName;
  final int level;
  final List<String> modules;
  final List<LogEntry> logEntries;
  final List<Submission> submissions;
  final int points;

  int get verifiedCount =>
      logEntries.where((e) => e.verifiedByMentor).length;

  /// Only the mentor's confirmed mark counts (AGENTS.md).
  double? get averageScore {
    final marks = submissions
        .where((s) => s.isConfirmed)
        .map((s) => s.markOfRecord)
        .whereType<int>()
        .toList();
    if (marks.isEmpty) return null;
    return marks.reduce((a, b) => a + b) / marks.length;
  }

  List<String> get mentorFeedback => [
        ...logEntries
            .where((e) => e.note != null && e.note!.trim().isNotEmpty)
            .map((e) => e.note!.trim()),
        ...submissions
            .where((s) =>
                s.isConfirmed && s.teacherFeedback.trim().isNotEmpty)
            .map((s) => s.teacherFeedback.trim()),
      ];
}

// ---------------------------------------------------------------------------
// Companies portal
// ---------------------------------------------------------------------------

/// A company-sponsored club / virtual internship track.
class CompanyTrack {
  const CompanyTrack({
    required this.id,
    required this.company,
    required this.title,
    required this.summary,
    required this.skills,
    required this.clubId,
    required this.durationWeeks,
    this.openings = 0,
    this.sponsored = true,
    this.remote = true,
  });

  final String id;
  final String company;
  final String title;
  final String summary;
  final List<String> skills;
  final String clubId;
  final int durationWeeks;
  final int openings;
  final bool sponsored;
  final bool remote;
}

/// A candidate on the recruiter leaderboard. Scores come only from verified
/// work and confirmed mentor marks, never from an AI draft.
class TalentCandidate {
  const TalentCandidate({
    required this.id,
    required this.name,
    required this.clubId,
    required this.clubTitle,
    required this.score,
    required this.verifiedWork,
    required this.level,
    required this.points,
    required this.topSkill,
  });

  final String id;
  final String name;
  final String clubId;
  final String clubTitle;
  final double score;
  final int verifiedWork;
  final int level;
  final int points;
  final String topSkill;
}

// ---------------------------------------------------------------------------
// Kids portal and Legal
// ---------------------------------------------------------------------------

class KidsTrack {
  const KidsTrack({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.tone,
    this.ageRange = '6-12',
    this.clubId,
  });

  final String id;
  final String title;
  final String summary;
  final IconData icon;
  final Tone tone;
  final String ageRange;
  final String? clubId;
}

class LegalSection {
  const LegalSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.paragraphs,
    this.lastUpdated = '1 November 2026',
  });

  final String id;
  final String title;
  final IconData icon;
  final List<String> paragraphs;
  final String lastUpdated;
}

/// A trending self-learner topic shown on the Request a Topic CTA.
class TrendingTopic {
  const TrendingTopic({
    required this.title,
    required this.track,
    this.requests = 0,
  });

  final String title;
  final String track;
  final int requests;
}
