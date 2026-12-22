import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/theme/clubes_theme.dart';
import '../core/widgets/animated_logo.dart';
import '../core/widgets/game_ui.dart';
import '../data/club_covers.dart';
import '../models/models.dart';
import '../models/tone.dart';
import 'gemini_client.dart';
import 'performance_profile.dart';

/// Generates and caches AI club covers, with a deterministic procedural
/// fallback so a poster is never a grey box.
///
/// The Gemini key is free-tier and 429s constantly, so every failure path
/// degrades into [ProceduralCoverPainter] art. A failed club is never retried
/// more than once per session and successful covers are persisted to
/// SharedPreferences as base64.
class CoverArtService {
  static final CoverArtService shared = CoverArtService._();
  CoverArtService._();

  static const int _maxConcurrent = 2;
  static const String _prefsKey = 'cover_art_cache_v1';
  static const int _maxPersisted = 24;

  final Map<String, Uint8List?> _cache = <String, Uint8List?>{};
  final Map<String, Completer<Uint8List?>> _inFlight =
      <String, Completer<Uint8List?>>{};
  final Set<String> _failed = <String>{};
  final List<Club> _queue = <Club>[];
  int _active = 0;
  bool _prefsLoaded = false;

  /// Cover bytes for [club], or null when generation is disabled or failed
  /// (the caller falls back to bundled assets or procedural art). Never throws.
  Future<Uint8List?> coverFor(Club club) {
    // Never fire client-side image generation when no Gemini key is configured
    // (production routes covers through bundled assets or server-side CDN).
    if (!AppConfig.hasGeminiKey) {
      return SynchronousFuture<Uint8List?>(null);
    }
    final id = club.id;
    if (_cache.containsKey(id)) {
      return SynchronousFuture<Uint8List?>(_cache[id]);
    }
    if (_failed.contains(id)) {
      return SynchronousFuture<Uint8List?>(null);
    }
    final running = _inFlight[id];
    if (running != null) return running.future;

    if (!_prefsLoaded) {
      _prefsLoaded = true;
      _loadPersisted();
    }

    final completer = Completer<Uint8List?>();
    _inFlight[id] = completer;
    _queue.add(club);
    _pump();
    return completer.future;
  }

  void _pump() {
    while (_active < _maxConcurrent && _queue.isNotEmpty) {
      final club = _queue.removeAt(0);
      _active++;
      _generate(club);
    }
  }

  Future<void> _generate(Club club) async {
    Uint8List? bytes;
    try {
      bytes = await GeminiClient.shared.image(
        _promptFor(club),
        aspectRatio: '2:3',
      ).timeout(const Duration(seconds: 45));
    } catch (_) {
      bytes = null;
    }
    _active--;
    _finish(club, bytes);
    _pump();
  }

  void _finish(Club club, Uint8List? bytes) {
    final pending = _inFlight.remove(club.id);
    if (bytes == null || bytes.isEmpty) {
      _failed.add(club.id);
      _cache[club.id] = null;
    } else {
      _cache[club.id] = bytes;
      _persist(club.id, bytes);
    }
    if (pending != null && !pending.isCompleted) {
      pending.complete(_cache[club.id]);
    }
  }

  /// Rich, deterministic prompt. Same club always asks for the same poster.
  String _promptFor(Club club) {
    final subject = (club.focus.isNotEmpty ? club.focus : club.title)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return 'editorial 2:3 poster illustration, dark cinematic, bold playful '
        'vector shapes, blue #3B3BF5 / pink #FF6FA5 / yellow #FFCF33 accents, '
        'NO text, NO letters, child-friendly, high contrast, flat shading, '
        'theme: ${club.category.toLowerCase()}, subject: $subject';
  }

  // ------------------------------------------------------------ persistence

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in map.entries) {
        try {
          final bytes = base64Decode(entry.value as String);
          if (!_cache.containsKey(entry.key)) _cache[entry.key] = bytes;
        } catch (_) {
          // Ignore one corrupt entry; the rest still load.
        }
      }
    } catch (_) {
      // Persistence is a bonus; never break generation.
    }
  }

  void _persist(String id, Uint8List bytes) {
    // Fire-and-forget; persistence must never affect UI timing.
    () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_prefsKey);
        final map = raw == null
            ? <String, String>{}
            : (jsonDecode(raw) as Map<String, dynamic>)
                .map((k, v) => MapEntry(k, v as String));
        map[id] = base64Encode(bytes);
        while (map.length > _maxPersisted) {
          map.remove(map.keys.first);
        }
        await prefs.setString(_prefsKey, jsonEncode(map));
      } catch (_) {
        // Ignore.
      }
    }();
  }
}

