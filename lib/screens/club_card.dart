import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/cover_art_service.dart';
import '../state/app_state.dart';

/// Captivating YouTube-inspired widescreen Club Feed Card.
///
/// Features a full-bleed 16:9 studio cover art hero with bottom-right pill
/// badge, optional bottom-edge progress bar for joined clubs, bold title,
/// mentor avatar metadata row, and clean right-aligned quick actions
/// (Preview before opening, Chat jump, and Bookmark save).
class ClubCard extends StatelessWidget {
  const ClubCard({
    super.key,
    required this.club,
    this.onTap,
    this.onPreview,
    this.onOpenChat,
    this.index = 0,
    this.dense = false,
    this.showLevel = false,
  });

  final Club club;
  final VoidCallback? onTap;
  final VoidCallback? onPreview;
  final VoidCallback? onOpenChat;
  final int index;
  final bool dense;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final saved = state.isSaved(club.id);
    final joined = state.myClubIds.contains(club.id) || club.mentor.id == state.user.id;
    final progress = joined ? state.progressForClub(club.id) : 0.0;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = dark ? C.darkCard : C.surface;
    final badgeText = club.isPaid ? '${club.weeks}w · ${club.priceLabel}' : '${club.weeks}w · Free';

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark ? C.darkLine : C.line,
          width: 1,
        ),
        boxShadow: dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashColor: club.tone.base.withValues(alpha: 0.12),
          highlightColor: club.tone.base.withValues(alpha: 0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------------------------------------- 16:9 Hero Thumbnail
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'club_art_${club.id}',
                      child: LayoutBuilder(
                        builder: (context, constraints) => CoverArt(
                          club: club,
                          width: constraints.maxWidth.isFinite ? constraints.maxWidth : 360,
                          height: constraints.maxHeight.isFinite ? constraints.maxHeight : 202,
                          radius: 0,
                          showTitle: false,
                        ),
                      ),
                    ),
                    // Subtle bottom scrim for crisp badge legibility
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 54,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.72),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Top-left category pill
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.74),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: club.tone.base,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              club.category,
                              style: C.labelSm.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Top-right joined / mentor status pill
                    if (joined)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: club.mentor.id == state.user.id
                                ? C.blue
                                : const Color(0xFF123024),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: club.mentor.id == state.user.id
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : C.mint.withValues(alpha: 0.45),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            club.mentor.id == state.user.id ? 'Mentoring' : 'Joined',
                            style: C.labelSm.copyWith(
                              color: club.mentor.id == state.user.id ? Colors.white : C.mint,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    // Bottom-right duration / price pill (YouTube timestamp style)
                    Positioned(
                      right: 10,
                      bottom: progress > 0 ? 11 : 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.84),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          badgeText,
                          style: C.labelSm.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    // Bottom-edge progress bar (YouTube watched-bar style)
                    if (joined && progress > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          height: 3.5,
                          color: Colors.white.withValues(alpha: 0.22),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress.clamp(0.04, 1.0),
                            child: ColoredBox(color: club.tone.base),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ---------------------------------------- Title & Metadata Row
              Padding(
                padding: const EdgeInsets.fromLTRB(C.s14, C.s12, C.s10, C.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: C.h3.copyWith(
                        fontSize: 16.5,
                        height: 1.2,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (club.focus.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        club.focus,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmallMuted,
                      ),
                    ],
                    const SizedBox(height: C.s10),
                    Row(
                      children: [
                        Avatar(
                          name: club.mentor.name,
                          size: 32,
                          seed: club.mentor.name.length,
                          imageUrl: club.mentor.avatarUrl,
                        ),
                        const SizedBox(width: C.s10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      club.mentor.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.caption.copyWith(
                                        color: scheme.onSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (club.mentor.verified) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 13,
                                      color: scheme.primary,
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${club.members} learners · ${club.weeks} weeks',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.caption,
                              ),
                            ],
                          ),
                        ),
                        // Quick Action Icons (YouTube-style sleek right bar)
                        if (onPreview != null)
                          IconButton(
                            tooltip: 'Preview club',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onPreview!();
                            },
                            visualDensity: VisualDensity.compact,
                            icon: ClubesIcon(
                              ClubesGlyph.preview,
                              size: 19,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (onOpenChat != null)
                          IconButton(
                            tooltip: 'Tutor Chat',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onOpenChat!();
                            },
                            visualDensity: VisualDensity.compact,
                            icon: ClubesIcon(
                              ClubesGlyph.tutorChat,
                              size: 19,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        IconButton(
                          tooltip: saved ? 'Remove saved' : 'Save club',
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            state.toggleSave(club.id);
                          },
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            saved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 20,
                            color: saved ? scheme.primary : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
