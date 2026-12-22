import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../core/widgets/motion_widgets.dart';
import '../data/club_covers.dart';
import '../data/portals.dart';
import '../models/models.dart';
import '../models/portal.dart';
import '../models/tone.dart';
import '../services/club_pdf_service.dart';
import '../state/app_state.dart';
import 'club_detail_screen.dart';
import 'legal_screen.dart';

/// Age-gated (16+) Careers & Virtual Internships portal.
///
/// Companies sponsor a club, learners master the required skills, and the
/// leaderboard ranks candidates from mentor-verified work only — never an
/// unconfirmed AI draft (AGENTS.md).
class CompaniesPortalScreen extends StatefulWidget {
  const CompaniesPortalScreen({super.key});

  @override
  State<CompaniesPortalScreen> createState() => _CompaniesPortalScreenState();
}

class _CompaniesPortalScreenState extends State<CompaniesPortalScreen> {
  String _selectedTrack = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = PortalData.topTalent;
    final filtered = _selectedTrack == 'All'
        ? List<TalentCandidate>.of(all)
        : all.where((t) => t.clubTitle == _selectedTrack).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Careers & Internships'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, C.s32),
          children: [
            _hero(context),
            const SizedBox(height: C.s20),
            _sectionHeader(
              context,
              'Sponsored clubs & internships',
              'Real briefs, verified mentors.',
            ),
            const SizedBox(height: C.s10),
            for (var i = 0; i < PortalData.companyTracks.length; i++) ...[
              _trackCard(context, PortalData.companyTracks[i]),
              if (i < PortalData.companyTracks.length - 1)
                const SizedBox(height: C.s10),
            ],
            const SizedBox(height: C.s24),
            _sectionHeader(
              context,
              'Top verified talent',
              'Ranked by mentor-confirmed work only.',
              icon: Icons.workspace_premium_rounded,
            ),
            const SizedBox(height: C.s10),
            _filterChips(context),
            const SizedBox(height: C.s12),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: C.s20),
                child: EmptyState(
                  icon: Icons.badge_rounded,
                  title: 'No candidates in this track yet',
                  body: 'Try another track filter.',
                ),
              )
            else
              for (var i = 0; i < filtered.length; i++) ...[
                _talentRow(context, filtered[i], i + 1, state),
                if (i < filtered.length - 1) const SizedBox(height: C.s10),
              ],
            const SizedBox(height: C.s16),
            _disclaimer(context),
            const SizedBox(height: C.s12),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LeafCard(
      tone: Tone.blue,
      radius: C.rLg,
      soft: 1,
      padding: const EdgeInsets.all(C.s16),
      border: Border.all(
        color: scheme.primary.withValues(alpha: dark ? 0.35 : 0.22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(C.rMd),
            child: SizedBox(
              width: double.infinity,
              height: 120,
              child: Image.asset(
                ClubCovers.companiesHero,
                fit: BoxFit.cover,
                cacheWidth: 720,
                filterQuality: FilterQuality.low,
                errorBuilder: (_, _, _) => Container(
                  color: dark ? C.darkCard : C.blueTint,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.apartment_rounded,
                    size: 40,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: C.s14),
          Text(
            'FOR 16+ LEARNERS & COMPANIES',
            style: context.text.eyebrow.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: C.s4),
          Text(
            'Master job-ready skills. Turn your verified Logbook into internships.',
            style: context.text.cardTitle.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: C.s6),
          Text(
            PortalData.companiesPitch,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmallMuted,
          ),
          const SizedBox(height: C.s14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _showSponsorSheet(context),
              icon: const Icon(Icons.handshake_rounded, size: 18),
              label: const Text('Sponsor a club'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    String subtitle, {
    IconData? icon,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: context.text.colors.primary),
                const SizedBox(width: C.s8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: context.text.sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: context.text.bodySmallMuted),
        ],
      );

  Widget _trackCard(BuildContext context, CompanyTrack track) {
    final scheme = Theme.of(context).colorScheme;
    return TactileTap(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ClubDetailScreen(clubId: track.clubId),
        ),
      ),
      child: LeafCard(
        radius: C.rLg,
        soft: 2,
        padding: const EdgeInsets.all(C.s16),
        border: Border.all(color: scheme.outlineVariant),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.apartment_rounded, size: 16, color: scheme.primary),
                const SizedBox(width: C.s6),
                Expanded(
                  child: Text(
                    track.company.toUpperCase(),
                    style: context.text.eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: C.s6),
            Text(
              track.title,
              style: context.text.cardTitle.copyWith(
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: C.s4),
            Text(
              track.summary,
              style: context.text.bodySmallMuted,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: C.s10),
            Wrap(
              spacing: C.s6,
              runSpacing: C.s6,
              children: [
                for (final s in track.skills)
                  Pill(text: s, dense: true, tone: Tone.plain),
              ],
            ),
            const SizedBox(height: C.s10),
            Text(
              '${track.durationWeeks} weeks · ${track.openings} openings'
              '${track.remote ? ' · Remote' : ''}',
              style: context.text.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChips(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final options = <String>['All', ...PortalData.coreTracks];
    return Wrap(
      spacing: C.s8,
      runSpacing: C.s8,
      children: [
        for (final name in options)
          ChoiceChip(
            label: Text(
              name,
              style: context.text.chipLabel.copyWith(
                color: _selectedTrack == name
                    ? scheme.onPrimary
                    : scheme.onSurface,
                fontWeight: _selectedTrack == name
                    ? FontWeight.w800
                    : FontWeight.w600,
              ),
            ),
            selected: _selectedTrack == name,
            selectedColor: scheme.primary,
            backgroundColor: scheme.surfaceContainerHigh,
            showCheckmark: false,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              setState(() => _selectedTrack = name);
            },
          ),
      ],
    );
  }

  Widget _talentRow(
    BuildContext context,
    TalentCandidate c,
    int rank,
    AppState state,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isOwnRecord =
        c.name.trim().toLowerCase() == state.user.name.trim().toLowerCase();

    return LeafCard(
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s14),
      border: Border.all(color: scheme.outlineVariant),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: scheme.primary.withValues(alpha: 0.14),
            child: Text(
              '$rank',
              style: context.text.chipLabel.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isOwnRecord ? '${c.name} (You)' : c.name,
                        style: context.text.cardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: C.s8),
                    Text(
                      c.score.toStringAsFixed(0),
                      style: context.text.sectionTitle.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${c.clubTitle} · Lv ${c.level} · ${c.topSkill}',
                  style: context.text.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: C.s8),
                Pill(
                  text: '${c.verifiedWork} verified',
                  dense: true,
                  tone: Tone.mint,
                  icon: Icons.verified_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(width: C.s4),
          IconButton(
            onPressed: () => _exportCandidatePdf(
              context,
              state,
              c,
              isOwnRecord: isOwnRecord,
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 22),
            tooltip: isOwnRecord
                ? 'Export your verified outline'
                : 'Export candidate summary preview',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  /// Exports a candidate-specific summary PDF.
  ///
  /// NEVER stamps another candidate's name onto the signed-in student's own
  /// work outlines: only the signed-in learner's own record exports their
  /// personal [AppState.workOutlines]; other candidates export a clean,
  /// candidate-specific summary preview derived strictly from [c].
  Future<void> _exportCandidatePdf(
    BuildContext context,
    AppState state,
    TalentCandidate c, {
    required bool isOwnRecord,
  }) async {
    try {
      final List<ClubWorkOutline> outlines;
      if (isOwnRecord) {
        final ownClub =
            state.workOutlines.where((o) => o.clubId == c.clubId).toList();
        outlines = ownClub.isNotEmpty ? ownClub : state.workOutlines;
      } else {
        final club = state.clubById(c.clubId);
        outlines = [
          ClubWorkOutline(
            clubId: c.clubId,
            clubTitle: '${c.clubTitle} (Candidate Preview)',
            mentorName: club.mentor.name,
            level: c.level,
            modules: [
              'Top verified skill: ${c.topSkill}',
              'Verified work completed: ${c.verifiedWork}',
              'Confirmed score index: ${c.score.toStringAsFixed(0)} / 100',
            ],
            logEntries: [
              LogEntry(
                id: 'preview_${c.id}',
                title: '${c.topSkill} capstone verification (summary preview)',
                clubId: c.clubId,
                clubTitle: c.clubTitle,
                completedAt: DateTime.now(),
                mode: Mode.assess,
                verifiedByMentor: true,
                mentorName: club.mentor.name,
                note:
                    'Summary preview only — full portfolio requires candidate consent.',
                points: c.points,
              ),
            ],
            submissions: const [],
            points: c.points,
          ),
        ];
      }

      final result = await ClubPdfService.export(
        outlines: outlines,
        learnerName: isOwnRecord ? state.user.name : '${c.name} (Preview)',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isOwnRecord
                ? 'Your verified outline saved: $result'
                : '${c.name} summary preview saved: $result',
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not export PDF. Check storage and try again.'),
        ),
      );
    }
  }

  Widget _disclaimer(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: context.text.colors.onSurfaceVariant,
          ),
          const SizedBox(width: C.s8),
          Expanded(
            child: Text(
              'Scores use verified work and confirmed mentor marks only — never an AI draft.',
              style: context.text.bodySmallMuted,
            ),
          ),
        ],
      );

  Widget _footer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TactileTap(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LegalScreen(initialSectionId: 'recruitment'),
        ),
      ),
      child: LeafCard(
        radius: C.rMd,
        padding: const EdgeInsets.all(C.s14),
        border: Border.all(color: scheme.outlineVariant),
        child: Row(
          children: [
            Icon(Icons.gavel_rounded, size: 18, color: scheme.primary),
            const SizedBox(width: C.s12),
            Expanded(
              child: Text(
                'Recruitment & Assessment Disclaimers',
                style: context.text.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  void _showSponsorSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SponsorSheet(),
    );
  }
}

class _SponsorSheet extends StatefulWidget {
  const _SponsorSheet();

  @override
  State<_SponsorSheet> createState() => _SponsorSheetState();
}

class _SponsorSheetState extends State<_SponsorSheet> {
  final TextEditingController _company = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _track = TextEditingController();

  @override
  void dispose() {
    _company.dispose();
    _email.dispose();
    _track.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: C.s20,
        right: C.s20,
        top: C.s4,
        bottom: MediaQuery.of(context).viewInsets.bottom + C.s24,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sponsor a club', style: context.text.sectionTitle),
              const SizedBox(height: C.s6),
              Text(PortalData.companiesPitch, style: context.text.bodySmallMuted),
              const SizedBox(height: C.s14),
              TextField(
                controller: _company,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Company name',
                  prefixIcon: Icon(Icons.apartment_rounded),
                ),
              ),
              const SizedBox(height: C.s10),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Work email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: C.s10),
              TextField(
                controller: _track,
                decoration: const InputDecoration(
                  hintText: 'Target skill track (e.g. Mechatronics, AI)',
                  prefixIcon: Icon(Icons.auto_awesome_rounded),
                ),
              ),
              const SizedBox(height: C.s16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final name = _company.text.trim();
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(context).pop();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          name.isEmpty
                              ? 'Partnership inquiry noted. Our team will reach out.'
                              : 'Thanks, $name — partnership inquiry noted.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Request a call'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
