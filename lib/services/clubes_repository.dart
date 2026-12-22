import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../models/models.dart';
import '../models/tone.dart';
import 'ai_service.dart';
import 'backend_gateway.dart';

/// Repository over the Clubes backend.
///
/// When `AppConfig.hasSupabase` is true, every call routes through
/// [BackendGateway] (Supabase PostgREST `/rest/v1/*` and Edge Functions
/// `/functions/v1/ai-chat`, `/functions/v1/ai-ingest`,
/// `/functions/v1/assess-submit`, `/functions/v1/ai-illustrate`).
/// When Supabase is not configured, calls fall back cleanly to the configured
/// REST endpoint or local offline behaviour without changing any widget code.
class ClubesRepository {
  ClubesRepository({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  /// True once Supabase is configured. Callers keep their local fallback
  /// until then; see [BackendGateway].
  bool get isSupabase => BackendGateway.isSupabase;

  Future<List<Club>> fetchClubs({
    String? category,
    String? query,
    bool paidOnly = false,
    bool hasSpace = false,
  }) async {
    if (isSupabase) {
      final params = <String, String>{
        'select': '*',
        'order': 'member_count.desc',
      };
      if (category != null && category != 'All' && category.isNotEmpty) {
        params['category'] = 'eq.$category';
      }
      if (paidOnly) {
        params['is_paid'] = 'eq.true';
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().replaceAll(',', ' ');
        params['or'] =
            '(title.ilike.*$q*,focus.ilike.*$q*,category.ilike.*$q*)';
      }

      final rows = await BackendGateway.select('club_cards', query: params);
      final clubs = rows.map(_clubFromCardRow).toList(growable: false);
      if (hasSpace) {
        return clubs.where((c) => !c.isFull).toList(growable: false);
      }
      return clubs;
    }

    final uri = Uri.parse('$baseUrl/v1/clubs').replace(queryParameters: {
      if (category != null && category != 'All') 'category': category,
      if (query != null && query.isNotEmpty) 'q': query,
      if (paidOnly) 'paid': '1',
      if (hasSpace) 'space': '1',
    });

    final res = await _client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );
    if (res.statusCode != 200) {
      throw ClubesException('Could not load clubs (${res.statusCode})');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => Club.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<Club> fetchClub(String id) async {
    if (isSupabase) {
      final rows = await BackendGateway.select(
        'club_cards',
        query: {'select': '*', 'id': 'eq.$id', 'limit': '1'},
      );
      if (rows.isEmpty) {
        throw const ClubesException('Could not load that club');
      }
      return _clubFromCardRow(rows.first);
    }

    final res = await _client.get(Uri.parse('$baseUrl/v1/clubs/$id'));
    if (res.statusCode != 200) {
      throw const ClubesException('Could not load that club');
    }
    return Club.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// The messages a student can see in a club, newest last.
  Future<List<ChatMessage>> fetchMessages(String clubId) async {
    if (isSupabase) {
      final rows = await BackendGateway.select(
        'messages',
        query: {
          'select':
              'id,club_id,sender_id,body,mode,is_ai,material_id,created_at,sender:profiles(display_name,role)',
          'club_id': 'eq.$clubId',
          'order': 'created_at.asc',
          'limit': '250',
        },
      );
      return rows.map(_messageFromSupabaseRow).toList(growable: false);
    }

    final res =
        await _client.get(Uri.parse('$baseUrl/v1/clubs/$clubId/messages'));
    if (res.statusCode != 200) {
      throw const ClubesException('Could not load the chat');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<void> sendMessage({
    required String clubId,
    required String body,
    Mode? mode,
    String? materialId,
    String? clientMsgId,
  }) async {
    if (isSupabase) {
      final ok = await BackendGateway.syncMessage(
        clubId: clubId,
        body: body,
        mode: mode?.name,
        materialId: materialId,
        clientMsgId: clientMsgId,
      );
      if (!ok) {
        throw const ClubesException('Message did not send');
      }
      return;
    }

    final res = await _client.post(
      Uri.parse('$baseUrl/v1/clubs/$clubId/messages'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'body': body,
        'mode': mode?.name,
        'material_id': materialId,
        'client_msg_id': ?clientMsgId,
      }),
    );
    if (res.statusCode >= 400) {
      throw const ClubesException('Message did not send');
    }
  }

  /// Ask the AI to turn material into a full learning set.
  Future<GeneratedContent> generate({
    required String materialId,
    required Mode mode,
    required int studentLevel,
    List<String> studentConcepts = const [],
  }) async {
    if (isSupabase) {
      final data = await BackendGateway.invokeFunction('ai-ingest', {
        'material_id': materialId,
        'mode': mode.name,
        'student_level': studentLevel,
        'student_concepts': studentConcepts,
      });
      if (data == null) {
        throw const ClubesException('The AI could not build that lesson yet');
      }
      final payload = data['content'] ?? data;
      final parsed = AiService().parse(jsonEncode(payload), mode);
      if (parsed == null) {
        throw const ClubesException('The AI sent back something unreadable');
      }
      return parsed;
    }

    final res = await _client.post(
      Uri.parse('$baseUrl/v1/materials/$materialId/generate'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'mode': mode.name,
        'student_level': studentLevel,
        'student_concepts': studentConcepts,
      }),
    );
    if (res.statusCode != 200) {
      throw const ClubesException('The AI could not build that lesson yet');
    }
    final parsed = AiService().parse(res.body, mode);
    if (parsed == null) {
      throw const ClubesException('The AI sent back something unreadable');
    }
    return parsed;
  }

  /// Records an Assess result. The backend updates mastery and decides
  /// whether the student has "mastered" a concept.
  Future<AssessOutcome> submitAnswer({
    required String clubId,
    required String concept,
    required int level,
    required bool correct,
    int attempt = 1,
  }) async {
    if (isSupabase) {
      final data = await BackendGateway.invokeFunction('assess-submit', {
        'club_id': clubId,
        'concept': concept,
        'level': level,
        'correct': correct,
        'attempt': attempt,
      });
      if (data == null) {
        throw const ClubesException('Could not save that answer');
      }
      return AssessOutcome.fromJson(data);
    }

    final res = await _client.post(
      Uri.parse('$baseUrl/v1/clubs/$clubId/assess'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'concept': concept,
        'level': level,
        'correct': correct,
        'attempt': attempt,
      }),
    );
    if (res.statusCode != 200) {
      throw const ClubesException('Could not save that answer');
    }
    return AssessOutcome.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // ------------------------------------------------ Supabase Edge AI helpers

  /// Sends a grounded Socratic tutoring turn to `/functions/v1/ai-chat`.
  /// Returns `null` when Supabase is unconfigured or unreachable so the UI
  /// falls back cleanly to its offline guide.
  Future<Map<String, dynamic>?> askAiChat({
    required String clubId,
    required String message,
    String assistLevel = 'guide',
    Mode mode = Mode.tutor,
    String? materialId,
    String? topicCode,
    bool includeDiagram = false,
  }) async {
    if (!isSupabase) return null;
    return BackendGateway.invokeFunction('ai-chat', {
      'club_id': clubId,
      'message': message,
      'assist_level': assistLevel,
      'mode': mode.name,
      'material_id': ?materialId,
      'topic_code': ?topicCode,
      'include_diagram': includeDiagram,
    });
  }

  /// Requests a server-side WebP club cover or safe SVG/JSON code diagram via
  /// `/functions/v1/ai-illustrate`.
  Future<Map<String, dynamic>?> requestIllustration({
    required String kind, // 'cover' | 'diagram'
    required String clubId,
    required String prompt,
    String tone = 'blue',
  }) async {
    if (!isSupabase) return null;
    return BackendGateway.invokeFunction('ai-illustrate', {
      'kind': kind,
      'club_id': clubId,
      'prompt': prompt,
      'tone': tone,
    });
  }

  /// Requests handwriting transcription and optional rubric draft marking via
  /// `/functions/v1/ai-transcribe-grade`. Never writes `teacher_score`.
  Future<Map<String, dynamic>?> transcribeAndDraftGrade({
    required String submissionId,
    required String photoPath,
    bool includeRubricDraft = false,
  }) async {
    if (!isSupabase) return null;
    return BackendGateway.invokeFunction('ai-transcribe-grade', {
      'submission_id': submissionId,
      'photo_path': photoPath,
      'include_rubric_draft': includeRubricDraft,
    });
  }

  void dispose() => _client.close();

  // ----------------------------------------------------------------- mappers

  static Club _clubFromCardRow(Map<String, dynamic> row) {
    final maxMembers = (row['max_members'] as num?)?.toInt() ?? 20;
    final memberCount = (row['member_count'] as num?)?.toInt() ?? 0;
    final spotsLeft = (maxMembers - memberCount).clamp(0, maxMembers);

    return Club.fromJson({
      ...row,
      'spots_left': row['spots_left'] ?? spotsLeft,
      'mentor': row['mentor'] ??
          {
            'id': row['mentor_id'] ?? '',
            'display_name': row['mentor_name'] ?? 'Club Mentor',
            'headline': row['mentor_headline'],
            'avatar_url': row['mentor_avatar'],
            'mentor_verified': row['mentor_verified'] ?? false,
            'role': 'mentor',
          },
    });
  }

  static ChatMessage _messageFromSupabaseRow(Map<String, dynamic> row) {
    final sender = row['sender'] as Map<String, dynamic>?;
    final isAi = row['is_ai'] as bool? ?? false;
    return ChatMessage.fromJson({
      ...row,
      'sender_name': isAi
          ? AppConfig.assistantName
          : (sender?['display_name'] as String? ?? 'Member'),
      'role': sender?['role'] as String?,
    });
  }
}

class ClubesException implements Exception {
  const ClubesException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// What the adaptive engine decided after an answer.
class AssessOutcome {
  const AssessOutcome({
    required this.mastered,
    required this.nextLevel,
    required this.needsHelp,
    required this.streak,
  });

  final bool mastered;
  final int nextLevel;

  /// True when the student failed the same thing twice — the mentor gets
  /// an escalation alert at this point.
  final bool needsHelp;
  final int streak;

  factory AssessOutcome.fromJson(Map<String, dynamic> json) => AssessOutcome(
        mastered: json['mastered'] as bool? ?? false,
        nextLevel: (json['next_level'] as num?)?.toInt() ?? 1,
        needsHelp: json['needs_help'] as bool? ?? false,
        streak: (json['streak'] as num?)?.toInt() ?? 0,
      );
}
