import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Clubes design system.
///
/// Derived from the Clubs landing page (clubswaitlist.netlify.app):
///  - Type: Bricolage Grotesque (display) + Figtree (text)
///  - Core palette: blue #3B3BF5, pink #FF6FA5, sun #FFCF33, mint #5FDDB0
///  - Shape language: asymmetric squircles (one corner "soft", three "tight")
///  - Motion: cubic-bezier(.2,.8,.2,1) — the landing page's easing
class C {
  C._();

  // ---------------------------------------------------------------- palette
  static const blue = Color(0xFF3B3BF5);
  static const blueDeep = Color(0xFF2A2AC9);
  static const blueTint = Color(0xFFE6E9FF);
  static const blueTintDeep = Color(0xFF141826);

  static const pink = Color(0xFFFF4D8D);
  static const pinkTint = Color(0xFFFFE1EC);
  static const pinkTintDeep = Color(0xFF23131A);

  static const sun = Color(0xFFFFCF33);
  static const sunTint = Color(0xFFFFF2C2);
  static const sunTintDeep = Color(0xFF241E0E);

  static const mint = Color(0xFF3CD6A0);
  static const mintTint = Color(0xFFD6F7EA);
  static const mintTintDeep = Color(0xFF0F211B);

  static const ink = Color(0xFF0F0F0F);
  static const inkSoft = Color(0xFF525252);
  static const paper = Color(0xFFF8F8F8);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE6E6E6);
  static const lineStrong = Color(0xFFD2D2D2);
  static const chip = Color(0xFFF0F0F0);
  static const muted = Color(0xFF606060);
  static const danger = Color(0xFFE53935);

  // --------------------------------------------------- dark surface tokens
  // True OLED pitch-black dark mode (zero purple cast): pure #000000 canvas,
  // YouTube-inspired #0F0F0F bars, #161616 cards, #222222 pills & crisp borders.
  static const darkBg = Color(0xFF000000);
  static const darkSurface = Color(0xFF0F0F0F);
  static const darkCard = Color(0xFF161616);
  static const darkChip = Color(0xFF222222);
  static const darkChipActive = Color(0xFF333333);
  static const darkLine = Color(0xFF242424);
  static const darkLineStrong = Color(0xFF383838);
  static const darkTrack = Color(0xFF2A2A2A);
  static const darkFg = Color(0xFFFFFFFF);
  static const darkMuted = Color(0xFFAAAAAA);

  // ------------------------------------------- discovery / feed tokens
  static const night = Color(0xFF000000);
  static const night2 = Color(0xFF0F0F0F);
  static const night3 = Color(0xFF181818);
  static const nightLine = Color(0xFF262626);
  static const nightFg = Color(0xFFFFFFFF);
  static const nightMuted = Color(0xFFAAAAAA);
  static const hotRed = Color(0xFFFF0033);

  static const paperNight = Color(0xFFF8F8F8);
  static const surfaceNight = Color(0xFFFFFFFF);
  static const cardNight = Color(0xFFF1F1F1);
  static const lineNight = Color(0xFFE5E5E5);

  // --------------------------------------------------------------- spacing
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s10 = 10;
  static const double s12 = 12;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s28 = 28;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s64 = 64;

  static const double rSm = 10;
  static const double rMd = 16;
  static const double rLg = 24;
  static const double rXl = 32;

  /// The landing page's signature radius: a "leaf" squircle where exactly
  /// one corner is tighter than the rest. [soft] picks which corner.
  static BorderRadius leaf(double r, {int soft = 3}) {
    switch (soft % 4) {
      case 0:
        return BorderRadius.only(
            topLeft: Radius.circular(r),
            topRight: Radius.circular(r * 0.25),
            bottomRight: Radius.circular(r),
            bottomLeft: Radius.circular(r));
      case 1:
        return BorderRadius.only(
            topLeft: Radius.circular(r),
            topRight: Radius.circular(r),
            bottomRight: Radius.circular(r * 0.25),
            bottomLeft: Radius.circular(r));
      case 2:
        return BorderRadius.only(
            topLeft: Radius.circular(r),
            topRight: Radius.circular(r),
            bottomRight: Radius.circular(r),
            bottomLeft: Radius.circular(r * 0.25));
      default:
        return BorderRadius.only(
            topLeft: Radius.circular(r * 0.25),
            topRight: Radius.circular(r),
            bottomRight: Radius.circular(r),
            bottomLeft: Radius.circular(r));
    }
  }

  // ----------------------------------------------------------------- motion
  /// The landing page easing. Use for anything that moves.
  static const curve = Cubic(0.2, 0.8, 0.2, 1);
  static const curveIn = Cubic(0.4, 0.0, 0.2, 1);
  static const curveOut = Cubic(0.0, 0.0, 0.2, 1);

  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 420);
  static const slower = Duration(milliseconds: 700);

  // ------------------------------------------------------------------ type
  static const display = 'Bricolage Grotesque';
  static const text = 'Figtree';

  static const _displayFamily = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.025,
    height: 1.05,
  );


  /// Big headlines. [size] in logical px; scaled down on small screens.
  static TextStyle h1(double size) => _displayFamily.copyWith(fontSize: size);

  static const h2 = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: -0.025,
    height: 1.1,
  );

  static const h3 = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w800,
    fontSize: 18,
    letterSpacing: -0.02,
    height: 1.2,
  );

  static const body = TextStyle(
    fontFamily: text,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const bodySm = TextStyle(
    fontFamily: text,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const label = TextStyle(
    fontFamily: text,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const labelSm = TextStyle(
    fontFamily: text,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  /// All-caps eyebrow text used on cards and section headers.
  static const eyebrow = TextStyle(
    fontFamily: text,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    height: 1.1,
  );

  // ------------------------------------------------------------- theme data
  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.light,
    );
    return _build(
      scheme: baseScheme.copyWith(
        primary: blue,
        onPrimary: Colors.white,
        secondary: pink,
        onSecondary: ink,
        tertiary: mint,
        surface: surface,
        onSurface: ink,
        // Light-mode contrast fix. These tokens are what every semantic text
        // role reads; without them a "white" default can land on a white card.
        onSurfaceVariant: inkSoft,
        surfaceContainerLow: paper,
        surfaceContainer: surface,
        surfaceContainerHigh: cardNight,
        surfaceContainerHighest: chip,
        outline: line,
        outlineVariant: line,
        error: danger,
      ),
      bg: paper,
      fg: ink,
      mutedFg: muted,
    );
  }

  static ThemeData dark() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
    );
    return _build(
      scheme: baseScheme.copyWith(
        primary: const Color(0xFF5C7CFF),
        onPrimary: Colors.white,
        secondary: pink,
        onSecondary: Colors.white,
        tertiary: mint,
        surface: darkSurface,
        onSurface: darkFg,
        onSurfaceVariant: darkMuted,
        surfaceContainerLow: darkBg,
        surfaceContainer: darkSurface,
        surfaceContainerHigh: darkCard,
        surfaceContainerHighest: darkChip,
        error: const Color(0xFFFF6E6E),
        outline: darkLine,
        outlineVariant: darkLine,
      ),
      bg: darkBg,
      fg: darkFg,
      mutedFg: darkMuted,
    );
  }

  static ThemeData _build({
    required ColorScheme scheme,
    required Color bg,
    required Color fg,
    required Color mutedFg,
  }) {
    final isLight = bg == paper;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: text,

      // InkRipple, not InkSparkle. InkSparkle draws a shader-based ripple
      // that is beautiful on a flagship GPU and genuinely janky on the
      // Mali-4xx class GPU in a Redmi 13C. On a 2 GB phone a ripple is
      // not worth a dropped frame.
      splashFactory: InkRipple.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      // Centralised typography. Sizes live here and nowhere else; widgets use
      // Theme.of(context).textTheme or context.text.<role> (semantic_text.dart).
      textTheme: TextTheme(
        displayLarge: h1(40).copyWith(color: fg),
        displayMedium: h1(32).copyWith(color: fg),
        headlineLarge: h2.copyWith(color: fg),
        headlineMedium: h3.copyWith(color: fg),
        headlineSmall: h2.copyWith(color: fg),
        titleLarge: h3.copyWith(color: fg),
        titleMedium: label.copyWith(fontSize: 15, color: fg),
        titleSmall: label.copyWith(color: fg),
        bodyLarge: body.copyWith(color: fg),
        bodyMedium: body.copyWith(color: fg),
        bodySmall: bodySm.copyWith(color: mutedFg),
        labelLarge: label.copyWith(color: fg),
        labelMedium: labelSm.copyWith(color: fg),
        labelSmall: eyebrow.copyWith(color: mutedFg),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: h3.copyWith(color: fg),
        systemOverlayStyle:
            isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rLg)),
      ),
      dividerTheme: DividerThemeData(
        color: isLight ? line : C.darkLine,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isLight ? chip : C.darkChip,
        labelStyle: label.copyWith(color: fg),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: s10, vertical: s4),
      ),
      // One high-emphasis action per view. FilledButton is that action;
      // FilledButton.tonal / OutlinedButton are secondary, TextButton tertiary.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: s24),
          textStyle: label.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
          elevation: 0,
        ),
      ),
      iconTheme: IconThemeData(color: fg),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: mutedFg,
        labelStyle: label.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: label.copyWith(fontWeight: FontWeight.w500),
        indicatorColor: scheme.primary,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return labelSm.copyWith(
            color: active ? scheme.primary : mutedFg,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: active ? scheme.primary : mutedFg,
          );
        }),
        elevation: 0,
        height: 68,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primary.withValues(alpha: 0.16),
          selectedForegroundColor: scheme.primary,
          foregroundColor: mutedFg,
          side: BorderSide(color: isLight ? line : C.darkLine),
          textStyle: labelSm,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          backgroundColor: isLight ? surface : darkSurface,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: s20),
          side: BorderSide(color: isLight ? lineStrong : C.darkLineStrong, width: 1.4),
          textStyle: label.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: label.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? surface : darkCard,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: s16, vertical: s14),
        hintStyle: body.copyWith(color: mutedFg),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rMd),
          borderSide: BorderSide(color: isLight ? lineStrong : C.darkLineStrong, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rMd),
          borderSide: BorderSide(color: isLight ? lineStrong : C.darkLineStrong, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(rMd),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(rXl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: fg,
        contentTextStyle: bodySm.copyWith(color: bg, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rMd)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: isLight ? const Color(0xFFD8D9EC) : C.darkTrack,
        thumbColor: scheme.primary,
        trackHeight: 6,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor:
            isLight ? const Color(0xFFD8D9EC) : C.darkTrack,
        linearMinHeight: 6,
      ),
    );
  }
}

