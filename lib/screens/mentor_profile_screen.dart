import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import '../widgets/mentor_feedback.dart';
import 'club_card.dart';
import 'club_detail_screen.dart';

/// A mentor's profile: identity, club rating, reviews, the ready-made
/// feedback card, and every club this mentor leads.
class MentorProfileScreen extends StatelessWidget {
  const MentorProfileScreen({super.key, required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mentor = club.mentor;
    final reviews = state.reviewsForMentor(mentor.id);
    final mentored =
        state.clubs.where((c) => c.mentor.id == mentor.id).toList();
    final rating = mentored.isEmpty
        ? state.ratingForClub(club.id)
        : mentored
                .map((c) => state.ratingForClub(c.id))
                .fold<double>(0.0, (a, b) => a + b) /
            mentored.length;

    final blocks = <Widget>[
      _profileCard(context, rating, reviews.length, mentored.length),
      MentorFeedbackCard(club: club),
      _sectionHeader(
        context,
        'Clubs mentored',
        '${mentored.length} club${mentored.length == 1 ? '' : 's'}',
      ),
    ];
    if (mentored.isEmpty) {
      blocks.add(const Padding(
        padding: EdgeInsets.symmetric(vertical: C.s24),
        child: EmptyState(
          icon: Icons.class_rounded,
          title: 'No clubs yet',
          body: 'This mentor has not published a club.',
        ),
      ));
    } else {
      for (final c in mentored) {
        blocks.add(_mentoredClub(context, c));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentor'),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(top: C.s8, bottom: C.s32),
          itemCount: blocks.length,
          separatorBuilder: (_, _) => const SizedBox(height: C.s12),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: C.s16),
            child: blocks[i],
          ),
        ),
      ),
    );
  }

  Widget _profileCard(BuildContext context, double rating, int reviewCount,
          int clubCount) =>
      LeafCard(
        tone: club.tone,
        radius: C.rLg,
        soft: 1,
        padding: const EdgeInsets.all(C.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Avatar(
                  name: club.mentor.name,
                  size: 64,
                  seed: club.mentor.name.length,
                  imageUrl: club.mentor.avatarUrl,
                  tone: club.tone,
                ),
                const SizedBox(width: C.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        club.mentor.name,
                        style: context.text.sectionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: C.s4),
                      Text(
                        club.mentor.headline ?? 'Club mentor',
                        style: context.text.bodyMuted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (club.mentor.verified) ...[
                        const SizedBox(height: C.s8),
                        const Pill(
                          text: 'Verified mentor',
                          tone: Tone.mint,
                          dense: true,
                          icon: Icons.verified_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: C.s20),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: rating.toStringAsFixed(1),
                    label: 'Club rating',
                    icon: Icons.star_rounded,
                    tone: Tone.sun,
                  ),
                ),
                const SizedBox(width: C.s8),
                Expanded(
                  child: StatTile(
                    value: '$reviewCount',
                    label: 'Mentor reviews',
                    icon: Icons.rate_review_rounded,
                    tone: Tone.blue,
                  ),
                ),
                const SizedBox(width: C.s8),
                Expanded(
                  child: StatTile(
                    value: '$clubCount',
                    label: 'Clubs mentored',
                    icon: Icons.class_rounded,
                    tone: Tone.pink,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _sectionHeader(BuildContext context, String title, String subtitle) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: context.text.sectionTitle),
          const SizedBox(height: C.s4),
          Text(subtitle, style: context.text.bodySmallMuted),
        ],
      );

  Widget _mentoredClub(BuildContext context, Club c) => ClubCard(
        club: c,
        dense: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ClubDetailScreen(clubId: c.id),
          ),
        ),
      );
}