// ---------------------------------------------------------------------------
// CoverArt widget
// ---------------------------------------------------------------------------

/// A 2:3-style club poster. States, in order:
///  1. `club.cover` starts with http -> network image.
///  2. AI generation in flight -> animated [LogoPlaceholder].
///  3. AI bytes ready -> `Image.memory` with fade-in.
///  4. Failure / quota exceeded -> deterministic [ProceduralCoverPainter].
class CoverArt extends StatefulWidget {
  const CoverArt({
    super.key,
    required this.club,
    this.width,
    this.height,
    this.radius = 12,
    this.rank,
    this.badge,
    this.showTitle = true,
    this.progress,
    this.playOverlay = false,
    this.onTap,
  });

  final Club club;
  final double? width;
  final double? height;
  final double radius;

  /// When set, renders a [RankBadge] (TOP 10 rails).
  final int? rank;

  /// When set, renders a [NewBadge] ("NEW", "Recently Added").
  final String? badge;

  final bool showTitle;
  final double? progress;
  final bool playOverlay;
  final VoidCallback? onTap;

  @override
  State<CoverArt> createState() => _CoverArtState();
}

class _CoverArtState extends State<CoverArt> {
  Uint8List? _bytes;
  bool _loading = false;
  bool _revealed = false;

  bool get _isNetwork {
    final cover = widget.club.cover;
    return cover != null && cover.startsWith('http');
  }

  bool get _hasBundledAsset => ClubCovers.assetForClub(widget.club) != null;

  @override
  void initState() {
    super.initState();
    if (!_isNetwork && !_hasBundledAsset && AppConfig.hasGeminiKey) {
      _generate();
    }
  }

  @override
  void didUpdateWidget(CoverArt old) {
    super.didUpdateWidget(old);
    if (old.club.id != widget.club.id) {
      _bytes = null;
      _revealed = false;
      _loading = false;
      if (!_isNetwork && !_hasBundledAsset && AppConfig.hasGeminiKey) {
        _generate();
      }
    }
  }

  Future<void> _generate() async {
    if (_loading || !AppConfig.hasGeminiKey || _hasBundledAsset) return;
    final requestedId = widget.club.id;
    _loading = true;
    final bytes = await CoverArtService.shared.coverFor(widget.club);
    if (!mounted || widget.club.id != requestedId) return;
    setState(() {
      _bytes = bytes;
      _loading = false;
    });
  }

