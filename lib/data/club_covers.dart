/// Bundled studio-grade club cover artwork and hero visuals.
///
/// Shipped directly inside `assets/images/` (each ~30 KB JPEG) so every club
/// card and hero renders instantaneously at 0 ms offline on budget Android
/// phones and slow connections. Always decoded at display size (`cacheWidth`).
library;

import '../models/models.dart';

class ClubCovers {
  ClubCovers._();

  /// Auth screen editorial header artwork (16:9).
  static const String authHero = 'assets/images/auth_hero.jpg';

  /// Bespoke 3D studio illustrations for the 4 flagship live clubs.
  static const String physicsArt = 'assets/images/club_physics.jpg';
  static const String mathArt = 'assets/images/club_math.jpg';
  static const String roboticsArt = 'assets/images/club_robotics.jpg';
  static const String aiArt = 'assets/images/club_ai.jpg';

  static const Map<String, String> _byClubId = {
    // Live Supabase starter clubs.
    '30000000-0000-4000-8000-000000000001': physicsArt,
    '30000000-0000-4000-8000-000000000002': mathArt,
    '30000000-0000-4000-8000-000000000003': roboticsArt,
    '30000000-0000-4000-8000-000000000004': aiArt,
    // Legacy/test club IDs.
    'c_biomedical': 'assets/images/club-biomedical.jpg',
    'c_mechatronics': roboticsArt,
    'c_aerospace': 'assets/images/club-aerospace.jpg',
    'c_ai_engineering': aiArt,
    'c_science': physicsArt,
    'c_code': 'assets/images/club-coding.jpg',
  };

  /// Portal heroes (Kids and Companies).
  static const String kidsHero = 'assets/images/portal-kids.jpg';
  static const String companiesHero = 'assets/images/portal-companies.jpg';

  /// The bundled asset for an exact [clubId], if mapped.
  static String? assetFor(String clubId) => _byClubId[clubId];

  /// Smart bundled artwork lookup for any [Club]: checks exact club ID first,
  /// then matches title/category/subject keywords so newly created clubs also
  /// receive crisp studio artwork offline when no custom network cover exists.
  static String? assetForClub(Club club) {
    final direct = _byClubId[club.id];
    if (direct != null) return direct;
    final key =
        '${club.title} ${club.category} ${club.subjectCode ?? ''} ${club.tags.join(' ')}'
            .toLowerCase();
    if (key.contains('robot') ||
        key.contains('mechatron') ||
        key.contains('mechanic') ||
        key.contains('engine')) {
      return roboticsArt;
    }
    if (key.contains('math') ||
        key.contains('mth') ||
        key.contains('algebra') ||
        key.contains('calc') ||
        key.contains('geom')) {
      return mathArt;
    }
    if (key.contains('ai') ||
        key.contains('digital') ||
        key.contains('neural') ||
        key.contains('tech') ||
        key.contains('dgt')) {
      return aiArt;
    }
    if (key.contains('phys') ||
        key.contains('circuit') ||
        key.contains('chem') ||
        key.contains('science') ||
        key.contains('lab')) {
      return physicsArt;
    }
    if (key.contains('code') || key.contains('coding') || key.contains('prog')) {
      return 'assets/images/club-coding.jpg';
    }
    if (key.contains('aero') || key.contains('space')) {
      return 'assets/images/club-aerospace.jpg';
    }
    if (key.contains('bio') || key.contains('med')) {
      return 'assets/images/club-biomedical.jpg';
    }
    return null;
  }
}
