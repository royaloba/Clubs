import 'models.dart';

/// Live interactive 3D (Three.js) or 2D (HTML5 Canvas) simulation stored in
/// `public.imagine_scenes` and rendered inside `InteractiveLabView`.
class ImagineScene {
  const ImagineScene({
    required this.id,
    required this.clubId,
    required this.subtopic,
    required this.prompt,
    required this.title,
    required this.summary,
    required this.engine,
    required this.htmlCode,
    required this.controlsHint,
    required this.challengePrompt,
    required this.modelId,
    required this.createdAt,
  });

  final String id;
  final String clubId;
  final String subtopic;
  final String prompt;
  final String title;
  final String summary;

  /// `'threejs'` or `'canvas2d'`
  final String engine;
  final String htmlCode;
  final String controlsHint;
  final String challengePrompt;
  final String modelId;
  final DateTime createdAt;

  bool get is3d => engine == 'threejs';

  factory ImagineScene.fromJson(Map<String, dynamic> json) => ImagineScene(
        id: json['id'] as String? ?? '',
        clubId: json['club_id'] as String? ?? '',
        subtopic: json['subtopic'] as String? ?? '',
        prompt: json['prompt'] as String? ?? '',
        title: json['title'] as String? ?? 'Interactive Lab',
        summary: json['summary'] as String? ?? '',
        engine: json['engine'] as String? ?? 'canvas2d',
        htmlCode: json['html_code'] as String? ?? '',
        controlsHint: json['controls_hint'] as String? ?? '',
        challengePrompt: json['challenge_prompt'] as String? ?? '',
        modelId: json['model_id'] as String? ?? 'gemini-3.1-pro-preview',
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );
}

/// Real-time AI-generated Assess question (answer key stays server-side).
class LiveAssessQuestion {
  const LiveAssessQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.hint,
    required this.explanation,
    required this.difficulty,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final String hint;
  final String explanation;
  final int difficulty;

