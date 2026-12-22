import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../services/performance_profile.dart';
import '../state/app_state.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';
import 'club_workspace_screen.dart';
import 'search_screen.dart';

/// Captivating YouTube-inspired Clubes Home feed.
///
/// Features a pitch-black/clean-white top bar, pill category strip, and
/// full-bleed 16:9 club cards with instant Club Preview before entering.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _categories = <String>[
    'All',
    'Science',
    'Engineering',
    'Tech',
    'Math',
    'Creative',
    'Requests',
  ];

  String _selectedCategory = 'All';

  bool _matchesCategory(Club club) {
    if (_selectedCategory == 'All') return true;
    final combined =
        '${club.category} ${club.title} ${club.tags.join(' ')} ${club.subjectCode ?? ''}'
            .toLowerCase();
    return switch (_selectedCategory) {
      'Science' => combined.contains('science') ||
          combined.contains('phy') ||
          combined.contains('chm') ||
          combined.contains('bio') ||
          combined.contains('physics'),
      'Engineering' => combined.contains('engineering') ||
          combined.contains('mechatronics') ||
          combined.contains('robotics') ||
          combined.contains('aerospace') ||
          combined.contains('biomedical'),
      'Tech' => combined.contains('tech') ||
          combined.contains('ai') ||
          combined.contains('dgt') ||
          combined.contains('coding') ||
          combined.contains('code'),
      'Creative' => combined.contains('creative') ||
          combined.contains('write') ||
          combined.contains('art') ||
          combined.contains('design'),
      'Math' => combined.contains('math') ||
          combined.contains('mth') ||
          combined.contains('algebra') ||
          combined.contains('geometry'),
      _ => true,
    };
  }

  void _openPreview(BuildContext context, AppState state, Club club) {
    state.openClub(club.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClubDetailScreen(clubId: club.id),
      ),
    );
  }

  void _openClub(BuildContext context, AppState state, Club club, {int initialTab = 0}) {
    state.openClub(club.id);
    final joined = state.myClubIds.contains(club.id) || club.mentor.id == state.user.id;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => joined
            ? ClubWorkspaceScreen(clubId: club.id, initialTab: initialTab)
            : ClubDetailScreen(clubId: club.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final perf = context.watch<PerformanceProfile>();
    final filtered = state.clubs.where(_matchesCategory).toList();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => state.refreshClubs(),
          child: CustomScrollView(
            scrollCacheExtent: ScrollCacheExtent.pixels(perf.listCacheExtent),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // ---------------------------------------- YouTube-Style Top Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(C.s16, C.s10, C.s10, C.s8),
                  child: Row(
                    children: [
                      const ClubesLogo(size: 28),
                      const SizedBox(width: C.s8),
                      Text(
                        'Clubes',
                        style: C.h2.copyWith(
                          fontSize: 22,
                          letterSpacing: -0.6,
                          color: scheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      // 1-tap Dual Role Switch: Student <-> Mentor Studio
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          state.setMentorWorkspace(true);
                        },
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: dark ? C.darkChip : C.chip,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: dark ? C.darkLineStrong : C.line,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClubesIcon(
                                ClubesGlyph.mentorStudio,
                                size: 15,
                                color: scheme.onSurface,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Mentor',
                                style: C.labelSm.copyWith(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: state.isDark ? 'Light mode' : 'Dark mode',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          state.toggleTheme();
                        },
                        icon: Icon(
                          state.isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          size: 21,
                        ),
                      ),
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

              // ---------------------------------------- YouTube Pill Strip
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: C.s16, vertical: 3),
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: C.s8),
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      final selected = _selectedCategory == cat;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (cat == 'Requests') {
                            state.tabRequest.value = 2;
                            return;
                          }
                          setState(() => _selectedCategory = cat);
                        },
                        child: AnimatedContainer(
                          duration: C.fast,
                          curve: C.curve,
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected
                                ? (dark ? Colors.white : C.ink)
                                : (dark ? C.darkChip : C.chip),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            cat,
                            style: context.text.chipLabel.copyWith(
                              color: selected
                                  ? (dark ? Colors.black : Colors.white)
                                  : scheme.onSurface,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: C.s10)),

              // ---------------------------------------- Captivating 16:9 Club Feed
              if (state.isHydrating && filtered.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: C.s16),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(height: C.s14),
                    itemBuilder: (_, _) => const ClubCardSkeleton(),
                  ),
                )
              else if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.explore_outlined,
                    title: 'No clubs in $_selectedCategory',
                    body: 'Request this topic from the community or try another category.',
                    action: Wrap(
                      spacing: C.s8,
                      children: [
                        FilledButton.tonal(
                          onPressed: () => setState(() => _selectedCategory = 'All'),
                          child: const Text('Show all'),
                        ),
                        FilledButton(
                          onPressed: () => state.tabRequest.value = 2,
                          child: const Text('Request topic'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(C.s14, 0, C.s14, C.s28),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: C.s14),
                    itemBuilder: (context, i) {
                      final club = filtered[i];
                      return ClubCard(
                        club: club,
                        index: i,
                        // Always show Club Preview first when unjoined, or open
                        // workspace if already joined; Preview eye icon is always available.
                        onTap: () => _openPreview(context, state, club),
                        onPreview: () => _openPreview(context, state, club),
                        onOpenChat: () => _openClub(context, state, club, initialTab: 1),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
