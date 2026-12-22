import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/tone.dart';
import '../services/cover_art_service.dart';
import '../state/app_state.dart';
import '../widgets/mentor_feedback.dart';
import 'club_workspace_screen.dart';
import 'paywall_screen.dart';

/// Clean, compact Club Detail screen backed by live Supabase club data.
class ClubDetailScreen extends StatefulWidget {
  const ClubDetailScreen({super.key, required this.clubId});
  final String clubId;

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().hydrateClub(widget.clubId);
      }
    });
  }

  Future<void> _handleJoin() async {
    final state = context.read<AppState>();
    final club = state.clubById(widget.clubId);
    if (club.isPaid) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PaywallScreen(club: club)),
      );
      return;
    }

    setState(() => _joining = true);
    try {
      await state.joinClubAsync(club.id);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ClubWorkspaceScreen(clubId: club.id),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final club = state.clubById(widget.clubId);
    final joined = state.myClubIds.contains(club.id) || club.mentor.id == state.user.id;
    final saved = state.isSaved(club.id);
    final subtopics = state.lessonOutline(club.id);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(club.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (!joined)
            IconButton(
              onPressed: () => state.toggleSave(club.id),
              icon: Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
        children: [
          Hero(
            tag: 'club_art_${club.id}',
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: scheme.outlineVariant, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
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
            ),
          ),
          const SizedBox(height: C.s14),
          Text(club.title, style: context.text.screenTitle),
          const SizedBox(height: C.s6),
          Text(club.focus, style: context.text.bodyMuted),
          const SizedBox(height: C.s12),
          Wrap(
            spacing: C.s8,
            runSpacing: C.s6,
            children: [
              Pill(text: club.category, tone: club.tone, dense: true),
              Pill(text: '${club.weeks} weeks', tone: Tone.plain, dense: true),
              Pill(
                text: '${club.members}/${club.maxMembers} members',
                tone: Tone.plain,
                dense: true,
              ),
              Pill(
                text: club.isPaid ? club.priceLabel : 'Free',
                tone: club.isPaid ? Tone.sun : Tone.mint,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: C.s16),

          // Teacher Card
          LeafCard(
            tone: Tone.plain,
            radius: C.rMd,
            padding: const EdgeInsets.all(C.s12),
            border: Border.all(color: scheme.outlineVariant),
            child: Row(
              children: [
                Avatar(
                  name: club.mentor.name,
                  size: 42,
                  seed: club.mentor.name.length,
                ),
                const SizedBox(width: C.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(club.mentor.name, style: context.text.cardTitle),
                          if (club.mentor.verified) ...[
                            const SizedBox(width: C.s4),
                            Icon(Icons.verified_rounded, size: 15, color: scheme.primary),
                          ],
                        ],
                      ),
                      if (club.mentor.headline != null && club.mentor.headline!.isNotEmpty)
                        Text(club.mentor.headline!, style: context.text.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (subtopics.isNotEmpty) ...[
            const SizedBox(height: C.s16),
            Text('Subtopics (${subtopics.length})', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            for (var i = 0; i < subtopics.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: C.s6),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: scheme.surfaceContainerHigh,
                      child: Text('${i + 1}', style: C.labelSm),
                    ),
                    const SizedBox(width: C.s10),
                    Expanded(child: Text(subtopics[i], style: context.text.bodySmall)),
                  ],
                ),
              ),
          ],

          const SizedBox(height: C.s16),
          MentorFeedbackCard(club: club),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, C.s12),
          child: FilledButton(
            onPressed: _joining
                ? null
                : joined
                    ? () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => ClubWorkspaceScreen(clubId: club.id),
                          ),
                        )
                    : _handleJoin,
            child: _joining
                ? const PulsingDots(color: Colors.white)
                : Text(
                    joined
                        ? 'Open Club'
                        : (club.isPaid ? 'Join · ${club.priceLabel}' : 'Join Club (Free)'),
                  ),
          ),
        ),
      ),
    );
  }
}
