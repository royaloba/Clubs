import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

/// A thin, dependency-light Gemini client.
///
/// Two jobs only:
///  * [tryText] — generate personalised assessment / lab content as JSON.
///  * [image]   — generate a club cover with Nano Banana Lite.
///
/// It never throws for network trouble. Every failure returns `null` so the
/// caller can drop to its deterministic offline path. This matters here: the
/// supplied key is on the free tier, which returns 429 as soon as the daily
/// token bucket is empty, and the app must still look finished when that
/// happens (animated logo placeholders + skeletons, never a blank box).
class GeminiClient {
  GeminiClient({String? apiKey, http.Client? client})
      : _apiKey = apiKey ?? AppConfig.geminiApiKey,
        _client = client ?? http.Client();

  static final GeminiClient shared = GeminiClient();

  final String _apiKey;
  final http.Client _client;

  bool get enabled => _apiKey.isNotEmpty;

  /// Best-effort text generation. Returns the raw model text, or null.
  ///
  /// [json] asks for `application/json` so question variations come back
  /// parseable. A 404 (retired model), 429 (quota) or timeout walks to the
  /// next model in the fallback list before giving up.
  Future<String?> tryText(
    String prompt, {
    bool json = false,
    Duration timeout = const Duration(seconds: 22),
  }) async {
    if (!enabled) return null;
    for (final model in AppConfig.textModels) {
      try {
        final body = <String, dynamic>{
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': <String, dynamic>{
            'temperature': 0.85,
            'maxOutputTokens': 2048,
            if (json) 'responseMimeType': 'application/json',
          },
        };
        final res = await _client
            .post(
              Uri.parse('${AppConfig.baseUrl}/$model:generateContent?key=$_apiKey'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(timeout);
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is! Map<String, dynamic>) continue;
        final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
        if (candidates.isEmpty) continue;
        final first = candidates.first;
        if (first is! Map<String, dynamic>) continue;
        final content = first['content'];
        if (content is! Map<String, dynamic>) continue;
        final parts = content['parts'] as List<dynamic>? ?? const [];
        final buffer = StringBuffer();
        for (final part in parts) {
          if (part is Map<String, dynamic>) {
            final t = part['text'];
            if (t is String && t.isNotEmpty) buffer.write(t);
          }
        }
        final text = buffer.toString().trim();
        if (text.isNotEmpty) return text;
      } catch (_) {
        // Try the next model. A dead network is not an error the UI shows.
      }
    }
    return null;
  }

  /// Best-effort Nano Banana Lite cover generation.
  ///
  /// Returns decoded PNG/JPEG bytes, or null when every model fails. The
  /// caller draws the animated logo placeholder while this is in flight and
  /// keeps a procedural cover if it comes back empty.
  Future<Uint8List?> image(
    String prompt, {
    String aspectRatio = '2:3',
    Duration timeout = const Duration(seconds: 35),
  }) async {
    if (!enabled) return null;
    for (final model in AppConfig.imageModels) {
      try {
        final body = <String, dynamic>{
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': <String, dynamic>{
            'responseModalities': <String>['IMAGE'],
            'imageConfig': <String, dynamic>{'aspectRatio': aspectRatio},
          },
        };
        final res = await _client
            .post(
              Uri.parse('${AppConfig.baseUrl}/$model:generateContent?key=$_apiKey'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(timeout);
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is! Map<String, dynamic>) continue;
        final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
        for (final candidate in candidates) {
          if (candidate is! Map<String, dynamic>) continue;
          final content = candidate['content'];
          if (content is! Map<String, dynamic>) continue;
          final parts = content['parts'] as List<dynamic>? ?? const [];
          for (final part in parts) {
            if (part is! Map<String, dynamic>) continue;
            final inline = part['inlineData'] ?? part['inline_data'];
            if (inline is Map<String, dynamic>) {
              final data = inline['data'];
              if (data is String && data.length > 100) {
                return base64Decode(data);
              }
            }
          }
        }
      } catch (_) {
        // Fall through to the next image model.
      }
    }
    return null;
  }

  /// Models sometimes wrap JSON in ```json fences. Strip them defensively.
  static String stripFences(String raw) {
    var s = raw.trim();
    if (s.startsWith('```')) {
      final nl = s.indexOf('\n');
      if (nl >= 0) s = s.substring(nl + 1);
      if (s.endsWith('```')) s = s.substring(0, s.length - 3);
      s = s.trim();
    }
    return s;
  }

  /// Pull the first JSON array or object out of a model reply.
  static Object? jsonFragment(String raw) {
    final s = stripFences(raw);
    try {
      return jsonDecode(s);
    } catch (_) {
      final a = s.indexOf('[');
      final o = s.indexOf('{');
      final starts = <int>[if (a >= 0) a, if (o >= 0) o]..sort();
      for (final start in starts) {
        final open = s[start];
        final close = open == '[' ? ']' : '}';
        final end = s.lastIndexOf(close);
        if (end > start) {
          try {
            return jsonDecode(s.substring(start, end + 1));
          } catch (_) {
            // keep looking
          }
        }
      }
      return null;
    }
  }
}
