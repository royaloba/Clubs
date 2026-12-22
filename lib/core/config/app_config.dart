/// Runtime configuration for the Clubes app.
///
/// Zero secret API keys may ever ship in the Flutter APK or web bundle.
/// Only public Supabase project URL and publishable key are present client-side;
/// all Gemini AI keys live exclusively in Supabase Edge Function secrets.
class AppConfig {
  AppConfig._();

  // ------------------------------------------------------------------ brand
  static const String assistantName = String.fromEnvironment(
    'AI_ASSISTANT_NAME',
    defaultValue: 'Lucy',
  );

  static const String assistantRole = 'your AI tutor';

  static String get assistantPersona =>
      'You are ${AppConfig.assistantName}, the Clubes AI tutor. '
      'You teach with guided questions and small steps; you never simply '
      'hand over a finished answer. You are grounded only in the material '
      'the teacher uploaded for this club.';

  // ------------------------------------------------------------------ Gemini
  /// Optional local override only. Production AI calls run inside Supabase Edge
  /// Functions using the server-side `GEMINI_API_KEY` secret.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static const String textModel = String.fromEnvironment(
    'GEMINI_TEXT_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static const List<String> textModels = <String>[
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
  ];

  static const String imagineModel = 'gemini-4-hydrogen';
  static const String assessModel = 'gemini-3.8-flash';

  static const String imageModel = String.fromEnvironment(
    'GEMINI_IMAGE_MODEL',
    defaultValue: 'gemini-3.1-flash-lite-image',
  );

  static const List<String> imageModels = <String>[
    'gemini-3.1-flash-lite-image',
    'gemini-3.1-flash-image',
  ];

  static bool get hasGeminiKey => geminiApiKey.isNotEmpty;

  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  // ---------------------------------------------------------------- Supabase
  /// Supply via `--dart-define=SUPABASE_URL=...` and
  /// `--dart-define=SUPABASE_ANON_KEY=...` at build/run time.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Mobile deep link registered in AndroidManifest.xml / Info.plist for
  /// Supabase OAuth (Google Sign-In & Email confirmation PKCE).
  static const String oauthRedirectUrl = 'app.clubes.clubes://login-callback';

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static String get _supabaseBase =>
      supabaseUrl.endsWith('/')
          ? supabaseUrl.substring(0, supabaseUrl.length - 1)
          : supabaseUrl;

  static String get supabaseRestUrl =>
      _supabaseBase.isEmpty ? '' : '$_supabaseBase/rest/v1';

  static String get supabaseAuthUrl =>
      _supabaseBase.isEmpty ? '' : '$_supabaseBase/auth/v1';

  static String get supabaseStorageUrl =>
      _supabaseBase.isEmpty ? '' : '$_supabaseBase/storage/v1';

  static String get supabaseFunctionsUrl =>
      _supabaseBase.isEmpty ? '' : '$_supabaseBase/functions/v1';

  static const String apiBaseUrl = String.fromEnvironment(
    'CLUBES_API_BASE_URL',
    defaultValue: '',
  );
}
