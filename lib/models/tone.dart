import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';

/// The four brand tones used across the app. Each tone carries its own
/// background, foreground and soft-tint pair so a card stays readable in
/// both light and dark mode.
enum Tone { blue, pink, sun, mint, plain }

extension ToneX on Tone {
  /// Parses a tone name from the backend. Unknown values fall back to blue
  /// rather than throwing, so one bad row cannot break a whole list.
  static Tone fromName(String? name) => switch (name) {
        'pink' => Tone.pink,
        'sun' => Tone.sun,
        'mint' => Tone.mint,
        'plain' => Tone.plain,
        _ => Tone.blue,
      };

  Color get base => switch (this) {
        Tone.blue => C.blue,
        Tone.pink => C.pink,
        Tone.sun => C.sun,
        Tone.mint => C.mint,
        Tone.plain => C.ink,
      };

  Color get soft => switch (this) {
        Tone.blue => C.blueTint,
        Tone.pink => C.pinkTint,
        Tone.sun => C.sunTint,
        Tone.mint => C.mintTint,
        Tone.plain => C.chip,
      };

  Color get softDark => switch (this) {
        Tone.blue => C.blueTintDeep,
        Tone.pink => C.pinkTintDeep,
        Tone.sun => C.sunTintDeep,
        Tone.mint => C.mintTintDeep,
        Tone.plain => C.darkChip,
      };

  /// Text/icon colour that sits legibly on [soft].
  Color get onSoft => switch (this) {
        Tone.sun => C.ink,
        Tone.pink => C.ink,
        Tone.mint => C.ink,
        Tone.blue => C.ink,
        Tone.plain => C.ink,
      };

  bool get isPlain => this == Tone.plain;
}

/// Tone used for a single learning mode (Tutor / Imagine / Assess).
enum Mode { tutor, imagine, assess }

extension ModeX on Mode {
  /// Parses a mode name from the backend.
  static Mode? fromName(String? name) => switch (name) {
        'tutor' => Mode.tutor,
        'imagine' => Mode.imagine,
        'assess' => Mode.assess,
        _ => null,
      };

  String get label => switch (this) {
        Mode.tutor => 'Tutor',
        Mode.imagine => 'Imagine',
        Mode.assess => 'Assess',
      };

  /// One-line description shown under the mode name.
  String get blurb => switch (this) {
        Mode.tutor => 'Learn it step by step',
        Mode.imagine => 'See it in the real world',
        Mode.assess => 'Prove you know it',
      };

  IconData get icon => switch (this) {
        Mode.tutor => Icons.auto_stories_rounded,
        Mode.imagine => Icons.auto_awesome_rounded,
        Mode.assess => Icons.fact_check_rounded,
      };

  Tone get tone => switch (this) {
        Mode.tutor => Tone.blue,
        Mode.imagine => Tone.pink,
        Mode.assess => Tone.sun,
      };
}
