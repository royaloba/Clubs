import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';

/// The Logbook: a living record of what the student actually did, and who
/// verified it. This is the artefact a parent or a school can see.
///
/// Pass [childName] / [childFullName] when a parent or the kids portal opens
/// it for a child; the header and copy then speak about that child's work
/// instead of the viewer's own.
class LogbookScreen extends StatelessWidget {
  const LogbookScreen({super.key, this.childName, this.childFullName});

  final String? childName;
  final String? childFullName;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final entries = state.logEntries;
    final isChildView = childName != null;
    final who = childFullName ?? childName;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final title = isChildView ? "$childName's work" : 'Logbook';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, 0),
                child: Text(
                  isChildView
                      ? 'Everything $who finished, and who checked it.'
                      : 'Everything you finished, and who checked it.',
                  style: context.text.bodySmallMuted,
                ),
              ),
            ),

            // ---------------------------------------------------------- stats
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(C.s16, C.s16, C.s16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        value: '${entries.length}',
                        label: 'Pieces of work',
                        icon: Icons.menu_book_rounded,
                        tone: Tone.blue,
                      ),
                    ),
                    const SizedBox(width: C.s8),
                    Expanded(
                      child: StatTile(
                        value: '${state.masteredCount}',
                        label: 'Concepts mastered',
                        icon: Icons.psychology_rounded,
                        tone: Tone.mint,
                      ),
                    ),
                    const SizedBox(width: C.s8),
                    Expanded(
                      child: StatTile(
                        value: '${state.points}',
                        label: 'Points',
                        icon: Icons.stars_rounded,
                        tone: Tone.sun,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // -------------------------------------------------------- mastery
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(C.s16, C.s24, C.s16, 0),
                child: LeafCard(
                  radius: C.rLg,
                  soft: 1,
                  padding: const EdgeInsets.all(C.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.trending_up_rounded,
                            size: 17,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text('SKILL TREE', style: context.text.eyebrow),
                        ],
                      ),
                      const SizedBox(height: C.s12),
                      ...state.mastery.map((m) => _MasteryRow(m: m)),
                    ],
                  ),
                ),
              ),
            ),

            // ------------------------------------------- club progress (child)
            if (isChildView)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(C.s16, C.s24, C.s16, 0),
                  child: LeafCard(
                    radius: C.rLg,
                    soft: 1,
                    padding: const EdgeInsets.all(C.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              size: 17,
                              color: dark ? C.sun : const Color(0xFF8C6200),
                            ),
                            const SizedBox(width: 6),
                            Text('CLUB PROGRESS', style: context.text.eyebrow),
                          ],
                        ),
                        const SizedBox(height: C.s12),
                        ...state.clubLevels.map(
                          (l) => Padding(
                            padding: const EdgeInsets.only(bottom: C.s12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l.clubTitle,
                                        style: context.text.cardTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: C.s8),
                                    Text(
                                      'Level ${l.level}',
                                      style: context.text.caption,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: C.s6),
                                MeterBar(value: l.progress, height: 5),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // -------------------------------------------------------- entries
            SliverToBoxAdapter(
              child: SectionHeader(
                title: isChildView ? "$childName's Work" : 'Your work',
                subtitle: isChildView
                    ? 'Club progress and verified submissions for $who'
                    : 'Verified by your mentor',
                padding:
                    const EdgeInsets.fromLTRB(C.s16, C.s24, C.s16, C.s12),
              ),
            ),

            if (entries.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.auto_stories_rounded,
                  title: isChildView
                      ? "$who's logbook is empty"
                      : 'Your logbook is empty',
                  body: isChildView
                      ? 'When $who finishes a Tutor lesson or passes an '
                          'Assess quiz it lands here — with the mentor\'s '
                          'name on it.'
                      : 'Finish a Tutor lesson or pass an Assess quiz and it '
                          'lands here — with your mentor\'s name on it.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(C.s16, 0, C.s16, C.s28),
                sliver: SliverList.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: C.s10),
                  itemBuilder: (context, i) => _LogCard(entry: entries[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MasteryRow extends StatelessWidget {
  const _MasteryRow({required this.m});
  final Mastery m;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tone = switch (m.level) {
      3 => Tone.mint,
      2 => Tone.sun,
      1 => Tone.blue,
      _ => Tone.plain,
    };
    final labelColor = switch (tone) {
      Tone.sun => dark ? C.sun : const Color(0xFF8C6200),
      Tone.mint => dark ? C.mint : const Color(0xFF167E5B),
      Tone.blue => dark ? const Color(0xFFA0A0FF) : C.blue,
      Tone.pink => dark ? C.pink : const Color(0xFFB82962),
      Tone.plain => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: C.s12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.concept,
                  style: C.label.copyWith(
                    fontSize: 13.5,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                MeterBar(
                  value: (m.level + 1) / 4,
                  color: tone.base,
                  height: 5,
                ),
              ],
            ),
          ),
          const SizedBox(width: C.s10),
          SizedBox(
            width: 78,
            child: Text(
              m.label,
              textAlign: TextAlign.right,
              style: C.labelSm.copyWith(
                color: labelColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.entry});
  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final tone = entry.mode.tone;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Crisp white on deep C.blue in both themes, dark C.ink on bright tones.
    final onTone =
        (tone == Tone.sun || tone == Tone.mint || tone == Tone.pink)
            ? C.ink
            : Colors.white;
    final verifiedColor = dark ? C.mint : const Color(0xFF167E5B);
    final quoteColor = switch (tone) {
      Tone.sun => dark ? C.sun : const Color(0xFF8C6200),
      Tone.mint => dark ? C.mint : const Color(0xFF167E5B),
      Tone.pink => dark ? C.pink : const Color(0xFFB82962),
      Tone.blue => dark ? const Color(0xFFA0A0FF) : C.blue,
      Tone.plain => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return LeafCard(
      tone: tone,
      radius: C.rLg,
      soft: 0,
      padding: const EdgeInsets.all(C.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tone.base,
                  shape: BoxShape.circle,
                ),
                child: Icon(entry.mode.icon, size: 19, color: onTone),
              ),
              const SizedBox(width: C.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: C.h3.copyWith(
                        fontSize: 15.5,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${entry.clubTitle} · ${DateFormat('d MMM yyyy').format(entry.completedAt)}',
                      style: context.text.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (entry.verifiedByMentor)
                Tooltip(
                  message: 'Verified by mentor',
                  child: Icon(Icons.verified_rounded,
                      size: 18, color: verifiedColor),
                ),
            ],
          ),
          if (entry.note != null) ...[
            const SizedBox(height: C.s10),
            Container(
              padding: const EdgeInsets.all(C.s12),
              decoration: BoxDecoration(
                color: dark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(C.rMd),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.format_quote_rounded, size: 15, color: quoteColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.note!,
                      style: context.text.bodySmallMuted,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: C.s10),
          Row(
            children: [
              if (entry.mentorName != null) ...[
                Avatar(
                  name: entry.mentorName!,
                  size: 20,
                  seed: entry.mentorName!.length,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    entry.mentorName!,
                    style: context.text.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              Pill(
                text: '+${entry.points} pts',
                tone: Tone.sun,
                dense: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
