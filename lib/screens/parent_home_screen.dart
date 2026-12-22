import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/production_models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import 'club_detail_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';

/// Live Parent / Guardian dashboard backed by Supabase `parent_child_links`.
///
/// Parents link one or more children with their 6-character code, manage NDPA
/// group chat consent live, inspect confirmed teacher marks (never AI drafts),
/// monitor AI assist usage, and approve demo paid clubs.
class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      _ParentOverviewTab(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _ParentOverviewTab extends StatelessWidget {
  const _ParentOverviewTab();

  Future<void> _showLinkChildDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    String? error;
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              C.s20,
              C.s16,
              C.s20,
              MediaQuery.of(ctx).viewInsets.bottom + C.s20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Link your child', style: ctx.text.sectionTitle),
                const SizedBox(height: C.s6),
                Text(
                  'Enter the 6-character code shown on your child\'s Profile tab.',
                  style: ctx.text.bodySmallMuted,
                ),
                const SizedBox(height: C.s14),
                if (error != null) ...[
                  Text(error!, style: C.labelSm.copyWith(color: C.danger)),
                  const SizedBox(height: C.s8),
                ],
                TextField(
                  controller: ctrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'e.g. K7M9P2',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                ),
                const SizedBox(height: C.s14),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setModalState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            await context.read<AppState>().linkChildByCode(ctrl.text);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          } catch (e) {
                            setModalState(() {
                              error = e.toString().replaceFirst('Exception: ', '');
                              busy = false;
                            });
                          }
                        },
                  child: busy
                      ? const PulsingDots(color: Colors.white)
                      : const Text('Connect child'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final children = state.linkedChildren;
    final active = state.activeChild;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => state.syncFromSupabase(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
            children: [
              Row(
                children: [
                  const ClubesLogo(size: 30),
                  const SizedBox(width: C.s10),
                  Expanded(
                    child: Text('Parent Overview', style: context.text.screenTitle),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showLinkChildDialog(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('Link child'),
                  ),
                ],
              ),
              const SizedBox(height: C.s16),

              if (children.isEmpty)
                EmptyState(
                  icon: Icons.family_restroom_rounded,
                  title: 'No child linked yet',
                  body: 'Ask your child for the 6-character code in their Profile tab to monitor their progress and manage NDPA chat permissions.',
                  action: FilledButton.icon(
                    onPressed: () => _showLinkChildDialog(context),
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('Enter child code'),
                  ),
                )
              else ...[
                // Multi-child selector chips
                if (children.length > 1) ...[
                  Wrap(
                    spacing: C.s8,
                    children: [
                      for (var i = 0; i < children.length; i++)
                        ChoiceChip(
                          label: Text(children[i].displayName),
                          selected: i == state.selectedChildIndex,
                          showCheckmark: false,
                          onSelected: (_) => state.selectChild(i),
                        ),
                    ],
                  ),
                  const SizedBox(height: C.s12),
                ],

                if (active != null) ...[
                  _ChildHeaderCard(
                    child: active,
                    onToggleConsent: (val) => state.setChildConsent(active.id, val),
                  ),
                  const SizedBox(height: C.s16),

                  // Enrolled clubs
                  Text("${active.firstName}'s Clubs (${active.clubIds.length})",
                      style: context.text.cardTitle),
                  const SizedBox(height: C.s8),
                  if (active.clubIds.isEmpty)
                    LeafCard(
                      tone: Tone.plain,
                      radius: C.rMd,
                      border: Border.all(color: scheme.outlineVariant),
                      child: Text('${active.firstName} has not joined a club yet.',
                          style: context.text.bodySmallMuted),
                    )
                  else
                    for (final cid in active.clubIds)
                      Padding(
                        padding: const EdgeInsets.only(bottom: C.s8),
                        child: _ChildClubRow(
                          clubId: cid,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ClubDetailScreen(clubId: cid),
                            ),
                          ),
                        ),
                      ),

                  const SizedBox(height: C.s16),

                  // Paid clubs available for parent demo approval
                  if (state.clubs.any((c) => c.isPaid && !active.clubIds.contains(c.id))) ...[
                    Text('Paid clubs (Demo approval)', style: context.text.cardTitle),
                    const SizedBox(height: C.s8),
                    for (final c in state.clubs.where((c) => c.isPaid && !active.clubIds.contains(c.id)).take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: C.s8),
                        child: LeafCard(
                          tone: Tone.sun,
                          radius: C.rMd,
                          padding: const EdgeInsets.all(C.s12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.title, style: context.text.cardTitle),
                                    Text(c.priceLabel, style: context.text.caption),
                                  ],
                                ),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PaywallScreen(
                                      club: c,
                                      forChildId: active.id,
                                      forChildName: active.firstName,
                                    ),
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                child: const Text('Approve'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: C.s12),
                  ],

                  // Confirmed Teacher Marks
                  Text('Teacher-confirmed marks', style: context.text.cardTitle),
                  const SizedBox(height: C.s8),
                  if (active.confirmedMarks.isEmpty)
                    LeafCard(
                      tone: Tone.plain,
                      radius: C.rMd,
                      border: Border.all(color: scheme.outlineVariant),
                      child: Text('No confirmed teacher marks yet.',
                          style: context.text.bodySmallMuted),
                    )
                  else
                    for (final m in active.confirmedMarks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: C.s8),
                        child: LeafCard(
                          tone: Tone.mint,
                          radius: C.rMd,
                          padding: const EdgeInsets.all(C.s12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.assignment, style: context.text.cardTitle),
                                    if (m.teacherFeedback.isNotEmpty)
                                      Text(m.teacherFeedback, style: context.text.bodySmall),
                                  ],
                                ),
                              ),
                              Pill(
                                text: '${m.markOfRecord ?? 0}/4',
                                tone: Tone.blue,
                                dense: true,
                              ),
                            ],
                          ),
                        ),
                      ),

                  const SizedBox(height: C.s16),

                  // Recent Real-Time Assess Results
                  Text('Recent Assess results', style: context.text.cardTitle),
                  const SizedBox(height: C.s8),
                  if (active.assessScores.isEmpty)
                    LeafCard(
                      tone: Tone.plain,
                      radius: C.rMd,
                      border: Border.all(color: scheme.outlineVariant),
                      child: Text('No Assess sessions completed yet.',
                          style: context.text.bodySmallMuted),
                    )
                  else
                    for (final a in active.assessScores.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: C.s8),
                        child: LeafCard(
                          tone: Tone.plain,
                          radius: C.rMd,
                          padding: const EdgeInsets.all(C.s12),
                          border: Border.all(color: scheme.outlineVariant),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a['subtopic'] as String? ?? 'Quiz',
                                  style: context.text.cardTitle,
                                ),
                              ),
                              Pill(
                                text: '${a['score'] ?? 0}/${a['total'] ?? 5}',
                                tone: Tone.mint,
                                dense: true,
                              ),
                            ],
                          ),
                        ),
                      ),

                  const SizedBox(height: C.s16),

                  // AI Assist Transparency
                  Text('AI tutor transparency', style: context.text.cardTitle),
                  const SizedBox(height: C.s8),
                  LeafCard(
                    tone: Tone.blue,
                    radius: C.rMd,
                    padding: const EdgeInsets.all(C.s12),
                    child: Text(
                      'Guided turns: ${active.assistEvents.where((e) => e.level != 'answer').length} · '
                      'Direct answer requests: ${active.assistEvents.where((e) => e.level == 'answer').length}',
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChildHeaderCard extends StatelessWidget {
  const _ChildHeaderCard({
    required this.child,
    required this.onToggleConsent,
  });

  final LinkedChild child;
  final ValueChanged<bool> onToggleConsent;

  @override
  Widget build(BuildContext context) {
    return LeafCard(
      tone: Tone.blue,
      radius: C.rLg,
      padding: const EdgeInsets.all(C.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(name: child.displayName, size: 46, seed: child.id.hashCode),
              const SizedBox(width: C.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(child.displayName, style: context.text.sectionTitle),
                    Text('Age ${child.age} · ${child.clubIds.length} clubs',
                        style: context.text.bodySmallMuted),
                  ],
                ),
              ),
              Pill(
                text: child.guardianApproved ? 'Chat Approved' : 'Read-Only Chat',
                tone: child.guardianApproved ? Tone.mint : Tone.sun,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: C.s12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow group chat participation'),
            subtitle: const Text('NDPA under-18 parental consent · no private DMs'),
            value: child.guardianApproved,
            onChanged: onToggleConsent,
          ),
        ],
      ),
    );
  }
}

class _ChildClubRow extends StatelessWidget {
  const _ChildClubRow({required this.clubId, required this.onTap});
  final String clubId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final club = context.watch<AppState>().clubById(clubId);
    final scheme = Theme.of(context).colorScheme;
    return LeafCard(
      tone: Tone.plain,
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s12),
      border: Border.all(color: scheme.outlineVariant),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(club.title, style: context.text.cardTitle),
                Text('Teacher: ${club.mentor.name}', style: context.text.caption),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
