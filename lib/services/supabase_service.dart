import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../models/models.dart';
import '../models/production_models.dart';
import '../models/tone.dart';

/// Production Supabase client facade for Clubes.
///
/// Owns Auth (Email + Google OAuth PKCE), Postgres queries & verified RPCs,
/// Supabase Realtime WebSocket subscriptions, Storage uploads, and Gemini-backed
/// Edge Function invocations. Zero mock fallbacks.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser =>
      _initialized ? client.auth.currentUser : null;

  static Session? get currentSession =>
      _initialized ? client.auth.currentSession : null;

  static String? get currentUserId => currentUser?.id;

  static Future<void> initialize() async {
    if (_initialized || !AppConfig.hasSupabase) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _initialized = true;
  }

  // -------------------------------------------------------------------- Auth
  static Stream<AuthState> get authStateChanges =>
      _initialized ? client.auth.onAuthStateChange : const Stream.empty();

  /// Exact redirect URL for both OAuth and Email verification links.
  /// On Web: returns the live origin (e.g. `https://your-site.netlify.app/`)
  /// instead of `null`, preventing Supabase from falling back to `localhost:3000`.
  /// On Android/iOS: returns `app.clubes.clubes://login-callback`.
  static String get authRedirectUrl =>
      kIsWeb ? '${Uri.base.origin}/' : AppConfig.oauthRedirectUrl;

  /// Creates a confirmed account via the server-side `auth-register` Edge
  /// Function (avoiding Supabase's 2/hr default SMTP dropouts and silent
  /// duplicate-email no-ops) and immediately signs the user into a real session.
  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = displayName.trim();

    try {
      final res = await client.functions.invoke(
        'auth-register',
        body: {
          'email': cleanEmail,
          'password': password,
          'display_name': cleanName,
        },
      );
      if (res.status >= 400) {
        throw AuthException(_extractError(res.data));
      }
    } on FunctionException catch (e) {
      throw AuthException(_extractError(e.details ?? e.reasonPhrase));
    }

    return client.auth.signInWithPassword(
      email: cleanEmail,
      password: password,
    );
  }

  static Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    return client.auth.verifyOTP(
      type: OtpType.signup,
      email: email.trim(),
      token: token.trim(),
    );
  }

  static Future<void> resendConfirmationEmail(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: authRedirectUrl,
    );
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<bool> signInWithGoogle() async {
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: authRedirectUrl,
      // On Web: stay in same tab (preserves PKCE localStorage verifier cleanly).
      // On Android/iOS: in-app Custom Tab overlay (never kicks out to full Chrome)
      // and auto-closes straight back into MainActivity on callback.
      authScreenLaunchMode:
          kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppBrowserView,
    );
  }

  static Future<void> resetPassword(String email) async {
    await client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: authRedirectUrl,
    );
  }

  static Future<void> signOut() async {
    if (!_initialized) return;
    await client.auth.signOut();
  }

  // ---------------------------------------------------- Profile & Onboarding
  static Future<UserProfile?> fetchCurrentProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final row = await client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (row == null) return null;
    return UserProfile.fromJson(row);
  }

  static Future<TeacherVerification?> fetchTeacherVerification() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final row = await client
        .from('teacher_verifications')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    if (row == null) return null;
    return TeacherVerification.fromJson(row);
  }

  static Future<String?> uploadTeacherCredential({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    final uid = currentUserId;
    if (uid == null) return null;
    final clean = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_$clean';
    await client.storage.from('teacher-credentials').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return path;
  }

  static Future<UserProfile> completeOnboarding({
    required String displayName,
    required UserRole role,
    int? age,
    List<String> interests = const [],
    String? schoolCode,
    String? schoolName,
    String? headline,
    String? bio,
    String? institution,
    String? qualification,
    String? trcnId,
    int yearsExperience = 0,
    List<String> subjects = const [],
    String? credentialPath,
  }) async {
    final res = await client.rpc('complete_onboarding', params: {
      'p_display_name': displayName.trim(),
      'p_role': role.name,
      'p_age': age,
      'p_interests': interests,
      'p_school_code': schoolCode,
      'p_school_name': schoolName,
      'p_headline': headline,
      'p_bio': bio,
      'p_institution': institution,
      'p_qualification': qualification,
      'p_trcn_id': trcnId,
      'p_years_experience': yearsExperience,
      'p_subjects': subjects,
      'p_credential_path': credentialPath,
    });
    return UserProfile.fromJson(Map<String, dynamic>.from(res as Map));
  }

  static Future<void> updateProfileBasics({
    String? displayName,
    String? headline,
    String? bio,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    final patch = <String, dynamic>{};
    if (displayName != null && displayName.trim().isNotEmpty) {
      patch['display_name'] = displayName.trim();
    }
    if (headline != null) patch['headline'] = headline.trim();
    if (bio != null) patch['bio'] = bio.trim();
    if (patch.isEmpty) return;
    await client.from('profiles').update(patch).eq('id', uid);
  }

  // ----------------------------------------------------------- Parent / Child
  static Future<Map<String, dynamic>> linkChildByCode(String code) async {
    final res = await client.rpc('link_child_by_code', params: {
      'p_code': code.trim().toUpperCase(),
    });
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<void> setChildChatConsent({
    required String childId,
    required bool approved,
  }) async {
    await client.rpc('set_child_chat_consent', params: {
      'p_child_id': childId,
      'p_approved': approved,
    });
  }

  static Future<List<LinkedChild>> fetchLinkedChildren() async {
    final uid = currentUserId;
    if (uid == null) return const [];

    final links = await client
        .from('parent_child_links')
        .select('child_id')
        .eq('parent_id', uid);

    final childIds = (links as List)
        .map((r) => r['child_id'] as String)
        .toList();
    if (childIds.isEmpty) return const [];

    final profiles = await client
        .from('profiles')
        .select('id,display_name,age,age_band,guardian_approved,school_name')
        .inFilter('id', childIds);

    final results = <LinkedChild>[];
    for (final p in (profiles as List)) {
      final cid = p['id'] as String;
      final futures = await Future.wait<dynamic>([
        client
            .from('memberships')
            .select('club_id')
            .eq('user_id', cid)
            .isFilter('left_at', null),
        client.from('mastery').select().eq('student_id', cid),
        client
            .from('submissions')
            .select('*, assignment:assignments(title,club_id)')
            .eq('student_id', cid)
            .not('teacher_score', 'is', null)
            .order('marked_at', ascending: false)
            .limit(20),
        client
            .from('ai_uses')
            .select()
            .eq('student_id', cid)
            .order('created_at', ascending: false)
            .limit(25),
        client.rpc('get_my_assess_results', params: {'target_student': cid}),
      ]);

      final memRows = futures[0] as List;
      final masteryRows = futures[1] as List;
      final subRows = futures[2] as List;
      final aiRows = futures[3] as List;
      final assessRows = (futures[4] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      results.add(
        LinkedChild(
          id: cid,
          displayName: p['display_name'] as String? ?? 'Student',
          age: (p['age'] as num?)?.toInt() ?? 14,
          ageBand: p['age_band'] as String? ?? '13-15',
          guardianApproved: p['guardian_approved'] as bool? ?? false,
          schoolName: p['school_name'] as String?,
          clubIds: memRows.map((r) => r['club_id'] as String).toList(),
          mastery: masteryRows
              .map((r) => Mastery.fromJson(Map<String, dynamic>.from(r as Map)))
              .toList(),
          confirmedMarks: subRows.map((r) {
            final m = Map<String, dynamic>.from(r as Map);
            final a = m['assignment'] as Map<String, dynamic>?;
            final score = (m['teacher_score'] as num?)?.toInt() ?? 0;
            final aiScore = (m['ai_score'] as num?)?.toInt() ?? 0;
            return Submission(
              id: m['id'] as String? ?? '',
              studentName: p['display_name'] as String? ?? 'Student',
              assignment: a?['title'] as String? ?? 'Classwork',
              clubId: a?['club_id'] as String? ?? '',
              clubTitle: '',
              capturedAt:
                  DateTime.tryParse(m['created_at'] as String? ?? '') ??
                      DateTime.now(),
              aiMarks: List<bool>.generate(4, (i) => i < aiScore.clamp(0, 4)),
              aiFeedback: m['ai_feedback'] as String? ?? '',
              teacherMarks:
                  List<bool>.generate(4, (i) => i < score.clamp(0, 4)),
              teacherFeedback: m['teacher_feedback'] as String? ?? '',
              confidence: (m['ocr_confidence'] as num?)?.toDouble() ?? 0,
              confirmedAt: DateTime.tryParse(m['marked_at'] as String? ?? ''),
            );
          }).toList(),
          assistEvents: aiRows.map((r) {
            final m = Map<String, dynamic>.from(r as Map);
            return AssistEvent(
              id: m['id'] as String? ?? '',
              clubId: m['club_id'] as String? ?? '',
              level: m['assist_level'] as String? ?? 'guide',
              topic: m['topic_code'] as String? ?? (m['mode'] as String? ?? 'Chat'),
              at: DateTime.tryParse(m['created_at'] as String? ?? '') ??
                  DateTime.now(),
            );
          }).toList(),
          assessScores: assessRows,
        ),
      );
    }
    return results;
  }

  // ---------------------------------------------------------- Clubs & Joining
  static Future<List<Club>> fetchClubs() async {
    final rows = await client
        .from('club_cards')
        .select()
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => Club.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<List<String>> fetchMyClubIds() async {
    final uid = currentUserId;
    if (uid == null) return const [];
    final rows = await client
        .from('memberships')
        .select('club_id')
        .eq('user_id', uid)
        .isFilter('left_at', null);
    return (rows as List).map((r) => r['club_id'] as String).toList();
  }

  static Future<List<String>> fetchSavedClubIds() async {
    final uid = currentUserId;
    if (uid == null) return const [];
    final rows = await client
        .from('saved_clubs')
        .select('club_id')
        .eq('user_id', uid);
    return (rows as List).map((r) => r['club_id'] as String).toList();
  }

  static Future<void> joinFreeClub(String clubId) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Sign in required');
    await client.from('memberships').insert({
      'club_id': clubId,
      'user_id': uid,
      'role': 'member',
      'payment_state': 'not_required',
    });
  }

  static Future<void> leaveClub(String clubId) async {
    final uid = currentUserId;
    if (uid == null) return;
    await client
        .from('memberships')
        .update({'left_at': DateTime.now().toUtc().toIso8601String()})
        .eq('club_id', clubId)
        .eq('user_id', uid);
  }

  static Future<void> setSavedClub(String clubId, bool save) async {
    final uid = currentUserId;
    if (uid == null) return;
    if (save) {
      await client.from('saved_clubs').upsert({
        'user_id': uid,
        'club_id': clubId,
      });
    } else {
      await client
          .from('saved_clubs')
          .delete()
          .eq('user_id', uid)
          .eq('club_id', clubId);
    }
  }

  static Future<Map<String, dynamic>> completeDemoPayment({
    required String clubId,
    String? studentId,
    bool paidByParent = false,
  }) async {
    final res = await client.rpc('complete_demo_payment', params: {
      'p_club_id': clubId,
      'p_student_id': studentId,
      'p_paid_by_parent': paidByParent,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<Map<String, dynamic>> createClub({
    required String title,
    required String focus,
    required String category,
    String? subjectCode,
    required String tone,
    int weeks = 8,
    int weeklyMinutes = 60,
    int maxMembers = 40,
    bool isPaid = false,
    int priceNaira = 0,
    List<String> requirements = const [],
    List<String> tags = const [],
    List<String> subtopics = const [],
  }) async {
    final res = await client.rpc('create_club', params: {
      'p_title': title.trim(),
      'p_focus': focus.trim(),
      'p_category': category.trim(),
      'p_subject_code': subjectCode,
      'p_tone': tone,
      'p_weeks': weeks,
      'p_weekly_minutes': weeklyMinutes,
      'p_max_members': maxMembers,
      'p_is_paid': isPaid,
      'p_price_naira': isPaid ? priceNaira : 0,
      'p_requirements': requirements,
      'p_tags': tags,
      'p_subtopics': subtopics,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  static Future<String?> generateClubCover({
    required String clubId,
    required String title,
    required String focus,
  }) async {
    final res = await client.functions.invoke('ai-illustrate', body: {
      'club_id': clubId,
      'mode': 'cover',
      'title': title,
      'focus': focus,
    });
    final data = res.data;
    if (data is Map) return data['cover_url'] as String?;
    return null;
  }

  /// Generates a real-time educational illustration grounded in the club's
  /// material via `ai-illustrate` and optionally posts it directly into Chat.
  static Future<Map<String, dynamic>> generateConceptIllustration({
    required String clubId,
    required String topic,
    String? materialSnippet,
    bool postToChat = true,
    void Function(Map<String, dynamic>)? onUsage,
  }) async {
    final res = await client.functions.invoke('ai-illustrate', body: {
      'club_id': clubId,
      'mode': 'concept',
      'title': topic,
      'focus': materialSnippet ?? '',
      'post_to_chat': postToChat,
    });
    if (res.data is Map && (res.data as Map)['usage'] is Map) {
      onUsage?.call(Map<String, dynamic>.from((res.data as Map)['usage'] as Map));
    }
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    return Map<String, dynamic>.from(res.data as Map);
  }

  // ------------------------------------------------ Club Learning & Realtime
  static Future<List<ClubMaterial>> fetchMaterials(String clubId) async {
    final rows = await client
        .from('materials')
        .select('id,club_id,title,kind,storage_path,status,extracted_text,ai_outline,created_at')
        .eq('club_id', clubId)
        .order('created_at', ascending: false)
        .limit(20);
    return (rows as List)
        .map((r) => ClubMaterial.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<List<PathNode>> fetchClubPath(String clubId) async {
    final uid = currentUserId;
    final futures = await Future.wait<dynamic>([
      client
          .from('learning_objects')
          .select('id,club_id,mode,subtopic,title,body,sequence,status')
          .eq('club_id', clubId)
          .eq('status', 'published')
          .order('sequence', ascending: true)
          .limit(30),
      if (uid != null)
        client
            .from('lesson_progress')
            .select('learning_object_id')
            .eq('student_id', uid)
            .eq('club_id', clubId)
      else
        Future.value(<dynamic>[]),
    ]);

    final objects = futures[0] as List;
    final completedIds = (futures[1] as List)
        .map((r) => r['learning_object_id'] as String)
        .toSet();

    final nodes = <PathNode>[];
    var foundActive = false;
    for (var i = 0; i < objects.length; i++) {
      final row = Map<String, dynamic>.from(objects[i] as Map);
      final id = row['id'] as String;
      final body = row['body'] is Map<String, dynamic>
          ? row['body'] as Map<String, dynamic>
          : <String, dynamic>{};
      final rawSteps = (body['steps'] as List<dynamic>?) ?? const [];
      final steps = rawSteps.map((s) {
        final m = Map<String, dynamic>.from(s as Map);
        return TutorStep(
          heading: m['title'] as String? ?? 'Step',
          body: m['body'] as String? ?? '',
          prompt: m['question'] as String? ?? 'What did you notice?',
          hint: m['hint'] as String? ?? '',
        );
      }).toList();

      final isDone = completedIds.contains(id);
      final PathNodeStatus status;
      if (isDone) {
        status = PathNodeStatus.completed;
      } else if (!foundActive) {
        status = PathNodeStatus.active;
        foundActive = true;
      } else {
        status = PathNodeStatus.locked;
      }

      nodes.add(
        PathNode(
          id: id,
          clubId: clubId,
          index: i,
          title: (row['subtopic'] as String?)?.isNotEmpty == true
              ? row['subtopic'] as String
              : (row['title'] as String? ?? 'Lesson ${i + 1}'),
          subtitle: body['summary'] as String? ?? '',
          mode: ModeX.fromName(row['mode'] as String?) ?? Mode.tutor,
          status: status,
          xpReward: 0,
          isCheckpoint: row['mode'] == 'assess',
          steps: steps,
        ),
      );
    }
    return nodes;
  }

  static Future<void> markLessonComplete({
    required String clubId,
    required String learningObjectId,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    await client.from('lesson_progress').upsert({
      'student_id': uid,
      'club_id': clubId,
      'learning_object_id': learningObjectId,
    });
  }

  static Future<List<ChatMessage>> fetchMessages(String clubId) async {
    final rows = await client
        .from('messages')
        .select('id,club_id,sender_id,sender_name,body,mode,is_ai,attachment,created_at,sender:profiles(display_name,role)')
        .eq('club_id', clubId)
        .order('created_at', ascending: true)
        .limit(80);
    return (rows as List)
        .map((r) => ChatMessage.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<ChatMessage> sendChatMessage({
    required String clubId,
    required String text,
    required String senderName,
    Mode? mode,
    Map<String, dynamic>? attachment,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Sign in required');
    final row = await client
        .from('messages')
        .insert({
          'club_id': clubId,
          'sender_id': uid,
          'sender_name': senderName,
          'body': text,
          'mode': mode?.name,
          'is_ai': false,
          if (attachment != null && attachment.isNotEmpty) 'attachment': attachment,
        })
        .select()
        .single();
    return ChatMessage.fromJson(Map<String, dynamic>.from(row));
  }

  static Future<DailyAiUsage> fetchDailyAiUsage() async {
    try {
      final raw = await client.rpc('get_my_daily_ai_usage');
      if (raw is Map) {
        return DailyAiUsage.fromJson(Map<String, dynamic>.from(raw));
      }
    } catch (_) {}
    return const DailyAiUsage.full();
  }

  static Future<Map<String, dynamic>> askLucyChat({
    required String clubId,
    required String message,
    required Mode mode,
    required String assistLevel,
    String? subtopic,
    String questionScope = 'topic',
    String? materialTitle,
    void Function(Map<String, dynamic>)? onUsage,
  }) async {
    final res = await client.functions.invoke('ai-chat', body: {
      'club_id': clubId,
      'message': message,
      'mode': mode.name,
      'assist_level': assistLevel,
      'subtopic': subtopic ?? '',
      'question_scope': questionScope,
      if (materialTitle != null && materialTitle.isNotEmpty)
        'material_title': materialTitle,
    });
    if (res.data is Map && (res.data as Map)['usage'] is Map) {
      onUsage?.call(Map<String, dynamic>.from((res.data as Map)['usage'] as Map));
    }
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    return Map<String, dynamic>.from(res.data as Map);
  }

  // ------------------------------------------------ Imagine 3D/2D Interactive
  static Future<List<ImagineScene>> fetchImagineScenes(String clubId) async {
    final rows = await client
        .from('imagine_scenes')
        .select('id,club_id,subtopic,prompt,title,summary,engine,html_code,controls_hint,challenge_prompt,model_id,created_at')
        .eq('club_id', clubId)
        .order('created_at', ascending: false)
        .limit(12);
    return (rows as List)
        .map((r) => ImagineScene.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<ImagineScene?> fetchImagineSceneById(String sceneId) async {
    final row = await client
        .from('imagine_scenes')
        .select()
        .eq('id', sceneId)
        .maybeSingle();
    if (row == null) return null;
    return ImagineScene.fromJson(Map<String, dynamic>.from(row));
  }

  static Future<ImagineScene> generateImagineScene({
    required String clubId,
    required String subtopic,
    required String prompt,
    String engine = 'auto',
    String detailLevel = 'medium',
    bool postToChat = false,
    bool afterTutor = false,
    bool forceRegenerate = false,
    void Function(Map<String, dynamic>)? onUsage,
  }) async {
    final res = await client.functions.invoke('ai-imagine', body: {
      'club_id': clubId,
      'subtopic': subtopic,
      'prompt': prompt,
      'engine': engine,
      'detail_level': detailLevel,
      'post_to_chat': postToChat,
      'after_tutor': afterTutor,
      'force_regenerate': forceRegenerate,
    });
    if (res.data is Map && (res.data as Map)['usage'] is Map) {
      onUsage?.call(Map<String, dynamic>.from((res.data as Map)['usage'] as Map));
    }
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    final data = Map<String, dynamic>.from(res.data as Map);
    return ImagineScene.fromJson(
      Map<String, dynamic>.from(data['scene'] as Map),
    );
  }

  // ------------------------------------------------------- Real-Time Assess
  static Future<LiveAssessSession> generateRealtimeAssess({
    required String clubId,
    required String subtopic,
    int count = 5,
    void Function(Map<String, dynamic>)? onUsage,
  }) async {
    final res = await client.functions.invoke('ai-assess', body: {
      'club_id': clubId,
      'subtopic': subtopic,
      'count': count,
    });
    if (res.data is Map && (res.data as Map)['usage'] is Map) {
      onUsage?.call(Map<String, dynamic>.from((res.data as Map)['usage'] as Map));
    }
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    final data = Map<String, dynamic>.from(res.data as Map);
    final rawQs = (data['questions'] as List<dynamic>?) ?? const [];
    return LiveAssessSession(
      sessionId: data['session_id'] as String? ?? '',
      subtopic: data['subtopic'] as String? ?? subtopic,
      total: (data['total'] as num?)?.toInt() ?? rawQs.length,
      model: data['model'] as String? ?? 'gemini-3.8-flash',
      questions: rawQs
          .map((q) =>
              LiveAssessQuestion.fromJson(Map<String, dynamic>.from(q as Map)))
          .toList(),
    );
  }

  static Future<AssessAnswerVerdict> submitAssessAnswer({
    required String sessionId,
    required String questionId,
    required int selectedIndex,
    bool hintUsed = false,
  }) async {
    final res = await client.functions.invoke('assess-submit', body: {
      'session_id': sessionId,
      'question_id': questionId,
      'selected_index': selectedIndex,
      'hint_used': hintUsed,
    });
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    return AssessAnswerVerdict.fromJson(
      Map<String, dynamic>.from(res.data as Map),
    );
  }

  // ------------------------------------------------------ Teacher Operations
  static Future<Map<String, dynamic>> ingestMaterial({
    required String clubId,
    required String title,
    required String kind,
    String? extractedText,
    Uint8List? fileBytes,
    String? fileName,
    String? contentType,
  }) async {
    String? storagePath;
    if (fileBytes != null && fileName != null) {
      final clean = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      storagePath = '$clubId/${DateTime.now().millisecondsSinceEpoch}_$clean';
      await client.storage.from('club-materials').uploadBinary(
            storagePath,
            fileBytes,
            fileOptions: FileOptions(
              contentType: contentType ?? 'application/octet-stream',
              upsert: true,
            ),
          );
    }

    final res = await client.functions.invoke('ai-ingest', body: {
      'club_id': clubId,
      'title': title,
      'kind': kind,
      'storage_path': storagePath,
      'extracted_text': extractedText ?? '',
    });
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    return Map<String, dynamic>.from(res.data as Map);
  }

  static Future<void> publishLearningObjects(List<String> ids) async {
    if (ids.isEmpty) return;
    await client.from('learning_objects').update({
      'status': 'published',
      'published_at': DateTime.now().toUtc().toIso8601String(),
    }).inFilter('id', ids);
  }

  static Future<Map<String, dynamic>> transcribeAndDraftMark({
    Uint8List? photoBytes,
    String? noteText,
    required String assignmentTitle,
    List<String> rubric = const [],
    required int maxScore,
    String noteType = 'auto',
    String? submissionId,
    String mimeType = 'image/jpeg',
    void Function(Map<String, dynamic>)? onUsage,
  }) async {
    final res = await client.functions.invoke('ai-transcribe-grade', body: {
      'submission_id': submissionId,
      if (photoBytes != null) 'image_base64': base64Encode(photoBytes),
      if (noteText != null && noteText.trim().isNotEmpty) 'note_text': noteText.trim(),
      'mime_type': mimeType,
      'note_type': noteType,
      'assignment_title': assignmentTitle,
      if (rubric.isNotEmpty) 'rubric': rubric,
      'max_score': maxScore,
    });
    if (res.data is Map && (res.data as Map)['usage'] is Map) {
      onUsage?.call(Map<String, dynamic>.from((res.data as Map)['usage'] as Map));
    }
    if (res.status >= 400) {
      throw Exception(_extractError(res.data));
    }
    return Map<String, dynamic>.from(res.data as Map);
  }

  static Future<void> saveConfirmedTeacherMark({
    required String clubId,
    required String studentId,
    required String assignmentTitle,
    required String subjectCode,
    required int maxScore,
    required int aiScore,
    required String aiFeedback,
    required String transcript,
    required double ocrConfidence,
    required int teacherScore,
    required String teacherFeedback,
    Uint8List? photoBytes,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('Sign in required');

    // Find or create assignment for this club + title
    final existingAssign = await client
        .from('assignments')
        .select('id')
        .eq('club_id', clubId)
        .eq('title', assignmentTitle)
        .maybeSingle();

    final String assignmentId;
    if (existingAssign != null) {
      assignmentId = existingAssign['id'] as String;
    } else {
      final created = await client
          .from('assignments')
          .insert({
            'club_id': clubId,
            'created_by': uid,
            'title': assignmentTitle,
            'subject_code': subjectCode,
            'max_score': maxScore,
            'status': 'published',
          })
          .select('id')
          .single();
      assignmentId = created['id'] as String;
    }

    String? photoPath;
    if (photoBytes != null) {
      photoPath =
          '$studentId/$assignmentId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await client.storage.from('submissions-photos').uploadBinary(
            photoPath,
            photoBytes,
            fileOptions:
                const FileOptions(contentType: 'image/jpeg', upsert: true),
          );
    }

    await client.from('submissions').upsert(
      {
        'assignment_id': assignmentId,
        'student_id': studentId,
        'photo_path': photoPath,
        'transcript': transcript,
        'ocr_confidence': ocrConfidence,
        'ai_score': aiScore,
        'ai_feedback': aiFeedback,
        'teacher_score': teacherScore,
        'teacher_feedback': teacherFeedback,
        'marked_by': uid,
        'marked_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'marked',
      },
      onConflict: 'assignment_id,student_id',
    );
  }

  static Future<List<Person>> fetchClubRoster(String clubId) async {
    final rows = await client
        .from('memberships')
        .select('user_id, role, profile:profiles(id,display_name,role,avatar_url,headline,mentor_verified)')
        .eq('club_id', clubId)
        .eq('role', 'member')
        .isFilter('left_at', null);

    return (rows as List).map((r) {
      final p = r['profile'] as Map<String, dynamic>?;
      if (p != null) return Person.fromJson(p);
      return Person(
        id: r['user_id'] as String? ?? '',
        name: 'Student',
        role: UserRole.student,
      );
    }).toList();
  }

  static Future<List<ClubEscalation>> fetchClubEscalations(
    List<String> clubIds,
  ) async {
    if (clubIds.isEmpty) return const [];
    final rows = await client
        .from('escalations')
        .select('*, student:profiles(display_name)')
        .inFilter('club_id', clubIds)
        .eq('status', 'open')
        .order('created_at', ascending: false)
        .limit(30);

    return (rows as List).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      final student = m['student'] as Map<String, dynamic>?;
      return ClubEscalation(
        id: m['id'] as String? ?? '',
        clubId: m['club_id'] as String? ?? '',
        studentId: m['student_id'] as String? ?? '',
        studentName: student?['display_name'] as String? ?? 'Student',
        concept: m['concept'] as String? ?? '',
        reason: m['reason'] as String? ?? '',
        status: m['status'] as String? ?? 'open',
        createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  static Future<void> resolveEscalation(String escalationId) async {
    await client.from('escalations').update({
      'status': 'resolved',
      'resolved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', escalationId);
  }

  static Future<List<Mastery>> fetchMyMastery() async {
    final uid = currentUserId;
    if (uid == null) return const [];
    final rows = await client
        .from('mastery')
        .select()
        .eq('student_id', uid)
        .order('last_seen_at', ascending: false);
    return (rows as List)
        .map((r) => Mastery.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<List<AssistEvent>> fetchAssistEventsForClubs(
    List<String> clubIds,
  ) async {
    if (clubIds.isEmpty) return const [];
    final rows = await client
        .from('ai_uses')
        .select()
        .inFilter('club_id', clubIds)
        .order('created_at', ascending: false)
        .limit(40);
    return (rows as List).map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      return AssistEvent(
        id: m['id'] as String? ?? '',
        clubId: m['club_id'] as String? ?? '',
        level: m['assist_level'] as String? ?? 'guide',
        topic: m['topic_code'] as String? ?? (m['mode'] as String? ?? 'Chat'),
        at: DateTime.tryParse(m['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  static Future<void> submitMentorReview({
    required String clubId,
    required String mentorId,
    required int stars,
    required String comment,
    required UserRole role,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    await client.from('mentor_reviews').upsert(
      {
        'club_id': clubId,
        'mentor_id': mentorId,
        'reviewer_id': uid,
        'stars': stars.clamp(1, 5),
        'comment': comment.trim(),
        'reporter_role': role.name,
      },
      onConflict: 'club_id,reviewer_id',
    );
  }

  static Future<void> submitMentorReport({
    required String clubId,
    required String mentorId,
    required List<String> categories,
    required String comment,
    required UserRole role,
  }) async {
    final uid = currentUserId;
    if (uid == null) return;
    await client.from('mentor_reports').insert({
      'club_id': clubId,
      'mentor_id': mentorId,
      'reporter_id': uid,
      'categories': categories,
      'comment': comment.trim(),
      'reporter_role': role.name,
    });
  }

  // ------------------------------------------------------- Realtime Channels
  static RealtimeChannel subscribeClubChat({
    required String clubId,
    required void Function(ChatMessage message) onNewMessage,
  }) {
    final channel = client.channel('club-chat-$clubId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'club_id',
            value: clubId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isNotEmpty) {
              onNewMessage(ChatMessage.fromJson(row));
            }
          },
        )
        .subscribe();
    return channel;
  }

  static RealtimeChannel subscribeGlobalLiveChanges({
    required String userId,
    required VoidCallback onClubsChanged,
    required VoidCallback onProfileChanged,
    required VoidCallback onNotificationsChanged,
  }) {
    final channel = client.channel('live-user-$userId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'clubs',
          callback: (_) => onClubsChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'memberships',
          callback: (_) => onClubsChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'learning_objects',
          callback: (_) => onClubsChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (_) => onProfileChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'teacher_verifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onProfileChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onNotificationsChanged(),
        )
        .subscribe();
    return channel;
  }

  static Future<void> removeChannel(RealtimeChannel? channel) async {
    if (channel == null || !_initialized) return;
    try {
      await client.removeChannel(channel);
    } catch (_) {}
  }

  static String _extractError(dynamic data) {
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    return 'Request failed. Please check your connection and try again.';
  }
}