  int _decodeWidth(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final displayTarget = ((widget.width ?? 160) * dpr).round().clamp(160, 720);
    try {
      final cap = Provider.of<PerformanceProfile>(context, listen: false)
          .cardDecodeWidth;
      return math.min(displayTarget, cap);
    } catch (_) {
      return displayTarget;
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildArt(context),
            if (widget.showTitle) _buildScrim(context),
            if (widget.showTitle) _buildTitle(context),
            if (widget.badge != null)
              Positioned(
                top: 8,
                left: 8,
                child: NewBadge(label: widget.badge!),
              ),
            if (widget.rank != null)
              Positioned(
                top: 8,
                left: 8,
                child: RankBadge(rank: widget.rank!),
              ),
            if ((widget.width ?? 160) >= 110)
              const Positioned(
                top: 8,
                right: 8,
                child: ClubesMark(size: 18),
              ),
            if (widget.playOverlay)
              Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.45),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            if (widget.progress != null)
              Positioned(
                left: 10,
                right: 10,
                bottom: 6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: widget.progress!.clamp(0.0, 1.0),
                    minHeight: 3,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(C.blue),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return BouncePress(
      onTap: widget.onTap,
      child: child,
    );
  }

  Widget _buildArt(BuildContext context) {
    final decodeW = _decodeWidth(context);
    // Bundled photography ships first: the four flagship engineering
    // clubs and the most-visible base clubs get real covers that render
    // identically offline. Decode at display size per the perf rules.
    final asset = ClubCovers.assetForClub(widget.club);
    if (asset != null && !_isNetwork) {
      return Image.asset(
        asset,
        cacheWidth: decodeW,
        filterQuality: FilterQuality.medium,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => ProceduralCover(
            club: widget.club,
            size: Size(widget.width ?? 160, widget.height ?? 240)),
      );
    }
    if (_isNetwork) {
      return Image.network(
        widget.club.cover!,
        cacheWidth: decodeW,
        filterQuality: FilterQuality.low,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            ProceduralCover(club: widget.club, size: Size(widget.width ?? 160, widget.height ?? 240)),
        frameBuilder: (context, child, frame, wasSync) {
          if (wasSync || (frame != null && frame > 0)) return child;
          return ProceduralCover(club: widget.club, size: Size(widget.width ?? 160, widget.height ?? 240));
        },
      );
    }
    if (AppConfig.hasGeminiKey && _loading && _bytes == null) {
      return LogoPlaceholder(
        width: widget.width ?? 160,
        height: widget.height ?? 240,
        radius: widget.radius,
        label: 'Crafting cover',
      );
    }
    final bytes = _bytes;
    if (bytes != null) {
      return AnimatedOpacity(
        opacity: _revealed ? 1 : 0,
        duration: C.base,
        curve: C.curve,
        onEnd: () {},
        child: Image.memory(
          bytes,
          cacheWidth: decodeW,
          filterQuality: FilterQuality.low,
          fit: BoxFit.cover,
          frameBuilder: (context, child, frame, wasSync) {
            if (!_revealed) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _revealed = true);
              });
            }
            return child;
          },
          errorBuilder: (_, _, _) =>
              ProceduralCover(club: widget.club, size: Size(widget.width ?? 160, widget.height ?? 240)),
        ),
      );
    }
    return ProceduralCover(
      club: widget.club,
      size: Size(widget.width ?? 160, widget.height ?? 240),
    );
  }

  Widget _buildScrim(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.35, 1.0],
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.72),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          widget.club.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: C.h1(14).copyWith(
            color: Colors.white,
            height: 1.1,
            letterSpacing: -0.01,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Procedural cover
// ---------------------------------------------------------------------------

/// Deterministic vector cover drawn from `club.id.hashCode` + the club's
/// tone. Gradient sky, big geometric shapes, orbit rings and a category
/// glyph. Never grey, always colourful.
class ProceduralCover extends StatelessWidget {
  const ProceduralCover({super.key, required this.club, this.size = const Size(160, 240)});

  final Club club;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.width,
      height: size.height,
      child: CustomPaint(
        painter: ProceduralCoverPainter(club: club),
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: ClubesMark(size: 16),
          ),
        ),
      ),
    );
  }
}

/// Abstract glyph per category keyword, drawn with pure canvas primitives.
enum _Glyph { orbit, blocks, wave, star, spark }

class ProceduralCoverPainter extends CustomPainter {
  ProceduralCoverPainter({required this.club}) : seed = club.id.hashCode;

  final Club club;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final base = club.tone.base;

    // -- gradient sky ---------------------------------------------------------
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(base, Colors.black, 0.45)!,
          Color.lerp(base, Colors.black, 0.72)!,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final accent = _accent(rng);
    final accent2 = _accent2(rng, accent);

    // -- sun / big circle -----------------------------------------------------
    canvas.drawCircle(
      Offset(size.width * (0.62 + rng.nextDouble() * 0.2),
          size.height * (0.16 + rng.nextDouble() * 0.08)),
      size.width * 0.26,
      Paint()..color = accent.withValues(alpha: 0.9),
    );

    // -- orbit rings ----------------------------------------------------------
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.02
      ..color = Colors.white.withValues(alpha: 0.28);
    final ringCenter = Offset(size.width * 0.5, size.height * 0.34);
    canvas.drawOval(
      Rect.fromCenter(
        center: ringCenter,
        width: size.width * 0.95,
        height: size.width * 0.55,
      ),
      ringPaint,
    );
    canvas.save();
    canvas.translate(ringCenter.dx, ringCenter.dy);
    canvas.rotate(rng.nextDouble() * 0.5 + 0.3);
    canvas.translate(-ringCenter.dx, -ringCenter.dy);
    canvas.drawOval(
      Rect.fromCenter(
        center: ringCenter,
        width: size.width * 1.1,
        height: size.width * 0.7,
      ),
      ringPaint..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.restore();

    // -- hills / ground -------------------------------------------------------
    final hillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.78);
    hillPath.quadraticBezierTo(
      size.width * 0.45,
      size.height * 0.60,
      size.width,
      size.height * 0.82,
    );
    hillPath.lineTo(size.width, size.height);
    hillPath.close();
    canvas.drawPath(
      hillPath,
      Paint()..color = Color.lerp(base, Colors.black, 0.62)!,
    );
    canvas.drawPath(
      hillPath
        ..moveTo(0, size.height)
        ..lineTo(0, size.height * 0.9)
        ..quadraticBezierTo(
          size.width * 0.55,
          size.height * 0.74,
          size.width,
          size.height * 0.9,
        )
        ..lineTo(size.width, size.height)
        ..close(),
      Paint()..color = Color.lerp(base, Colors.black, 0.85)!,
    );

