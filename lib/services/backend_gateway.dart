import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../models/models.dart';
import '../models/portal.dart';
import '../models/tone.dart';

/// Where the app's data lives.
///
/// Today everything works offline with local seed data so the app stays fast
/// on a bad connection. When Supabase is switched on
/// (`--dart-define=SUPABASE_URL=...` and `SUPABASE_ANON_KEY=...`), the same
/// shapes sync through PostgREST, GoTrue Auth, Storage and Edge Functions.
enum BackendMode { local, supabase }

/// Outcome of a Supabase Auth request.
class AuthResult {
  const AuthResult({
    required this.ok,
    this.userId,
    this.email,
    this.message,
  });

  final bool ok;
  final String? userId;
  final String? email;
  final String? message;
}

/// Pure-HTTP Supabase client (PostgREST + GoTrue Auth + Storage + Edge
/// Functions) backed by `package:http` and `SharedPreferences`.
///
/// Zero native plugin overhead: runs identically on Android (Redmi 13C),
/// Web, and Windows, and degrades cleanly to local mode when unconfigured
/// or offline.
class BackendGateway {
  BackendGateway._();

  static const Duration _timeout = Duration(seconds: 15);

  static const String _kAccessToken = 'clubes.sb.access_token';
  static const String _kRefreshToken = 'clubes.sb.refresh_token';
  static const String _kExpiresAt = 'clubes.sb.expires_at';
  static const String _kUserId = 'clubes.sb.user_id';
  static const String _kEmail = 'clubes.sb.email';

  static http.Client _client = http.Client();
  static String? _accessToken;
  static String? _refreshToken;
  static int? _expiresAtEpochSec;
  static String? _currentUserId;
  static String? _currentUserEmail;
  static bool _bootstrapped = false;

  /// Allows injecting a mock `http.Client` in tests.
  static void setHttpClient(http.Client client) {
    _client = client;
  }

  static BackendMode get mode =>
      AppConfig.hasSupabase ? BackendMode.supabase : BackendMode.local;

  static bool get isSupabase => mode == BackendMode.supabase;

  /// Alias for [isSupabase] — true when both `SUPABASE_URL` and
  /// `SUPABASE_ANON_KEY` were supplied via `--dart-define`.
  static bool get isConfigured => AppConfig.hasSupabase;

  static bool get isAuthenticated =>
      isConfigured &&
      _accessToken != null &&
      _accessToken!.isNotEmpty &&
      _currentUserId != null &&
      _currentUserId!.isNotEmpty;

  static String? get currentUserId => _currentUserId;
  static String? get currentUserEmail => _currentUserEmail;
  static String? get accessToken => _accessToken;

  static String get statusLine => isSupabase
      ? (isAuthenticated
          ? 'Supabase · ${_currentUserEmail ?? _currentUserId}'
          : 'Supabase · ${AppConfig.supabaseUrl}')
      : 'Local demo data · Supabase not configured';

  /// Restores any persisted Supabase Auth session from [SharedPreferences]
  /// and refreshes expired tokens silently. Called from `main()` after the
  /// first frame so slow networks never delay launch.
  static Future<void> bootstrap() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    if (!isConfigured) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _accessToken = prefs.getString(_kAccessToken);
      _refreshToken = prefs.getString(_kRefreshToken);
      _expiresAtEpochSec = prefs.getInt(_kExpiresAt);
      _currentUserId = prefs.getString(_kUserId);
      _currentUserEmail = prefs.getString(_kEmail);

