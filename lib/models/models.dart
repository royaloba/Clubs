import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'tone.dart';

/// A user of the platform: student, mentor or parent/guardian.
///
/// The legacy "partner" role was removed. Company and school partners now
/// live in the Companies portal, not in the learner's account switcher.
/// Old rows that still say `partner` resolve to [student] rather than
/// crashing on a cold start.
enum UserRole { student, mentor, parent }

extension UserRoleX on UserRole {
  /// Parses a role name from the backend.
  static UserRole fromName(String? name) => switch (name) {
        'mentor' => UserRole.mentor,
        'parent' => UserRole.parent,
        _ => UserRole.student,
      };

  String get label => switch (this) {
        UserRole.student => 'Student',
        UserRole.mentor => 'Mentor',
        UserRole.parent => 'Parent',
      };

  bool get canMentor => this == UserRole.mentor;
  bool get isMinor => this == UserRole.student;
}

/// A person shown in the app — mentor, member, or the signed-in user.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.role,
    this.avatarSeed = 0,
    this.avatarUrl,
    this.headline,
    this.verified = false,
    this.tonne,
  });

  final String id;
  final String name;
  final UserRole role;
  final int avatarSeed;

  /// Remote avatar. When null the app draws a deterministic gradient avatar
  /// from [avatarSeed] — no network needed, so avatars work offline.
  final String? avatarUrl;
  final String? headline;
  final bool verified;
  final Tone? tonne;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  factory Person.fromJson(Map<String, dynamic> json) => Person(
        id: json['id'] as String? ?? '',
        name: json['display_name'] as String? ?? '',
        role: UserRoleX.fromName(json['role'] as String?),
        avatarUrl: json['avatar_url'] as String?,
        headline: json['headline'] as String?,
        verified: json['mentor_verified'] as bool? ?? false,
      );
}

/// A club = a small group with a mentor and a goal.
class Club {
  const Club({
    required this.id,
    required this.title,
    required this.focus,
    required this.mentor,
    required this.tone,
    required this.category,
    this.subjectCode,
    this.level = 'Beginner',
    this.weeks = 8,
    this.spotsLeft = 5,
    this.weeklyMinutes = 60,
    this.priceNaira = 0,
    this.currency = 'NGN',
    this.requirements = const [],
    this.tags = const [],
    this.isPaid = false,
    this.members = 12,
    this.maxMembers = 20,
    this.cover,
    this.rating = 4.8,
    this.students = 0,
    this.archived = false,
  });

  final String id;
  final String title;

  /// One-sentence description of what the club does.
  final String focus;
  final Person mentor;
  final Tone tone;
  final String category;
  final String? subjectCode;
  final String level;
  final int weeks;
  final int spotsLeft;
  final int weeklyMinutes;

  /// Price per term in minor units-aware naira (whole naira).
  final int priceNaira;
  final String currency;
  final List<String> requirements;
  final List<String> tags;

  /// True when joining requires payment.
  final bool isPaid;
  final int members;
  final int maxMembers;
  final String? cover;
  final double rating;
  final int students;
  final bool archived;

  bool get isFull => spotsLeft <= 0;
  bool get isFree => priceNaira <= 0;

  /// e.g. "₦3,500 / term" or "Free"
  String get priceLabel {
    if (isFree) return 'Free';
    final n = NumberFormat.simpleCurrency(name: '₦', decimalDigits: 0)
        .format(priceNaira)
        .replaceAll('\u00a0', ' ');
    return '$n / term';
  }

  double get fillRatio =>
      maxMembers == 0 ? 0 : (members / maxMembers).clamp(0.0, 1.0);

  factory Club.fromJson(Map<String, dynamic> json) {
    final maxM = json['max_members'] as int? ?? 40;
    final memCount = json['member_count'] as int? ?? 0;
    final mentorMap = json['mentor'] as Map<String, dynamic>?;
    final mentor = mentorMap != null
        ? Person.fromJson(mentorMap)
        : Person(
            id: json['mentor_id'] as String? ?? '',
            name: json['mentor_name'] as String? ?? 'Teacher',
            role: UserRole.mentor,
            avatarUrl: json['mentor_avatar'] as String?,
            headline: json['mentor_headline'] as String?,
            verified: json['mentor_verified'] as bool? ?? false,
          );
    return Club(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      focus: json['focus'] as String? ?? '',
      mentor: mentor,
      tone: ToneX.fromName(json['tone'] as String?),
      category: json['category'] as String? ?? 'General',
      subjectCode: json['subject_code'] as String?,
      level: json['level'] as String? ?? 'Beginner',
      weeks: json['weeks'] as int? ?? 8,
      spotsLeft: json['spots_left'] as int? ?? (maxM - memCount).clamp(0, maxM),
      weeklyMinutes: json['weekly_minutes'] as int? ?? 60,
      priceNaira: json['price_naira'] as int? ?? 0,
      isPaid: json['is_paid'] as bool? ?? false,
      requirements:
          (json['requirements'] as List<dynamic>?)?.cast<String>() ?? const [],
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      members: memCount,
      maxMembers: maxM,
      cover: json['cover_url'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      students: json['student_count'] as int? ?? memCount,
    );
  }
}

/// A learning milestone inside a club.
class Milestone {
  const Milestone({
    required this.id,
    required this.title,
    required this.mode,
    this.done = false,
    this.locked = false,
    this.progress = 0.0,
    this.estimatedMinutes = 10,
  });

