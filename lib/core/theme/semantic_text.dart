import 'package:flutter/material.dart';

/// Semantic typography and surface access for Material 3.
///
/// Widgets must not declare `TextStyle(fontSize: ...)` inline. Every text role
/// resolves through `Theme.of(context).textTheme` plus the [ColorScheme], so
/// light mode can never again render white text on a white surface.
///
/// Usage:
/// ```dart
/// Text(club.title, style: context.text.cardTitle);
/// Text(club.focus, style: context.text.bodyMuted, maxLines: 2);
/// context.text.surfaceFade()
/// ```
class ClubesText {
  const ClubesText(this._context);

  final BuildContext _context;

  ThemeData get _theme => Theme.of(_context);

  /// Semantic colours. Prefer these over `C.ink` / `Colors.white` in widgets.
  ColorScheme get colors => _theme.colorScheme;

  Color get surfaceLow => colors.surfaceContainerLow;
  Color get surfaceHigh => colors.surfaceContainerHighest;

  // ------------------------------------------------------------- text roles
  /// Screen headers. One per screen.
  TextStyle get screenTitle => _theme.textTheme.headlineSmall!.copyWith(
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
      );

  /// Section headers inside a screen.
  TextStyle get sectionTitle => _theme.textTheme.titleLarge!.copyWith(
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
      );

  /// Card titles and primary item labels.
  TextStyle get cardTitle => _theme.textTheme.titleMedium!.copyWith(
        fontWeight: FontWeight.w600,
        color: colors.onSurface,
      );

  /// Primary body copy.
  TextStyle get bodyText => _theme.textTheme.bodyMedium!.copyWith(
        color: colors.onSurface,
      );

  /// Alias for [bodyText].
  TextStyle get body => bodyText;

  /// Small body copy with full foreground contrast.
  TextStyle get bodySmall => _theme.textTheme.bodySmall!.copyWith(
        color: colors.onSurface,
      );

  /// Descriptions. Muted so the title wins the hierarchy.
  TextStyle get bodyMuted => _theme.textTheme.bodyMedium!.copyWith(
        color: colors.onSurfaceVariant,
      );

  /// Small descriptions, max 2 lines.
  TextStyle get bodySmallMuted => _theme.textTheme.bodySmall!.copyWith(
        color: colors.onSurfaceVariant,
      );

  /// Metadata, timestamps, counts.
  TextStyle get caption => _theme.textTheme.labelSmall!.copyWith(
        color: colors.onSurfaceVariant,
      );

  /// Chip / pill / button labels.
  TextStyle get chipLabel => _theme.textTheme.labelMedium!.copyWith(
        color: colors.onSurface,
      );

  /// All-caps eyebrows.
  TextStyle get eyebrow => _theme.textTheme.labelSmall!.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: colors.onSurfaceVariant,
      );

  /// Legible text on a solid [ColorScheme.primary] surface.
  TextStyle get onPrimaryText => _theme.textTheme.labelLarge!.copyWith(
        fontWeight: FontWeight.w700,
        color: colors.onPrimary,
      );

  // ---------------------------------------------------------- surface helpers
  /// A smooth fade from transparent into the page background. Use over club
  /// posters so text stays legible in both themes without a BackdropFilter.
  LinearGradient surfaceFade({bool fromTop = true}) => LinearGradient(
        begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
        end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [
          _theme.scaffoldBackgroundColor.withValues(alpha: 0),
          _theme.scaffoldBackgroundColor.withValues(alpha: 0.35),
          _theme.scaffoldBackgroundColor,
        ],
        stops: const [0.0, 0.55, 1.0],
      );

  /// Poster scrim: dark at the top (for white app-bar icons) fading down into
  /// the page surface. Kept as a gradient, never a blur.
  LinearGradient get posterScrim => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0x99000000),
          const Color(0x33000000),
          _theme.scaffoldBackgroundColor.withValues(alpha: 0.75),
          _theme.scaffoldBackgroundColor,
        ],
        stops: const [0.0, 0.35, 0.78, 1.0],
      );
}

extension ClubesTextX on BuildContext {
  /// One-tap access: `context.text.cardTitle`.
  ClubesText get text => ClubesText(this);
}