  factory LiveAssessQuestion.fromJson(Map<String, dynamic> json) =>
      LiveAssessQuestion(
        id: json['id'] as String? ?? '',
        prompt: json['prompt'] as String? ?? '',
        options: (json['options'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        hint: json['hint'] as String? ?? '',
        explanation: json['explanation'] as String? ?? '',
        difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      );
}

class LiveAssessSession {
  const LiveAssessSession({
    required this.sessionId,
    required this.subtopic,
    required this.total,
    required this.model,
    required this.questions,
  });

  final String sessionId;
  final String subtopic;
  final int total;
  final String model;
  final List<LiveAssessQuestion> questions;
}

class AssessAnswerVerdict {
  const AssessAnswerVerdict({
    required this.correct,
    required this.correctIndex,
    required this.explanation,
    required this.masteryLevel,
    required this.accuracy,
    required this.needsHelp,
    required this.sessionScore,
    required this.total,
    required this.completed,
  });

  final bool correct;
  final int correctIndex;
  final String explanation;
  final int masteryLevel;
  final double accuracy;
  final bool needsHelp;
  final int sessionScore;
  final int total;
  final bool completed;

  factory AssessAnswerVerdict.fromJson(Map<String, dynamic> json) =>
      AssessAnswerVerdict(
        correct: json['correct'] as bool? ?? false,
        correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
        explanation: json['explanation'] as String? ?? '',
        masteryLevel: (json['mastery_level'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
        needsHelp: json['needs_help'] as bool? ?? false,
        sessionScore: (json['session_score'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        completed: json['completed'] as bool? ?? false,
      );
}

/// Teacher qualification record awaiting strict manual admin approval.
class TeacherVerification {
  const TeacherVerification({
    required this.userId,
    required this.institution,
    required this.highestQualification,
    required this.trcnOrLicenseId,
    required this.yearsExperience,
    required this.subjects,
    required this.bio,
    required this.status,
    this.credentialStoragePath,
    this.reviewNotes,
    this.reviewedAt,
  });

  final String userId;
  final String institution;
  final String highestQualification;
  final String trcnOrLicenseId;
  final int yearsExperience;
  final List<String> subjects;
  final String bio;
  final String status; // pending | under_review | verified | rejected
  final String? credentialStoragePath;
  final String? reviewNotes;
  final DateTime? reviewedAt;

  bool get isVerified => status == 'verified';
  bool get isPending => status == 'pending' || status == 'under_review';
  bool get isRejected => status == 'rejected';

  factory TeacherVerification.fromJson(Map<String, dynamic> json) =>
      TeacherVerification(
        userId: json['user_id'] as String? ?? '',
        institution: json['institution'] as String? ?? '',
        highestQualification: json['highest_qualification'] as String? ?? '',
        trcnOrLicenseId: json['trcn_or_license_id'] as String? ?? '',
        yearsExperience: (json['years_experience'] as num?)?.toInt() ?? 0,
        subjects:
            (json['subjects'] as List<dynamic>?)?.cast<String>() ?? const [],
        bio: json['bio'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        credentialStoragePath: json['credential_storage_path'] as String?,
        reviewNotes: json['review_notes'] as String?,
        reviewedAt: DateTime.tryParse(json['reviewed_at'] as String? ?? ''),
      );
}

/// A child linked to a parent account via `parent_child_links`.
class LinkedChild {
  const LinkedChild({
    required this.id,
    required this.displayName,
    required this.age,
    required this.ageBand,
    required this.guardianApproved,
    this.schoolName,
    this.clubIds = const [],
    this.mastery = const [],
    this.confirmedMarks = const [],
    this.assistEvents = const [],
    this.assessScores = const [],
  });

  final String id;
  final String displayName;
  final int age;
  final String ageBand;
  final bool guardianApproved;
  final String? schoolName;
  final List<String> clubIds;
  final List<Mastery> mastery;
  final List<Submission> confirmedMarks;
  final List<AssistEvent> assistEvents;
  final List<Map<String, dynamic>> assessScores;

  String get firstName => displayName.trim().split(' ').first;

  LinkedChild copyWith({
    bool? guardianApproved,
    List<String>? clubIds,
    List<Mastery>? mastery,
    List<Submission>? confirmedMarks,
    List<AssistEvent>? assistEvents,
    List<Map<String, dynamic>>? assessScores,
  }) =>
      LinkedChild(
        id: id,
        displayName: displayName,
        age: age,
        ageBand: ageBand,
        guardianApproved: guardianApproved ?? this.guardianApproved,
        schoolName: schoolName,
        clubIds: clubIds ?? this.clubIds,
        mastery: mastery ?? this.mastery,
        confirmedMarks: confirmedMarks ?? this.confirmedMarks,
        assistEvents: assistEvents ?? this.assistEvents,
        assessScores: assessScores ?? this.assessScores,
      );
}

/// Live escalation raised when a student gets stuck or triggers safety.
class ClubEscalation {
  const ClubEscalation({
    required this.id,
    required this.clubId,
    required this.studentId,
    required this.studentName,
    required this.concept,
    required this.reason,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String clubId;
  final String studentId;
  final String studentName;
  final String concept;
  final String reason;
  final String status;
  final DateTime createdAt;
}

/// Live profile loaded from `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.role,
    required this.age,
    required this.ageBand,
    required this.interests,
    required this.guardianApproved,
    required this.mentorVerified,
    required this.onboardingCompleted,
    this.parentLinkCode,
    this.headline,
    this.bio,
    this.avatarUrl,
    this.schoolCode,
    this.schoolName,
  });

  final String id;
  final String displayName;
  final UserRole role;
  final int age;
  final String ageBand;
  final List<String> interests;
  final bool guardianApproved;
  final bool mentorVerified;
  final bool onboardingCompleted;
  final String? parentLinkCode;
  final String? headline;
  final String? bio;
  final String? avatarUrl;
  final String? schoolCode;
  final String? schoolName;

  Person toPerson() => Person(
        id: id,
        name: displayName,
        role: role,
        avatarSeed: id.hashCode.abs() % 6,
        avatarUrl: avatarUrl,
        headline: headline,
        verified: mentorVerified,
      );

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String? ?? '',
        displayName: json['display_name'] as String? ?? 'Clubes Member',
        role: UserRoleX.fromName(json['role'] as String?),
        age: (json['age'] as num?)?.toInt() ?? 14,
        ageBand: json['age_band'] as String? ?? '13-15',
        interests:
            (json['interests'] as List<dynamic>?)?.cast<String>() ?? const [],
        guardianApproved: json['guardian_approved'] as bool? ?? false,
        mentorVerified: json['mentor_verified'] as bool? ?? false,
        onboardingCompleted: json['onboarding_completed'] as bool? ?? false,
        parentLinkCode: json['parent_link_code'] as String?,
        headline: json['headline'] as String?,
        bio: json['bio'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        schoolCode: json['school_code'] as String?,
        schoolName: json['school_name'] as String?,
      );
}

/// Daily AI usage snapshot returned by `get_my_daily_ai_usage` and AI Edge
/// Functions. Surfaces only a clean 0..1 remaining ratio for the fluid meter
/// (never exposing raw dollar limits to learners).
class DailyAiUsage {
  const DailyAiUsage({
    required this.remainingRatio,
    required this.remainingPct,
    this.chatToday = 0,
    this.imagineToday = 0,
    this.assessToday = 0,
    this.limitReached = false,
    this.resetsAt,
  });

  const DailyAiUsage.full()
      : remainingRatio = 1.0,
        remainingPct = 100,
        chatToday = 0,
        imagineToday = 0,
        assessToday = 0,
        limitReached = false,
        resetsAt = null;

  final double remainingRatio;
  final int remainingPct;
  final int chatToday;
  final int imagineToday;
  final int assessToday;
  final bool limitReached;
  final DateTime? resetsAt;

  String get refillLabel {
    final reset = resetsAt;
    if (reset == null) return 'Refills daily';
    final diff = reset.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 'Refilling soon';
    if (diff.inHours >= 1) return 'Refills in ${diff.inHours}h';
    final mins = diff.inMinutes.clamp(1, 59);
    return 'Refills in ${mins}m';
  }

  factory DailyAiUsage.fromJson(Map<String, dynamic> json) {
    final ratio = ((json['remaining_ratio'] as num?)?.toDouble() ?? 1.0)
        .clamp(0.0, 1.0);
    return DailyAiUsage(
      remainingRatio: ratio,
      remainingPct: (json['remaining_pct'] as num?)?.toInt() ??
          (ratio * 100).round().clamp(0, 100),
      chatToday: (json['chat_today'] as num?)?.toInt() ?? 0,
      imagineToday: (json['imagine_today'] as num?)?.toInt() ?? 0,
      assessToday: (json['assess_today'] as num?)?.toInt() ?? 0,
      limitReached: json['limit_reached'] as bool? ?? (ratio <= 0),
      resetsAt: DateTime.tryParse(json['resets_at'] as String? ?? ''),
    );
  }
}