  final String id;
  final String title;
  final Mode mode;
  final bool done;
  final bool locked;

  /// 0..1 for partially-complete work.
  final double progress;
  final int estimatedMinutes;
}

/// A ClubMaterial the mentor dropped into the club: a PDF, a slide deck, notes or
/// a video. The AI reads it and produces Tutor / Imagine / Assess content.
class ClubMaterial {
  const ClubMaterial({
    required this.id,
    required this.title,
    required this.kind,
    required this.uploadedAt,
    this.sizeLabel = '—',
    this.pageCount,
    this.durationSeconds,
    this.processed = false,
    this.processingProgress = 0,
    this.sections = const [],
    this.extractedText = '',
  });

  final String id;
  final String title;
  final MaterialKind kind;
  final DateTime uploadedAt;
  final String sizeLabel;
  final int? pageCount;
  final int? durationSeconds;
  final bool processed;
  final double processingProgress;

  /// AI-generated outline, one entry per concept found in the ClubMaterial.
  final List<String> sections;

  /// Extracted readable text shown in the Chat learning resources drawer.
  final String extractedText;

  factory ClubMaterial.fromJson(Map<String, dynamic> json) => ClubMaterial(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        kind: MaterialKindX.fromName(json['kind'] as String?),
        uploadedAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
        sizeLabel: json['size_label'] as String? ?? '—',
        pageCount: json['page_count'] as int?,
        durationSeconds: json['duration_seconds'] as int?,
        processed: json['status'] == 'ready',
        sections: (json['ai_outline'] as List<dynamic>?)?.cast<String>() ??
            const [],
        extractedText: json['extracted_text'] as String? ?? '',
      );
}

enum MaterialKind { document, slides, video, audio, notes, link }

extension MaterialKindX on MaterialKind {
  /// Parses a material kind from the backend.
  static MaterialKind fromName(String? name) => switch (name) {
        'slides' => MaterialKind.slides,
        'video' => MaterialKind.video,
        'audio' => MaterialKind.audio,
        'notes' => MaterialKind.notes,
        'link' => MaterialKind.link,
        _ => MaterialKind.document,
      };

  String get label => switch (this) {
        MaterialKind.document => 'Document',
        MaterialKind.slides => 'Slides',
        MaterialKind.video => 'Video',
        MaterialKind.audio => 'Audio',
        MaterialKind.notes => 'Notes',
        MaterialKind.link => 'Link',
      };

