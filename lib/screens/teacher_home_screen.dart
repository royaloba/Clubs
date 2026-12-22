import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';
import 'club_workspace_screen.dart';
import 'create_club_screen.dart';
import 'mark_work_screen.dart';
import 'mentor_ingest_screen.dart';
import 'requests_screen.dart';
import 'settings_screen.dart';
import 'teacher_dashboard_screen.dart';

/// Refined Mentor Studio supporting both dedicated teachers and students who
/// also mentor a club. Includes a 1-tap switch back to Learner Mode.
class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pages = const [
      _MentorStudioTab(),
      MarkWorkScreen(),
      _MentorClassesTab(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? C.darkBg : C.surface,
          border: Border(top: BorderSide(color: dark ? C.darkLine : C.line)),
        ),
        child: NavigationBar(
          backgroundColor: dark ? C.darkBg : C.surface,
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            setState(() => _tab = i);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Studio',
            ),
            NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              selectedIcon: Icon(Icons.document_scanner_rounded),
              label: 'Mark Work',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: 'Classes',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _MentorStudioTab extends StatelessWidget {
  const _MentorStudioTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ownedClubs = state.clubs.where((c) => c.mentor.id == state.user.id).toList();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final totalLearners = ownedClubs.fold<int>(0, (sum, c) => sum + c.members);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => state.syncFromSupabase(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(C.s16, C.s10, C.s16, C.s32),
            children: [
              // ---------------------------------------- Mentor Studio Top Bar
              Row(
                children: [
                  const ClubesLogo(size: 28),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mentor Studio',
                          style: C.h2.copyWith(
                            fontSize: 20,
                            letterSpacing: -0.5,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          'Teach, drop materials & guide learners',
                          style: context.text.caption,
                        ),
                      ],
                    ),
                  ),
                  // Seamless Dual-Role Switch -> Learner Feed
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      state.setMentorWorkspace(false);
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
                          ClubesIcon(ClubesGlyph.home, size: 14, color: scheme.onSurface),
                          const SizedBox(width: 5),
                          Text(
                            'Learn',
                            style: C.labelSm.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: C.s16),

              // ---------------------------------------- Quick KPI Strip
              Row(
                children: [
                  Expanded(
                    child: _StudioStat(
                      label: 'Clubs',
                      value: '${ownedClubs.length}',
                      accent: C.blue,
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: _StudioStat(
                      label: 'Learners',
                      value: '$totalLearners',
                      accent: C.mint,
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: _StudioStat(
                      label: 'Alerts',
                      value: '${state.escalations.length}',
                      accent: C.pink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: C.s16),

              // ---------------------------------------- Primary Teaching Actions
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const CreateClubScreen()),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 19),
                      label: const Text('New Club'),
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: ownedClubs.isEmpty
                          ? null
                          : () => _pickClubToBuildLesson(context, ownedClubs),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Build Lesson'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: C.s10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RequestsScreen()),
                ),
                icon: ClubesIcon(ClubesGlyph.requests, size: 17, color: scheme.onSurface),
                label: const Text('Browse Community Topic Requests'),
              ),
              const SizedBox(height: C.s20),

              // ---------------------------------------- Live Student Alerts
              if (state.escalations.isNotEmpty) ...[
                Text(
                  'Learners needing support (${state.escalations.length})',
                  style: context.text.cardTitle,
                ),
                const SizedBox(height: C.s8),
                for (final esc in state.escalations.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: C.s8),
                    child: LeafCard(
                      tone: Tone.pink,
                      radius: C.rMd,
                      padding: const EdgeInsets.all(C.s12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${esc.studentName} · ${esc.concept}',
                                    style: context.text.cardTitle),
                                Text(esc.reason, style: context.text.bodySmall),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await SupabaseService.resolveEscalation(esc.id);
                              await state.syncFromSupabase();
                            },
                            child: const Text('Resolve'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: C.s12),
              ],

              if (state.assistEvents.any((e) => e.level == 'answer')) ...[
                LeafCard(
                  tone: Tone.sun,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s12),
                  child: Row(
                    children: [
                      const Icon(Icons.visibility_outlined, size: 18),
                      const SizedBox(width: C.s8),
                      Expanded(
                        child: Text(
                          '${state.assistEvents.where((e) => e.level == 'answer').length} direct-answer request(s) logged across your clubs.',
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: C.s16),
              ],

              // ---------------------------------------- Owned Clubs Teaching Deck
              SectionHeader(
                title: 'Clubs You Mentor (${ownedClubs.length})',
                padding: const EdgeInsets.only(bottom: C.s10),
              ),
              if (ownedClubs.isEmpty)
                EmptyState(
                  icon: Icons.school_outlined,
                  title: 'Start mentoring a club',
                  body:
                      'Create a club, drop in your notes or PDF, and let AI draft subtopics, real-time illustrations, 3D labs, and quizzes.',
                  action: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CreateClubScreen()),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create your first club'),
                  ),
                )
              else
                for (var i = 0; i < ownedClubs.length; i++) ...[
                  _MentorClubDeckCard(club: ownedClubs[i], index: i),
                  const SizedBox(height: C.s14),
                ],
            ],
          ),
        ),
      ),
    );
  }

  void _pickClubToBuildLesson(BuildContext context, List<Club> ownedClubs) {
    if (ownedClubs.length == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MentorIngestScreen(clubId: ownedClubs.first.id),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(C.s16),
          children: [
            Text('Choose a club for this lesson', style: context.text.sectionTitle),
            const SizedBox(height: C.s10),
            for (final c in ownedClubs)
              ListTile(
                title: Text(c.title),
                subtitle: Text(c.category),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MentorIngestScreen(clubId: c.id),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _StudioStat extends StatelessWidget {
  const _StudioStat({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: C.s12, vertical: C.s12),
      decoration: BoxDecoration(
        color: dark ? C.darkCard : C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dark ? C.darkLine : C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: C.h2.copyWith(
              fontSize: 22,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(label, style: context.text.caption),
        ],
      ),
    );
  }
}

class _MentorClubDeckCard extends StatelessWidget {
  const _MentorClubDeckCard({required this.club, required this.index});
  final Club club;
  final int index;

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
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ClubWorkspaceScreen(clubId: club.id),
            ),
          ),
          onPreview: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ClubDetailScreen(clubId: club.id),
            ),
          ),
          onOpenChat: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ClubWorkspaceScreen(clubId: club.id, initialTab: 1),
            ),
          ),
        ),
        const SizedBox(height: C.s8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _MentorActionChip(
                icon: Icons.upload_file_rounded,
                label: 'Build Lesson',
                dark: dark,
                scheme: scheme,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MentorIngestScreen(clubId: club.id),
                  ),
                ),
              ),
              const SizedBox(width: C.s8),
              _MentorActionChip(
                icon: Icons.forum_outlined,
                label: 'Teach in Chat',
                dark: dark,
                scheme: scheme,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ClubWorkspaceScreen(clubId: club.id, initialTab: 1),
                  ),
                ),
              ),
              const SizedBox(width: C.s8),
              _MentorActionChip(
                icon: Icons.insights_rounded,
                label: 'Progress',
                dark: dark,
                scheme: scheme,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeacherDashboardScreen(clubId: club.id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MentorActionChip extends StatelessWidget {
  const _MentorActionChip({
    required this.icon,
    required this.label,
    required this.dark,
    required this.scheme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool dark;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: dark ? C.darkChip : C.chip,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: dark ? C.darkLine : C.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: scheme.onSurface),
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

class _MentorClassesTab extends StatelessWidget {
  const _MentorClassesTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ownedClubs = state.clubs.where((c) => c.mentor.id == state.user.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classes & Progress'),
        actions: [
          IconButton(
            tooltip: 'Create club',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CreateClubScreen()),
            ),
          ),
        ],
      ),
      body: ownedClubs.isEmpty
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'No classes yet',
              body: 'Create a club to track topic progress and learner engagement.',
              action: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CreateClubScreen()),
                ),
                child: const Text('Create a club'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(C.s16),
              itemCount: ownedClubs.length,
              separatorBuilder: (_, _) => const SizedBox(height: C.s14),
              itemBuilder: (context, i) {
                final c = ownedClubs[i];
                return ClubCard(
                  club: c,
                  index: i,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TeacherDashboardScreen(clubId: c.id),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