      if (_isTokenExpiringSoon() &&
          _refreshToken != null &&
          _refreshToken!.isNotEmpty) {
        await _refreshSession();
      }
    } catch (_) {
      // Offline or storage unavailable: keep running in best-effort mode.
    }
  }

  /// REST endpoint builder. [ClubesRepository] uses this as its fallback URL.
  static Uri rest(String path) =>
      Uri.parse('${AppConfig.apiBaseUrl}/${path.replaceAll(RegExp('^/+'), '')}');

  // -------------------------------------------------------------------- Auth

  static Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String role = 'student',
    String? ageBand,
  }) async {
    if (!isConfigured) {
      return const AuthResult(
        ok: false,
        message: 'Supabase is not configured in this build.',
      );
    }
    try {
      final res = await _client
          .post(
            Uri.parse('${AppConfig.supabaseAuthUrl}/signup'),
            headers: _anonHeaders(),
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'data': {
                if (displayName != null && displayName.trim().isNotEmpty)
                  'display_name': displayName.trim(),
                'role': role,
                if (ageBand != null && ageBand.isNotEmpty) 'age_band': ageBand,
              },
            }),
          )
          .timeout(_timeout);

      final data = _tryDecodeMap(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300 && data != null) {
        await _applyAuthPayload(data, fallbackEmail: email.trim());
        return AuthResult(
          ok: true,
          userId: _currentUserId,
          email: _currentUserEmail ?? email.trim(),
          message: _accessToken == null
              ? 'Check your email to confirm your account.'
              : null,
        );
      }
      return AuthResult(
        ok: false,
        message: _extractError(data, 'Could not create account (${res.statusCode})'),
      );
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Could not reach Supabase Auth. Check your connection.',
      );
    }
  }

  static Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      return const AuthResult(
        ok: false,
        message: 'Supabase is not configured in this build.',
      );
    }
    try {
      final res = await _client
          .post(
            Uri.parse('${AppConfig.supabaseAuthUrl}/token?grant_type=password'),
            headers: _anonHeaders(),
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(_timeout);

      final data = _tryDecodeMap(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300 && data != null) {
        await _applyAuthPayload(data, fallbackEmail: email.trim());
        return AuthResult(
          ok: true,
          userId: _currentUserId,
          email: _currentUserEmail ?? email.trim(),
        );
      }
      return AuthResult(
        ok: false,
        message: _extractError(data, 'Sign-in failed (${res.statusCode})'),
      );
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Could not reach Supabase Auth. Check your connection.',
      );
    }
  }

  static Future<AuthResult> signInWithOtp({
    String? email,
    String? phone,
    bool createUser = true,
  }) async {
    if (!isConfigured) {
      return const AuthResult(
        ok: false,
        message: 'Supabase is not configured in this build.',
      );
    }
    final cleanEmail = email?.trim();
    final cleanPhone = phone?.trim();
    if ((cleanEmail == null || cleanEmail.isEmpty) &&
        (cleanPhone == null || cleanPhone.isEmpty)) {
      return const AuthResult(
        ok: false,
        message: 'Provide an email address or phone number.',
      );
    }
    try {
      final res = await _client
          .post(
            Uri.parse('${AppConfig.supabaseAuthUrl}/otp'),
            headers: _anonHeaders(),
            body: jsonEncode({
              if (cleanEmail != null && cleanEmail.isNotEmpty)
                'email': cleanEmail,
              if (cleanPhone != null && cleanPhone.isNotEmpty)
                'phone': cleanPhone,
              'create_user': createUser,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return AuthResult(
          ok: true,
          email: cleanEmail,
          message: 'Verification code sent.',
        );
      }
      final data = _tryDecodeMap(res.body);
      return AuthResult(
        ok: false,
        message: _extractError(data, 'Could not send OTP (${res.statusCode})'),
      );
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Network error while requesting verification code.',
      );
    }
  }

  static Future<AuthResult> verifyOtp({
    String? email,
    String? phone,
    required String token,
    String? type,
  }) async {
    if (!isConfigured) {
      return const AuthResult(
        ok: false,
        message: 'Supabase is not configured in this build.',
      );
    }
    final cleanEmail = email?.trim();
    final cleanPhone = phone?.trim();
    final resolvedType = type ??
        ((cleanPhone != null && cleanPhone.isNotEmpty) ? 'sms' : 'email');

    try {
      final res = await _client
          .post(
            Uri.parse('${AppConfig.supabaseAuthUrl}/verify'),
            headers: _anonHeaders(),
            body: jsonEncode({
              if (cleanEmail != null && cleanEmail.isNotEmpty)
                'email': cleanEmail,
              if (cleanPhone != null && cleanPhone.isNotEmpty)
                'phone': cleanPhone,
              'token': token.trim(),
              'type': resolvedType,
            }),
          )
          .timeout(_timeout);

      final data = _tryDecodeMap(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300 && data != null) {
        await _applyAuthPayload(data, fallbackEmail: cleanEmail);
        return AuthResult(
          ok: true,
          userId: _currentUserId,
          email: _currentUserEmail ?? cleanEmail,
        );
      }
      return AuthResult(
        ok: false,
        message: _extractError(data, 'Invalid or expired code (${res.statusCode})'),
      );
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Network error while verifying code.',
      );
    }
  }

  static Future<void> signOut() async {
    final token = _accessToken;
    await _clearSession();
    if (!isConfigured || token == null || token.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('${AppConfig.supabaseAuthUrl}/logout'),
            headers: {
              'apikey': AppConfig.supabaseAnonKey,
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(_timeout);
    } catch (_) {
      // Local session is already cleared.
    }
  }

  // --------------------------------------------------------------- PostgREST

  /// Runs a `GET /rest/v1/<table>` query and returns decoded rows.
  static Future<List<Map<String, dynamic>>> select(
    String table, {
    Map<String, String>? query,
  }) async {
    if (!isConfigured) return const [];
    await _ensureFreshToken();
    try {
      final uri = Uri.parse('${AppConfig.supabaseRestUrl}/$table')
          .replace(queryParameters: query);
      final res = await _client
          .get(uri, headers: _authHeaders())
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return const [];
      final decoded = jsonDecode(res.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// Inserts a row into `<table>` and returns the created row if available.
  static Future<Map<String, dynamic>?> insert(
    String table,
    Map<String, dynamic> body,
  ) async {
    if (!isConfigured) return null;
    await _ensureFreshToken();
    try {
      final uri = Uri.parse('${AppConfig.supabaseRestUrl}/$table');
      final res = await _client
          .post(
            uri,
            headers: _authHeaders(prefer: 'return=representation'),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return _firstRow(res.body);
    } catch (_) {
      return null;
    }
  }

  /// Upserts a row into `<table>` (`resolution=merge-duplicates`).
  static Future<Map<String, dynamic>?> upsert(
    String table,
    Map<String, dynamic> body, {
    String? onConflict,
  }) async {
    if (!isConfigured) return null;
    await _ensureFreshToken();
    try {
      final uri = Uri.parse('${AppConfig.supabaseRestUrl}/$table').replace(
        queryParameters:
            onConflict != null ? {'on_conflict': onConflict} : null,
      );
      final res = await _client
          .post(
            uri,
            headers: _authHeaders(
              prefer: 'resolution=merge-duplicates,return=representation',
            ),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return _firstRow(res.body);
    } catch (_) {
      return null;
    }
  }

  /// Updates rows in `<table>` matching PostgREST [filters] (e.g. `{'id': 'eq.123'}`).
  static Future<List<Map<String, dynamic>>> update(
    String table,
    Map<String, dynamic> body, {
    required Map<String, String> filters,
  }) async {
    if (!isConfigured || filters.isEmpty) return const [];
    await _ensureFreshToken();
    try {
      final uri = Uri.parse('${AppConfig.supabaseRestUrl}/$table')
          .replace(queryParameters: filters);
      final res = await _client
          .patch(
            uri,
            headers: _authHeaders(prefer: 'return=representation'),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return const [];
      final decoded = jsonDecode(res.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// Invokes a Postgres RPC function at `/rest/v1/rpc/<fnName>`.
  static Future<dynamic> rpc(
    String fnName, [
    Map<String, dynamic> params = const {},
  ]) async {
    if (!isConfigured) return null;
    await _ensureFreshToken();
    try {
      final uri = Uri.parse('${AppConfig.supabaseRestUrl}/rpc/$fnName');
      final res = await _client
          .post(
            uri,
            headers: _authHeaders(),
            body: jsonEncode(params),
          )
          .timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      if (res.body.trim().isEmpty) return null;
      return jsonDecode(res.body);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------- Edge Functions

  /// Calls `POST /functions/v1/<name>` and returns the decoded JSON object,
  /// or `null` if unconfigured, offline, or the function returns an error.
  static Future<Map<String, dynamic>?> invokeFunction(
    String name,
    Map<String, dynamic> body,
  ) async {
    if (!isConfigured) return null;
    await _ensureFreshToken();
    try {
      final cleanName = name.replaceAll(RegExp('^/+'), '');
      final uri = Uri.parse('${AppConfig.supabaseFunctionsUrl}/$cleanName');
      final res = await _client
          .post(
            uri,
            headers: _authHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return _tryDecodeMap(res.body);
    } catch (_) {
      return null;
    }
  }

  // ----------------------------------------------------------------- Storage

  /// Uploads raw bytes to Supabase Storage bucket [bucket] at object [path].
  /// Returns the object path (`$bucket/$cleanPath`) on success, or `null`.
  static Future<String?> uploadStorageBytes(
    String bucket,
    String path,
    Uint8List bytes, {
    String contentType = 'application/octet-stream',
    bool upsert = true,
  }) async {
    if (!isConfigured) return null;
    await _ensureFreshToken();
    try {
      final cleanPath = path.replaceAll(RegExp('^/+'), '');
      final uri =
          Uri.parse('${AppConfig.supabaseStorageUrl}/object/$bucket/$cleanPath');
      final headers = <String, String>{
        'apikey': AppConfig.supabaseAnonKey,
        'Authorization': 'Bearer ${_bearerToken()}',
        'Content-Type': contentType,
        'x-upsert': upsert ? 'true' : 'false',
      };
      final res = await _client
          .post(uri, headers: headers, body: bytes)
          .timeout(const Duration(seconds: 30));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return '$bucket/$cleanPath';
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Public CDN URL helper for public buckets like `club-art`.
  static String? publicStorageUrl(String bucket, String path) {
    if (!isConfigured) return null;
    final cleanPath = path.replaceAll(RegExp('^/+'), '');
    return '${AppConfig.supabaseStorageUrl}/object/public/$bucket/$cleanPath';
  }

  // ----------------------------------------------------------- Domain Syncs

  /// Persists a mentor star review to `public.mentor_reviews`.
  static Future<bool> syncMentorReview(MentorReview review) async {
    if (!isAuthenticated) return false;
    final row = await upsert(
      'mentor_reviews',
      {
        'club_id': review.clubId,
        'mentor_id': review.mentorId,
        'reviewer_id': _currentUserId,
        'stars': review.stars.clamp(1, 5),
        'comment': review.comment,
        'reporter_role': review.reporterRole.name,
      },
      onConflict: 'club_id,reviewer_id',
    );
    return row != null;
  }

  /// Files a confidential mentor misconduct report to `public.mentor_reports`.
  static Future<bool> syncMentorReport(MentorReport report) async {
    if (!isAuthenticated) return false;
    final row = await insert('mentor_reports', {
      'club_id': report.clubId,
      'mentor_id': report.mentorId,
      'reporter_id': _currentUserId,
      'categories': report.categories.map((c) => c.name).toList(),
      'comment': report.comment,
      'reporter_role': report.reporterRole.name,
    });
    return row != null;
  }

  /// Records a verified PDF work-outline export in the append-only audit log.
  static Future<bool> syncWorkOutlineDownload(String clubId) async {
    if (!isAuthenticated) return false;
    final row = await insert('audit_log', {
      'actor_id': _currentUserId,
      'action': 'work_outline_exported',
      'target_type': 'club',
      'target_id': clubId,
      'metadata': {'format': 'pdf'},
    });
    return row != null;
  }

  /// Sends a student/mentor chat message into `public.messages` with
  /// optional `client_msg_id` idempotency key for offline queue replay.
  static Future<bool> syncMessage({
    required String clubId,
    required String body,
    String? mode,
    String? materialId,
    String? clientMsgId,
  }) async {
    if (!isAuthenticated) return false;
    final row = await insert('messages', {
      'club_id': clubId,
      'sender_id': _currentUserId,
      'body': body,
      'is_ai': false,
      'mode': ?mode,
      'material_id': ?materialId,
      'client_msg_id': ?clientMsgId,
    });
    return row != null;
  }

  /// Persists a student Logbook artefact to `public.log_entries`.
  /// Students can only create unverified drafts (`points: 0`); mentors or
  /// server-side `assess-submit` verify entries and award points.
  static Future<bool> syncLogEntry(LogEntry entry) async {
    if (!isAuthenticated) return false;
    final row = await insert('log_entries', {
      'student_id': _currentUserId,
      'club_id': entry.clubId,
      'title': entry.title,
      'mode': entry.mode.name,
      if (entry.note != null) 'note': entry.note,
      'evidence': entry.evidence != null ? {'summary': entry.evidence} : const {},
    });
    return row != null;
  }

  /// Records an AI AssistLevel behavioural event in `public.ai_uses`.
  /// Never stores the student's private question text — only level, topic,
  /// optional hash, and help/answer flags.
  static Future<bool> syncAssistUse({
    required String clubId,
    required String assistLevel,
    String? mode,
    String? topicCode,
    String? questionHash,
    bool tookAnswer = false,
    bool askedForHelp = false,
  }) async {
    if (!isAuthenticated) return false;
    final row = await insert('ai_uses', {
      'student_id': _currentUserId,
      'club_id': clubId,
      'assist_level': assistLevel,
      'mode': ?mode,
      'topic_code': ?topicCode,
      'question_hash': ?questionHash,
      'took_answer': tookAnswer,
      'asked_for_help': askedForHelp,
    });
    return row != null;
  }

  /// Submits a "Request a Topic" community request into `public.learning_requests`.
  static Future<bool> syncLearningRequest({
    required String topic,
    required String track,
    String? details,
  }) async {
    if (!isAuthenticated) return false;
    final row = await insert('learning_requests', {
      'requester_id': _currentUserId,
      'title': topic.trim(),
      'track': track.trim(),
      if (details != null && details.trim().isNotEmpty)
        'details': details.trim(),
    });
    return row != null;
  }

  /// Initiates a 72-hour single-use NDPA guardian consent OTP via the
  /// `guardian-consent` Edge Function.
  static Future<bool> requestGuardianOtp({
    required String childId,
    required String guardianPhone,
    String? guardianEmail,
  }) async {
    if (!isConfigured) return false;
    final res = await invokeFunction('guardian-consent', {
      'action': 'request',
      'child_id': childId,
      'guardian_phone': guardianPhone.trim(),
      if (guardianEmail != null && guardianEmail.trim().isNotEmpty)
        'guardian_email': guardianEmail.trim(),
    });
    return res != null && (res['ok'] == true);
  }

  /// Verifies a guardian OTP via `guardian-consent`, writing an immutable
  /// consent record and flipping `profiles.guardian_approved = true`.
  static Future<bool> verifyGuardianOtp({
    required String childId,
    required String otp,
    String policyVersion = '2026-11',
  }) async {
    if (!isConfigured) return false;
    final res = await invokeFunction('guardian-consent', {
      'action': 'verify',
      'child_id': childId,
      'otp': otp.trim(),
      'policy_version': policyVersion,
    });
    return res != null && (res['approved'] == true || res['ok'] == true);
  }

  // ---------------------------------------------------------------- internals

  static String _bearerToken() =>
      (_accessToken != null && _accessToken!.isNotEmpty)
          ? _accessToken!
          : AppConfig.supabaseAnonKey;

  static Map<String, String> _anonHeaders() => {
        'apikey': AppConfig.supabaseAnonKey,
        'Authorization': 'Bearer ${AppConfig.supabaseAnonKey}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  static Map<String, String> _authHeaders({String? prefer}) => {
        'apikey': AppConfig.supabaseAnonKey,
        'Authorization': 'Bearer ${_bearerToken()}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Prefer': ?prefer,
      };

  static bool _isTokenExpiringSoon() {
    if (_accessToken == null || _accessToken!.isEmpty) return true;
    final exp = _expiresAtEpochSec;
    if (exp == null) return false;
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return nowSec >= (exp - 60);
  }

  static Future<void> _ensureFreshToken() async {
    if (!isConfigured) return;
    if (_refreshToken == null || _refreshToken!.isEmpty) return;
    if (_isTokenExpiringSoon()) {
      await _refreshSession();
    }
  }

  static Future<bool> _refreshSession() async {
    final rt = _refreshToken;
    if (!isConfigured || rt == null || rt.isEmpty) return false;
    try {
      final res = await _client
          .post(
            Uri.parse(
              '${AppConfig.supabaseAuthUrl}/token?grant_type=refresh_token',
            ),
            headers: _anonHeaders(),
            body: jsonEncode({'refresh_token': rt}),
          )
          .timeout(_timeout);
      final data = _tryDecodeMap(res.body);
      if (res.statusCode >= 200 && res.statusCode < 300 && data != null) {
        await _applyAuthPayload(data);
        return true;
      }
      if (res.statusCode == 400 || res.statusCode == 401) {
        await _clearSession();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _applyAuthPayload(
    Map<String, dynamic> data, {
    String? fallbackEmail,
  }) async {
    final session = data['session'] is Map<String, dynamic>
        ? data['session'] as Map<String, dynamic>
        : data;
    final user = (session['user'] ?? data['user']) as Map<String, dynamic>?;

    final token = session['access_token'] as String?;
    final refresh = session['refresh_token'] as String?;
    final expiresAt = (session['expires_at'] as num?)?.toInt() ??
        ((session['expires_in'] as num?) != null
            ? (DateTime.now().millisecondsSinceEpoch ~/ 1000) +
                (session['expires_in'] as num).toInt()
            : null);

    if (token != null && token.isNotEmpty) _accessToken = token;
    if (refresh != null && refresh.isNotEmpty) _refreshToken = refresh;
    if (expiresAt != null) _expiresAtEpochSec = expiresAt;
    if (user != null) {
      _currentUserId = user['id'] as String? ?? _currentUserId;
      _currentUserEmail = user['email'] as String? ?? _currentUserEmail;
    }
    _currentUserEmail ??= fallbackEmail;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (_accessToken != null) {
        await prefs.setString(_kAccessToken, _accessToken!);
      }
      if (_refreshToken != null) {
        await prefs.setString(_kRefreshToken, _refreshToken!);
      }
      if (_expiresAtEpochSec != null) {
        await prefs.setInt(_kExpiresAt, _expiresAtEpochSec!);
      }
      if (_currentUserId != null) {
        await prefs.setString(_kUserId, _currentUserId!);
      }
      if (_currentUserEmail != null) {
        await prefs.setString(_kEmail, _currentUserEmail!);
      }
    } catch (_) {
      // Ignore persistence errors in tests or restricted sandboxes.
    }
  }

  static Future<void> _clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _expiresAtEpochSec = null;
    _currentUserId = null;
    _currentUserEmail = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kAccessToken);
      await prefs.remove(_kRefreshToken);
      await prefs.remove(_kExpiresAt);
      await prefs.remove(_kUserId);
      await prefs.remove(_kEmail);
    } catch (_) {
      // Ignore persistence errors.
    }
  }

  static Map<String, dynamic>? _tryDecodeMap(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _firstRow(String body) {
    if (body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        return Map<String, dynamic>.from(decoded.first as Map);
      }
      if (decoded is Map<String, dynamic>) return decoded;
      return const {};
    } catch (_) {
      return null;
    }
  }

  static String _extractError(Map<String, dynamic>? data, String fallback) {
    if (data == null) return fallback;
    final msg = data['error_description'] ?? data['msg'] ?? data['message'] ?? data['error'];
    return (msg is String && msg.trim().isNotEmpty) ? msg.trim() : fallback;
  }
}

/// The AI tutor seam. [AppConfig.assistantName] is the only user-visible name.
///
/// Until Gemini is wired behind a server proxy, these helpers produce
/// *grounded* local content from the mentor's uploaded material. They teach
/// with questions and never hand over a finished answer (AGENTS.md).
class LucyGateway {
  LucyGateway._();

  static String get name => AppConfig.assistantName;

  static String get modelLabel => BackendGateway.isConfigured
      ? 'Lucy Cloud (guarded)'
      : (AppConfig.hasGeminiKey ? AppConfig.textModel : 'offline guide');

  /// Structured Tutor breakdown of the active course material.
  static List<String> tutorModules({
    required String clubTitle,
    required List<String> sections,
  }) {
    if (sections.isEmpty) return const [];
    return [
      for (var i = 0; i < sections.length; i++)
        '${i + 1}. ${sections[i]}',
    ];
  }

  /// Guided explanation for one section. The AI asks back rather than
  /// delivering a finished answer.
  static String guidedExplanation({
    required String section,
    required String clubTitle,
  }) =>
      'Let\'s take "$section" one step at a time. First: what do you already '
      'know about it from $clubTitle? Tell me in your own words and I will '
      'nudge you towards the next step.';

  /// Imagine prompts are illustrative only — no quiz content leaks in here.
  static List<String> imaginePrompts({
    required List<String> sections,
    required Mode mode,
  }) {
    if (mode != Mode.imagine) return const [];
    return [
      for (final s in sections) 'See it: picture "$s" as a moving model',
      'Change one variable and watch what happens',
      'Sketch what you predicted before you run it',
    ];
  }

  /// Assess concepts come strictly from the active lesson material, never
  /// from a global hardcoded question bank.
  static List<String> assessConcepts(List<String> sections) =>
      sections.isEmpty ? const [] : List<String>.unmodifiable(sections);

  /// Human-supervised note shown under every AI-generated block.
  static String get supervisionNote =>
      '$name drafts from the mentor\'s material. Your mentor reviews and '
      'confirms the work before it counts.';
}

/// The four core tracks are surfaced from one place so Home, Kids and
/// Companies never drift apart.
class CoreTracks {
  CoreTracks._();

  static const List<String> names = [
    'Biomedical Engineering',
    'Mechatronics',
    'Aerospace Engineering',
    'AI Engineering',
  ];

  static Tone toneFor(String name) => switch (name) {
        'Biomedical Engineering' => Tone.pink,
        'Mechatronics' => Tone.blue,
        'Aerospace Engineering' => Tone.sun,
        'AI Engineering' => Tone.mint,
        _ => Tone.plain,
      };
}
