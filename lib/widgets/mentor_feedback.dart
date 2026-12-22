import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/portal.dart';
import '../state/app_state.dart';

/// Mentor accountability UI, shared by the club page and the mentor profile.
///
/// Reviews are 1-5 stars plus written feedback. Reports are flagged into a
/// safety queue with category tags — never into a student DM (AGENTS.md).
class MentorFeedbackCard extends StatelessWidget {
  const MentorFeedbackCard({super.key, required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reviews = state.reviewsForClub(club.id);
    final rating = state.ratingForClub(club.id);

    return LeafCard(
      radius: C.rLg,
      soft: 2,
      padding: const EdgeInsets.all(C.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_rounded, size: 20, color: C.sun),
              const SizedBox(width: C.s6),
              Expanded(
                child: Text('Mentor reviews',
                    style: context.text.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Text(rating.toStringAsFixed(1), style: context.text.caption),
            ],
          ),
          const SizedBox(height: C.s12),
          if (reviews.isEmpty)
            Text('Be the first to rate this mentor.',
                style: context.text.bodyMuted)
          else
            ...reviews.take(3).map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: C.s10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ...List.generate(
                                    5,
                                    (i) => Icon(
                                      i < r.stars
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      size: 20,
                                      color: C.sun,
                                    ),
                                  ),
                                  const SizedBox(width: C.s6),
                                  Expanded(
                                    child: Text(
                                      r.reviewerName,
                                      style: context.text.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              if (r.comment.isNotEmpty) ...[
                                const SizedBox(height: C.s4),
                                Text(
                                  r.comment,
                                  style: context.text.bodySmallMuted,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: C.s2),
                              Text(
                                DateFormat('d MMM yyyy').format(r.createdAt),
                                style: context.text.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          const SizedBox(height: C.s8),
          Wrap(
            spacing: C.s8,
            runSpacing: C.s8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => showMentorReviewSheet(context, club: club),
                icon: const Icon(Icons.star_rate_rounded, size: 18),
                label: const Text('Rate mentor'),
              ),
              OutlinedButton.icon(
                onPressed: () => showReportMentorSheet(context, club: club),
                icon: const Icon(Icons.flag_rounded, size: 18),
                label: const Text('Report mentor'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 1-5 star review with written feedback.
Future<void> showMentorReviewSheet(BuildContext context,
    {required Club club}) async {
  final state = context.read<AppState>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReviewSheet(club: club, state: state),
  );
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.club, required this.state});

  final Club club;
  final AppState state;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int _stars = 0;
  final TextEditingController _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: C.s20,
        right: C.s20,
        top: C.s16,
        bottom: MediaQuery.of(context).viewInsets.bottom + C.s20,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rate ${widget.club.mentor.name}',
                style: context.text.sectionTitle),
            const SizedBox(height: C.s4),
            Text('How well did they teach this club?',
                style: context.text.bodyMuted),
            const SizedBox(height: C.s16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (i) => IconButton(
                  onPressed: () => setState(() => _stars = i + 1),
                  iconSize: 22,
                  color: C.sun,
                  icon: Icon(
                    i < _stars ? Icons.star_rounded : Icons.star_border_rounded,
                  ),
                ),
              ),
            ),
            const SizedBox(height: C.s12),
            TextField(
              controller: _comment,
              maxLines: 3,
              maxLength: 280,
              decoration: const InputDecoration(
                hintText: 'What worked? What could be better?',
                counterText: '',
              ),
            ),
            const SizedBox(height: C.s16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _stars == 0
                    ? null
                    : () {
                        widget.state.addMentorReview(
                          clubId: widget.club.id,
                          mentorId: widget.club.mentor.id,
                          mentorName: widget.club.mentor.name,
                          stars: _stars,
                          comment: _comment.text,
                          reporterRole: widget.state.role,
                        );
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Review saved')),
                        );
                      },
                child: const Text('Submit review'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flag an underperforming mentor. Categories + comment, never a DM.
Future<void> showReportMentorSheet(BuildContext context,
    {required Club club}) async {
  final state = context.read<AppState>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReportSheet(club: club, state: state),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.club, required this.state});

  final Club club;
  final AppState state;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final Set<MentorReportCategory> _selected = {};
  final TextEditingController _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _selected.isNotEmpty || _comment.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(
        left: C.s20,
        right: C.s20,
        top: C.s16,
        bottom: MediaQuery.of(context).viewInsets.bottom + C.s20,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Report mentor', style: context.text.sectionTitle),
              const SizedBox(height: C.s4),
              Text('Goes to the club safety queue, not the group chat.',
                  style: context.text.bodyMuted),
              const SizedBox(height: C.s16),
              Wrap(
                spacing: C.s8,
                runSpacing: C.s8,
                children: MentorReportCategory.values.map((c) {
                  final on = _selected.contains(c);
                  return ChoiceChip(
                    selected: on,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(c.icon, size: 16),
                    label: Text(c.label, style: context.text.chipLabel),
                    onSelected: (_) => setState(() {
                      if (on) {
                        _selected.remove(c);
                      } else {
                        _selected.add(c);
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: C.s16),
              TextField(
                controller: _comment,
                maxLines: 3,
                maxLength: 400,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Tell us what happened',
                  counterText: '',
                ),
              ),
              const SizedBox(height: C.s16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: !canSubmit
                      ? null
                      : () {
                          widget.state.addMentorReport(
                            clubId: widget.club.id,
                            mentorId: widget.club.mentor.id,
                            mentorName: widget.club.mentor.name,
                            categories: _selected.toList(),
                            comment: _comment.text,
                            reporterRole: widget.state.role,
                          );
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Report sent')),
                          );
                        },
                  child: const Text('Send report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