/// Resolved discovery palette. Every discovery screen reads through here so
/// the light and dark variants cannot drift apart.
class N {
  N._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext c) => isDark(c) ? C.night : C.paperNight;
  static Color surface(BuildContext c) =>
      isDark(c) ? C.night2 : C.surfaceNight;
  static Color card(BuildContext c) => isDark(c) ? C.night3 : C.cardNight;
  static Color line(BuildContext c) => isDark(c) ? C.nightLine : C.lineNight;
  static Color fg(BuildContext c) => isDark(c) ? C.nightFg : C.ink;
  static Color muted(BuildContext c) => isDark(c) ? C.nightMuted : C.muted;
  static Color chip(BuildContext c) => isDark(c) ? C.night3 : C.chip;
  static Color activeChip(BuildContext c) => isDark(c) ? C.blue : C.blueDeep;
  static Color onPoster(BuildContext c) => Colors.white;
}

/// How much space a band needs under its thumb.
///
/// The 10–12 band gets 56 dp targets and 8% larger type; a 13–15 gets 48 dp;
/// an adult gets 44 dp. The target is a floor, not a visual size: a 56 dp
/// row can still look calm, it just cannot be missed.
enum Density {
  kid(minTarget: 56, typeScale: 1.08),
  teen(minTarget: 48, typeScale: 1.0),
  adult(minTarget: 44, typeScale: 1.0);

  const Density({required this.minTarget, required this.typeScale});

  final double minTarget;
  final double typeScale;

  static Density fromAge(int age) {
    if (age <= 12) return Density.kid;
    if (age <= 17) return Density.teen;
    return Density.adult;
  }
}