    // -- floating shapes ------------------------------------------------------
    for (var i = 0; i < 4; i++) {
      final shapePaint = Paint()
        ..color = (i.isEven ? accent2 : Colors.white).withValues(alpha: 0.5);
      final p = Offset(
        size.width * (0.08 + rng.nextDouble() * 0.84),
        size.height * (0.3 + rng.nextDouble() * 0.35),
      );
      final r = size.width * (0.03 + rng.nextDouble() * 0.05);
      switch (rng.nextInt(3)) {
        case 0:
          canvas.drawCircle(p, r, shapePaint);
        case 1:
          canvas.drawArc(Rect.fromCircle(center: p, radius: r), 0.2, 4.4, false,
              shapePaint..style = PaintingStyle.stroke..strokeWidth = r * 0.5);
        default:
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(rng.nextDouble() * math.pi);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.2),
              Radius.circular(r * 0.4),
            ),
            shapePaint,
          );
          canvas.restore();
      }
    }

    // -- category glyph -------------------------------------------------------
    _drawGlyph(canvas, size, _glyphFor(club.category), accent2);
  }

  _Glyph _glyphFor(String category) {
    final c = category.toLowerCase();
    if (c.contains('scien') || c.contains('space') || c.contains('stem')) {
      return _Glyph.orbit;
    }
    if (c.contains('code') || c.contains('robot') || c.contains('tech')) {
      return _Glyph.blocks;
    }
    if (c.contains('art') || c.contains('design') || c.contains('music')) {
      return _Glyph.wave;
    }
    if (c.contains('math') || c.contains('chess') || c.contains('read')) {
      return _Glyph.star;
    }
    return _Glyph.spark;
  }

  void _drawGlyph(Canvas canvas, Size size, _Glyph glyph, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045
      ..strokeCap = StrokeCap.round;
    final c = Offset(size.width * 0.5, size.height * 0.4);
    final r = size.width * 0.3;
    switch (glyph) {
      case _Glyph.orbit:
        canvas.drawCircle(c, r * 0.55, Paint()..color = color.withValues(alpha: 0.9));
        canvas.drawArc(
          Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.1),
          -0.5,
          3.6,
          false,
          paint,
        );
      case _Glyph.blocks:
        for (var bi = 0; bi < 3; bi++) {
          final dx = (bi - 1) * r * 0.8;
          final odd = bi.isOdd;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(c.dx + dx, c.dy + (odd ? r * 0.4 : -r * 0.2)),
                width: r * 0.62,
                height: r * 0.62,
              ),
              Radius.circular(r * 0.16),
            ),
            odd
                ? (Paint()..color = color.withValues(alpha: 0.9))
                : (paint..style = PaintingStyle.stroke),
          );
        }
      case _Glyph.wave:
        final path = Path()
          ..moveTo(c.dx - r, c.dy);
        path.cubicTo(c.dx - r * 0.5, c.dy - r * 0.9, c.dx, c.dy + r * 0.9,
            c.dx + r, c.dy);
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(c.dx + r * 0.9, c.dy - r * 0.6), r * 0.14,
            Paint()..color = color);
      case _Glyph.star:
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final angle = -math.pi / 2 + i * math.pi / 5;
          final rad = i.isEven ? r * 0.7 : r * 0.3;
          final p = Offset(
            c.dx + rad * math.cos(angle),
            c.dy + rad * math.sin(angle),
          );
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9));
      case _Glyph.spark:
        canvas.drawLine(
            Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), paint);
        canvas.drawLine(
            Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), paint);
        canvas.drawLine(
            Offset(c.dx - r * 0.7, c.dy - r * 0.7),
            Offset(c.dx + r * 0.7, c.dy + r * 0.7),
            paint..strokeWidth = size.width * 0.028);
    }
  }

  Color _accent(math.Random rng) {
    final pool = [C.sun, C.pink, C.mint, C.blue];
    return pool[seed.abs() % pool.length];
  }

  Color _accent2(math.Random rng, Color avoid) {
    final pool = [C.sun, C.pink, C.mint, C.blue]..remove(avoid);
    return pool[seed.abs() ~/ 7 % pool.length];
  }

  @override
  bool shouldRepaint(ProceduralCoverPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.club.tone != club.tone;
}