  IconData get icon => switch (this) {
        MaterialKind.document => Icons.description_rounded,
        MaterialKind.slides => Icons.slideshow_rounded,
        MaterialKind.video => Icons.play_circle_fill_rounded,
        MaterialKind.audio => Icons.graphic_eq_rounded,
        MaterialKind.notes => Icons.sticky_note_2_rounded,
        MaterialKind.link => Icons.link_rounded,
      };
}

/// One message in a club's group chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.sentAt,
    required this.text,
    this.fromAi = false,
    this.fromMentor = false,
    this.mode,
    this.materialId,
    this.attachments = const [],
    this.attachmentData = const {},
    this.answers = const [],
    this.delivery = Delivery.sent,
  });

  final String id;
  final String senderId;
  final String senderName;
  final DateTime sentAt;
  final String text;
  final bool fromAi;
  final bool fromMentor;

  /// Which learning mode produced this message, if any.
  final Mode? mode;
  final String? materialId;
  final List<String> attachments;

  /// Structured JSON attachment from Postgres (e.g., interactive Imagine scene card).
  final Map<String, dynamic> attachmentData;

  /// For Assess questions: the options the student picked.
  final List<String> answers;
  final Delivery delivery;

  bool get hasImagineScene => attachmentData['type'] == 'imagine_scene';
  String? get imagineSceneId => attachmentData['scene_id'] as String?;
  bool get hasIllustration =>
      attachmentData['type'] == 'illustration' &&
      (attachmentData['image_url'] as String? ?? '').isNotEmpty;
  String? get illustrationUrl => attachmentData['image_url'] as String?;
  String get illustrationCaption =>
      attachmentData['caption'] as String? ??
      attachmentData['topic'] as String? ??
      '';
  bool get isSideQuestion => attachmentData['scope'] == 'side';

  ChatMessage copyWith({Delivery? delivery}) => ChatMessage(
        id: id,
        senderId: senderId,
        senderName: senderName,
        sentAt: sentAt,
        text: text,
        fromAi: fromAi,
        fromMentor: fromMentor,
        mode: mode,
        materialId: materialId,
        attachments: attachments,
        attachmentData: attachmentData,
        answers: answers,
        delivery: delivery ?? this.delivery,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawAttachment = json['attachment'];
    final senderMap = json['sender'] as Map<String, dynamic>?;
    final senderName = (json['sender_name'] as String?)?.isNotEmpty == true
        ? json['sender_name'] as String
        : (senderMap?['display_name'] as String? ??
            ((json['is_ai'] as bool? ?? false) ? 'Lucy' : 'Member'));
    final senderRole = json['role'] as String? ?? senderMap?['role'] as String?;
    return ChatMessage(
      id: json['id'] as String? ?? '',
      senderId: json['sender_id'] as String? ?? '',
      senderName: senderName,
      sentAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      text: json['body'] as String? ?? '',
      fromAi: json['is_ai'] as bool? ?? false,
      fromMentor: senderRole == 'mentor',
      mode: ModeX.fromName(json['mode'] as String?),
      materialId: json['material_id'] as String?,
      attachmentData: rawAttachment is Map<String, dynamic>
          ? rawAttachment
          : const {},
    );
  }
}

enum Delivery { sending, sent, failed }

/// A completed piece of work that lands in the student's Logbook.
class LogEntry {
  const LogEntry({
    required this.id,
    required this.title,
    required this.clubId,
    required this.clubTitle,
    required this.completedAt,
    required this.mode,
    this.verifiedByMentor = false,
    this.mentorName,
    this.note,
    this.evidence,
    this.points = 0,
  });

  final String id;
  final String title;
  final String clubId;
  final String clubTitle;
  final DateTime completedAt;
  final Mode mode;
  final bool verifiedByMentor;
  final String? mentorName;
  final String? note;
  final String? evidence;
  final int points;

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        clubId: json['club_id'] as String? ?? '',
        clubTitle: json['club_title'] as String? ?? '',
        completedAt:
            DateTime.tryParse(json['completed_at'] as String? ?? '') ??
                DateTime.now(),
        mode: ModeX.fromName(json['mode'] as String?) ?? Mode.tutor,
        verifiedByMentor: json['verified_by'] != null,
        mentorName: json['mentor_name'] as String?,
        note: json['note'] as String?,
        points: json['points'] as int? ?? 0,
      );
}

/// One page of student work the mentor photographed and marked.
///
/// The important field is [confirmedAt]. Until it is set, the AI's marks are
/// a draft and [markOfRecord] is null. The app never lets an AI score become
/// the mark of record just because the screen was left open.
class Submission {
  const Submission({
    required this.id,
    required this.studentName,
    required this.assignment,
    required this.clubId,
    required this.clubTitle,
    required this.capturedAt,
    required this.aiMarks,
    required this.aiFeedback,
    this.teacherMarks = const [],
    this.teacherFeedback = '',
    this.confidence = 0,
    this.confirmedAt,
  });

  final String id;
  final String studentName;
  final String assignment;
  final String clubId;
  final String clubTitle;
  final DateTime capturedAt;

  /// The rubric the AI read from the page. One bool per rubric row.
  final List<bool> aiMarks;
  final String aiFeedback;
  final double confidence;

  /// The mentor's rubric. Empty until the mentor reviews the draft.
  final List<bool> teacherMarks;
  final String teacherFeedback;

  /// Null while the mark is still a draft.
  final DateTime? confirmedAt;

  bool get isConfirmed => confirmedAt != null;

  int get aiScore => aiMarks.where((m) => m).length;

  /// The only score a student, parent or school may treat as final.
  int? get markOfRecord => isConfirmed ? teacherMarks.where((m) => m).length : null;

  Submission copyWith({
    List<bool>? teacherMarks,
    String? teacherFeedback,
    DateTime? confirmedAt,
  }) =>
      Submission(
        id: id,
        studentName: studentName,
        assignment: assignment,
        clubId: clubId,
        clubTitle: clubTitle,
        capturedAt: capturedAt,
        aiMarks: aiMarks,
        aiFeedback: aiFeedback,
        teacherMarks: teacherMarks ?? this.teacherMarks,
        teacherFeedback: teacherFeedback ?? this.teacherFeedback,
        confidence: confidence,
        confirmedAt: confirmedAt ?? this.confirmedAt,
      );
}

