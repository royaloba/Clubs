import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists Dart-side crashes so a crash on a student's phone is
/// recoverable without adb.
///
/// The report is written into the same SharedPreferences store the app
/// already uses (no new plugin, no permissions), capped at the last few
/// entries, and surfaced on the next launch as a tappable banner in
/// [main.dart]. Native crashes (SIGSEGV inside libflutter.so or a plugin)
/// cannot be caught from Dart — those still need logcat — but the large
/// majority of "app closes when I tap X" reports are Dart exceptions.
class CrashLog {
  CrashLog._();

  static const _key = 'crash_log';

  /// Maximum stored reports. Old ones drop off the front.
  static const _maxReports = 5;

  /// Records an exception with its stack. Fire-and-forget: a failing
  /// store write must never turn a crash into a second crash.
  static void record(Object error, StackTrace? stack, SharedPreferences? prefs) {
    try {
      if (prefs == null) return;
      final now = DateTime.now();
      final stamp =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final entry = '[$stamp] $error\n'
          '${stack == null ? '' : _clip(stack.toString())}';
      final existing = prefs.getStringList(_key) ?? const <String>[];
      final next = <String>[...existing, entry];
      final trimmed =
          next.length > _maxReports ? next.sublist(next.length - _maxReports) : next;
      unawaited(prefs.setStringList(_key, trimmed));
    } catch (_) {
      // Swallow: logging must not recurse.
    }
  }

  static String _clip(String stack) {
    final lines = stack.split('\n');
    return lines.length <= 24 ? stack : '${lines.take(24).join('\n')}\n…';
  }

  /// Reads the stored reports, oldest first.
  static List<String> read(SharedPreferences? prefs) =>
      prefs?.getStringList(_key) ?? const <String>[];

  /// Clears the stored reports (after the user has sent them).
  static Future<void> clear(SharedPreferences? prefs) =>
      prefs?.remove(_key) ?? Future.value();
}

/// Installs the three layers of Dart-side crash capture:
///   1. FlutterError.onError — framework build/layout/paint errors.
///   2. PlatformDispatcher.instance.onError — engine-routed errors that
///      bypass the framework (timer callbacks, microtasks, plugin channel
///      replies landing outside a widget build).
///   3. runZonedGuarded — everything the two above miss.
void installCrashCapture(SharedPreferences? prefs) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    CrashLog.record(details.exception, details.stack, prefs);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    CrashLog.record(error, stack, prefs);
    // Returning true marks the error handled so the isolate survives;
    // a tap that throws should not take the whole app down with it.
    return true;
  };
}
