# Flutter's own rules already cover the engine. These are for the plugins
# Clubes uses that rely on reflection or JNI.

# Supabase / Postgres client
-keep class io.supabase.** { *; }
-dontwarn io.supabase.**

# file_picker
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# flutter_tts
-keep class com.tekartik.speech.** { *; }

# Keep the enum names that are serialised to JSON by the backend.
-keepclassmembers enum app.clubes.clubes.models.** {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