/// A concept the student has partially or fully mastered.
class Mastery {
  const Mastery({
    required this.concept,
    required this.level,
    this.accuracy = 0,
    this.streak = 0,
    this.lastSeen,
  });

  final String concept;

  /// 0 = not started, 1 = learning, 2 = practising, 3 = mastered.
  final int level;
  final double accuracy;
  final int streak;
  final DateTime? lastSeen;

  static const labels = ['New', 'Learning', 'Practising', 'Mastered'];
  String get label => labels[level.clamp(0, 3)];

  static const levelUp = 3;
  static const levelStarted = 1;

  factory Mastery.fromJson(Map<String, dynamic> json) => Mastery(
        concept: json['concept'] as String? ?? '',
        level: json['level'] as int? ?? 0,
        accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
        streak: json['streak'] as int? ?? 0,
        lastSeen: DateTime.tryParse(json['last_seen_at'] as String? ?? ''),
      );
}

/// A streak / daily-goal tracker entry.
class DayProgress {
  const DayProgress({required this.date, required this.minutes, required this.done});
  final DateTime date;
  final int minutes;
  final bool done;
}

/// A bite-sized daily learning quest that rewards bonus XP without punishing
/// missed days (see `base plan.txt` Part 5.2).
class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.xpReward,
    required this.targetCount,
    this.currentCount = 0,
    this.clubId,
    this.mode = Mode.tutor,
    this.iconCode = 'bolt',
  });

  final String id;
  final String title;
  final String subtitle;
  final int xpReward;
  final int targetCount;
  final int currentCount;
  final String? clubId;
  final Mode mode;
  final String iconCode;

  bool get isDone => currentCount >= targetCount;

  double get progress =>
      targetCount <= 0 ? 1.0 : (currentCount / targetCount).clamp(0.0, 1.0);

  IconData get icon => switch (iconCode) {
        'book' || 'tutor' => Icons.auto_stories_rounded,
        'lab' || 'imagine' => Icons.auto_awesome_rounded,
        'quiz' || 'assess' => Icons.fact_check_rounded,
        'chat' => Icons.forum_rounded,
        'star' => Icons.star_rounded,
        'flame' => Icons.local_fire_department_rounded,
        _ => Icons.bolt_rounded,
      };

  DailyQuest copyWith({
    int? currentCount,
    String? clubId,
  }) =>
      DailyQuest(
        id: id,
        title: title,
        subtitle: subtitle,
        xpReward: xpReward,
        targetCount: targetCount,
        currentCount: currentCount ?? this.currentCount,
        clubId: clubId ?? this.clubId,
        mode: mode,
        iconCode: iconCode,
      );
}

/// Progression state for a stepping-stone node on a club's visual path.
enum PathNodeStatus { completed, active, locked }

/// One short, plain-English step inside a [PathNode] Tutor player.
class TutorStep {
  const TutorStep({
    required this.heading,
    required this.body,
    required this.prompt,
    required this.hint,
    this.visualSpec,
  });

  final String heading;
  final String body;
  final String prompt;
  final String hint;

  /// Optional lightweight diagram tag or JSON spec rendered via Canvas.
  final String? visualSpec;
}

/// A Duolingo-style stepping stone along a club's grounded learning path.
class PathNode {
  const PathNode({
    required this.id,
    required this.clubId,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.mode,
    this.status = PathNodeStatus.locked,
    this.xpReward = 25,
    this.isCheckpoint = false,
    this.steps = const [],
  });

  final String id;
  final String clubId;
  final int index;
  final String title;
  final String subtitle;
  final Mode mode;
  final PathNodeStatus status;
  final int xpReward;
  final bool isCheckpoint;
  final List<TutorStep> steps;

  bool get isCompleted => status == PathNodeStatus.completed;
  bool get isActive => status == PathNodeStatus.active;
  bool get isLocked => status == PathNodeStatus.locked;

  PathNode copyWith({
    PathNodeStatus? status,
    List<TutorStep>? steps,
  }) =>
      PathNode(
        id: id,
        clubId: clubId,
        index: index,
        title: title,
        subtitle: subtitle,
        mode: mode,
        status: status ?? this.status,
        xpReward: xpReward,
        isCheckpoint: isCheckpoint,
        steps: steps ?? this.steps,
      );
}

/// Audit record created whenever a student selects an explicit AI assist tier
/// (especially `AssistLevel.answer`, which is always visible to mentors).
class AssistEvent {
  const AssistEvent({
    required this.id,
    required this.clubId,
    required this.level,
    required this.topic,
    required this.at,
  });

  final String id;
  final String clubId;
  final String level;
  final String topic;
  final DateTime at;
}
