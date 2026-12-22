import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../widgets/fluid_usage_circle.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';
import 'legal_screen.dart';
import 'settings_screen.dart';

/// Clean Profile tab.
///
/// Houses user identity, student Parent Link Code (for NDPA parent connection),
/// **Child Data Protection**, saved clubs, and Sign Out.
/// Removed: XP / Points, Club Levels, Logbook, streaks.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final saved = state.savedClubs;
    final scheme = Theme.of(context).colorScheme;
    final email = SupabaseService.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
        children: [
          // Identity Card
          LeafCard(
            tone: Tone.blue,
            radius: C.rLg,
            padding: const EdgeInsets.all(C.s16),
            child: Row(
              children: [
                Avatar(
                  name: state.user.name,
                  size: 56,
                  seed: state.user.id.hashCode,
                  imageUrl: state.user.avatarUrl,
                ),
                const SizedBox(width: C.s14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.user.name, style: context.text.sectionTitle),
                      if (email.isNotEmpty)
                        Text(email, style: context.text.caption),
                      const SizedBox(height: C.s6),
                      Wrap(
                        spacing: C.s6,
                        children: [
                          Pill(
                            text: state.role.label,
                            tone: Tone.mint,
                            dense: true,
                          ),
                          if (state.role == UserRole.student)
                            Pill(
                              text: state.guardianApproved || state.age >= 18
                                  ? 'Chat Active'
                                  : 'Chat Pending Parent',
                              tone: state.guardianApproved || state.age >= 18
                                  ? Tone.mint
                                  : Tone.sun,
                              dense: true,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Daily AI Energy Meter (fluid draining circle, no raw dollar figures)
          const SizedBox(height: C.s14),
          LeafCard(
            tone: Tone.plain,
            radius: C.rLg,
            padding: const EdgeInsets.all(C.s16),
            border: Border.all(color: scheme.outlineVariant),
            child: Row(
              children: [
                FluidUsageCircle(
                  remainingRatio: state.dailyAiUsage.remainingRatio,
                  size: 88,
                  label: 'left',
                ),
                const SizedBox(width: C.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DAILY AI ENERGY', style: context.text.eyebrow),
                      const SizedBox(height: C.s4),
                      Text(
                        state.dailyAiUsage.limitReached
                            ? 'Daily limit reached'
                            : state.dailyAiUsage.remainingPct > 55
                                ? 'Plenty of room to explore'
                                : state.dailyAiUsage.remainingPct > 25
                                    ? 'Moderate energy remaining'
                                    : 'Running low today',
                        style: context.text.cardTitle,
                      ),
                      const SizedBox(height: C.s4),
                      Text(
                        '${state.dailyAiUsage.refillLabel} · Powers Chat, Imagine 3D, and Assess.',
                        style: context.text.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Parent Link Code (for students so parents can link & monitor)
          if (state.role == UserRole.student &&
              state.parentLinkCode != null &&
              state.parentLinkCode!.isNotEmpty) ...[
            const SizedBox(height: C.s14),
            LeafCard(
              tone: Tone.sun,
              radius: C.rLg,
              padding: const EdgeInsets.all(C.s16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PARENT LINK CODE', style: context.text.eyebrow),
                        const SizedBox(height: C.s4),
                        Text(
                          state.parentLinkCode!,
                          style: C.h2.copyWith(letterSpacing: 3),
                        ),
                        const SizedBox(height: C.s2),
                        Text(
                          'Share this code with your parent to link accounts and unlock group chat.',
                          style: context.text.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Copy code',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: state.parentLinkCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Parent link code copied')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ],
              ),
            ),
          ],

          // Dual-Role Switch: Student who also mentors clubs
          if (state.role != UserRole.parent) ...[
            const SizedBox(height: C.s14),
            LeafCard(
              tone: Tone.plain,
              radius: C.rLg,
              padding: const EdgeInsets.all(C.s14),
              border: Border.all(color: scheme.outlineVariant),
              onTap: () => state.setMentorWorkspace(true),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: C.blue.withValues(alpha: 0.16),
                      borderRadius: C.leaf(C.rSm),
                    ),
                    child: const Icon(
                      Icons.school_outlined,
                      color: C.blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: C.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mentor Studio', style: context.text.cardTitle),
                        Text(
                          state.hasOwnedClubs
                              ? 'Manage your clubs, draft lessons, and mark work.'
                              : 'Teach what you know — create & mentor your own club.',
                          style: context.text.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ],

          // Child Data Protection
          const SizedBox(height: C.s14),
          LeafCard(
            tone: Tone.plain,
            radius: C.rLg,
            padding: const EdgeInsets.all(C.s14),
            border: Border.all(color: scheme.outlineVariant),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LegalScreen(initialSectionId: 'child'),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: C.mintTint,
                    borderRadius: C.leaf(C.rSm),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: C.ink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: C.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Child Data Protection', style: context.text.cardTitle),
                      Text(
                        'Child safety, group-only chat, and parental consent.',
                        style: context.text.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),

          // Saved Clubs
          if (saved.isNotEmpty) ...[
            const SizedBox(height: C.s20),
            Text('Saved Clubs (${saved.length})', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            for (var i = 0; i < saved.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: C.s10),
                child: ClubCard(
                  club: saved[i],
                  index: i,
                  dense: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClubDetailScreen(clubId: saved[i].id),
                    ),
                  ),
                ),
              ),
          ],

          const SizedBox(height: C.s24),
          OutlinedButton.icon(
            onPressed: () => state.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
