import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/cover_art_service.dart';
import '../state/app_state.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';
import 'club_workspace_screen.dart';
import 'search_screen.dart';

/// YouTube Subscriptions-style My Clubs screen.
///
/// Displays a horizontal strip of circular club avatars with live activity dots
/// and an `All` filter at the top, followed by full-bleed 16:9 joined-club
/// cards with one-tap launchers to Path, Tutor Chat, Imagine 3D, and Assess.
class MyClubsScreen extends StatefulWidget {
  const MyClubsScreen({super.key});

  @override
  State<MyClubsScreen> createState() => _MyClubsScreenState();
}

class _MyClubsScreenState extends State<MyClubsScreen> {
  String? _selectedClubId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final joined = state.myClubs;
    final visible = _selectedClubId == null
        ? joined
        : joined.where((c) => c.id == _selectedClubId).toList();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => state.refreshClubs(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // ---------------------------------------- Top Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(C.s16, C.s10, C.s10, C.s8),
                  child: Row(
                    children: [
                      const ClubesLogo(size: 26),
                      const SizedBox(width: C.s8),
                      Text(
                        'My Clubs',
                        style: C.h2.copyWith(
                          fontSize: 22,
                          letterSpacing: -0.6,
                          color: scheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Search clubs',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SearchScreen(),
                          ),
                        ),
                        icon: ClubesIcon(
                          ClubesGlyph.search,
                          size: 21,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (joined.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No clubs joined yet',
                    body: 'Explore clubs on Home to join your first class or start mentoring your own.',
                    action: Wrap(
                      spacing: C.s10,
                      children: [
                        FilledButton(
                          onPressed: () => state.tabRequest.value = 0,
                          child: const Text('Browse clubs'),
                        ),
                        OutlinedButton(
                          onPressed: () => state.setMentorWorkspace(true),
                          child: const Text('Mentor a club'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                // ---------------------------------------- Subscriptions Avatar Strip
                SliverToBoxAdapter(
                  child: Container(
                    height: 98,
                    padding: const EdgeInsets.only(top: C.s6, bottom: C.s6),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: dark ? C.darkLine : C.line,
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(left: C.s16, right: C.s8),
                            itemCount: joined.length,
                            separatorBuilder: (_, _) => const SizedBox(width: C.s14),
                            itemBuilder: (context, i) {
                              final c = joined[i];
                              final active = _selectedClubId == c.id;
                              return _ClubAvatarDot(
                                club: c,
                                selected: active,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedClubId = active ? null : c.id;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        // Far-right "All" button (YouTube Subscriptions style)
                        Padding(
                          padding: const EdgeInsets.only(right: C.s10),
                          child: TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedClubId = null);
                            },
                            child: Text(
                              'All',
                              style: C.label.copyWith(
                                color: _selectedClubId == null
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: C.s12)),

                // ---------------------------------------- Feed of Joined Clubs
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(C.s14, 0, C.s14, C.s32),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: C.s16),
                    itemBuilder: (context, i) {
                      final club = visible[i];
                      return _SubscribedClubFeedItem(club: club, index: i);
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ClubAvatarDot extends StatelessWidget {
  const _ClubAvatarDot({
    required this.club,
    required this.selected,
    required this.onTap,
  });

  final Club club;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(2.2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? scheme.primary
                          : (dark ? C.darkLineStrong : C.lineStrong),
                      width: selected ? 2.4 : 1.2,
                    ),
                  ),
                  child: ClipOval(
                    child: CoverArt(
                      club: club,
                      width: 52,
                      height: 52,
                      radius: 0,
                      showTitle: false,
                    ),
                  ),
                ),
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: club.tone.base,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: dark ? C.darkBg : C.surface,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              club.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: C.labelSm.copyWith(
                fontSize: 11,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscribedClubFeedItem extends StatelessWidget {
  const _SubscribedClubFeedItem({required this.club, required this.index});

  final Club club;
  final int index;

  void _openTab(BuildContext context, int tab) {
    context.read<AppState>().openClub(club.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClubWorkspaceScreen(clubId: club.id, initialTab: tab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClubCard(
          club: club,
          index: index,
          onTap: () => _openTab(context, 0),
          onPreview: () {
            context.read<AppState>().openClub(club.id);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ClubDetailScreen(clubId: club.id),
              ),
            );
          },
          onOpenChat: () => _openTab(context, 1),
        ),
        const SizedBox(height: C.s8),
        // Instant Workspace Jump Strip (Path · Tutor Chat · Imagine 3D · Assess)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _JumpPill(
                glyph: ClubesGlyph.path,
                label: 'Subtopics',
                dark: dark,
                scheme: scheme,
                onTap: () => _openTab(context, 0),
              ),
              const SizedBox(width: C.s8),
              _JumpPill(
                glyph: ClubesGlyph.tutorChat,
                label: 'Tutor Chat',
                dark: dark,
                scheme: scheme,
                onTap: () => _openTab(context, 1),
              ),
              const SizedBox(width: C.s8),
              _JumpPill(
                glyph: ClubesGlyph.imagine3d,
                label: 'Imagine 3D',
                dark: dark,
                scheme: scheme,
                onTap: () => _openTab(context, 2),
              ),
              const SizedBox(width: C.s8),
              _JumpPill(
                glyph: ClubesGlyph.assess,
                label: 'Assess',
                dark: dark,
                scheme: scheme,
                onTap: () => _openTab(context, 3),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JumpPill extends StatelessWidget {
  const _JumpPill({
    required this.glyph,
    required this.label,
    required this.dark,
    required this.scheme,
    required this.onTap,
  });

  final ClubesGlyph glyph;
  final String label;
  final bool dark;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: dark ? C.darkChip : C.chip,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: dark ? C.darkLine : C.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClubesIcon(glyph, size: 15, color: scheme.onSurface),
            const SizedBox(width: 6),
            Text(
              label,
              style: C.labelSm.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
