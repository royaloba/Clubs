import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import 'assess_screen.dart';
import 'chat_screen.dart';
import 'club_detail_screen.dart';
import 'imagine_screen.dart';
import 'mentor_ingest_screen.dart';

/// Reorganized Club Workspace:
///  - Tab 0: Path (subtopics only — tapping a subtopic opens direct referrals to
///    Imagine 3D, Assess, and Tutor Chat)
///  - Tab 1: Chat (serves as the Tutor interface + displays club learning
///    resources/materials + real-time AI illustrations + side questions)
///  - Tab 2: Imagine (interactive 3D lab pre-scoped to the selected subtopic)
///  - Tab 3: Assess (active-recall quiz pre-scoped to the selected subtopic)
class ClubWorkspaceScreen extends StatefulWidget {
  const ClubWorkspaceScreen({
    super.key,
    required this.clubId,
    this.initialTab = 0,
    this.initialSubtopic,
  });

  final String clubId;
  final int initialTab;
  final String? initialSubtopic;

  @override
  State<ClubWorkspaceScreen> createState() => _ClubWorkspaceScreenState();
}

class _ClubWorkspaceScreenState extends State<ClubWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String? _focusedSubtopic;
  int _imagineEpoch = 0;
  int _assessEpoch = 0;

  @override
  void initState() {
    super.initState();
    _focusedSubtopic = widget.initialSubtopic;
    _tabs = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().openClub(widget.clubId);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _jumpToTab(int tabIndex, {String? subtopic}) {
    HapticFeedback.selectionClick();
    setState(() {
      if (subtopic != null && subtopic.trim().isNotEmpty) {
        _focusedSubtopic = subtopic.trim();
        if (tabIndex == 2) _imagineEpoch++;
        if (tabIndex == 3) _assessEpoch++;
      }
    });
    _tabs.animateTo(tabIndex);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final club = state.clubById(widget.clubId);
    final outline = state.lessonOutline(widget.clubId);
    final isMentor = club.mentor.id == state.user.id;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(club.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Club preview',
            icon: ClubesIcon(ClubesGlyph.preview, size: 20, color: scheme.onSurface),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ClubDetailScreen(clubId: widget.clubId),
              ),
            ),
          ),
          if (isMentor)
            IconButton(
              tooltip: 'Build lesson / upload material',
              icon: const Icon(Icons.upload_file_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MentorIngestScreen(clubId: widget.clubId),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(C.s14, 0, C.s14, C.s8),
            child: Container(
              height: 40,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: dark ? C.darkSurface : C.chip,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: dark ? C.darkLine : C.line, width: 1),
              ),
              child: TabBar(
                controller: _tabs,
                onTap: (_) => HapticFeedback.selectionClick(),
                indicator: BoxDecoration(
                  color: dark ? Colors.white : C.ink,
                  borderRadius: BorderRadius.circular(9),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: dark ? Colors.black : Colors.white,
                unselectedLabelColor: scheme.onSurfaceVariant,
                labelStyle: C.label.copyWith(fontWeight: FontWeight.w800, fontSize: 12.5),
                unselectedLabelStyle: C.label.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5),
                tabs: const [
                  Tab(text: 'Path'),
                  Tab(text: 'Chat'),
                  Tab(text: 'Imagine'),
                  Tab(text: 'Assess'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _SubtopicsPathTab(
            clubId: widget.clubId,
            onOpenTutor: (topic) => _jumpToTab(1, subtopic: topic),
            onOpenImagine: (topic) => _jumpToTab(2, subtopic: topic),
            onOpenAssess: (topic) => _jumpToTab(3, subtopic: topic),
          ),
          ChatScreen(
            clubId: widget.clubId,
            initialSubtopic: _focusedSubtopic,
            embedded: true,
          ),
          ImagineScreen(
            key: ValueKey('imagine_${widget.clubId}_$_imagineEpoch'),
            clubId: widget.clubId,
            concept: _focusedSubtopic,
            materialConcepts: outline,
            embedded: true,
          ),
          AssessScreen(
            key: ValueKey('assess_${widget.clubId}_$_assessEpoch'),
            clubId: widget.clubId,
            initialConcept: _focusedSubtopic,
            materialConcepts: outline,
            embedded: true,
          ),
        ],
      ),
    );
  }
}

/// Clean subtopics-only Learning Path.
///
/// Each card represents one subtopic from the club's material. Clicking a
/// subtopic directly refers the learner to Imagine 3D, Assess, or Tutor Chat.
class _SubtopicsPathTab extends StatelessWidget {
  const _SubtopicsPathTab({
    required this.clubId,
    required this.onOpenTutor,
    required this.onOpenImagine,
    required this.onOpenAssess,
  });

  final String clubId;
  final ValueChanged<String> onOpenTutor;
  final ValueChanged<String> onOpenImagine;
  final ValueChanged<String> onOpenAssess;

  void _showSubtopicLauncher(BuildContext context, PathNode node) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final state = context.read<AppState>();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: dark ? C.darkSurface : C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s20, C.s14, C.s20, C.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: C.s14),
              Text(
                'SUBTOPIC ${node.index + 1}',
                style: context.text.eyebrow.copyWith(color: scheme.primary),
              ),
              const SizedBox(height: 4),
              Text(node.title, style: context.text.screenTitle),
              if (node.subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(node.subtitle, style: context.text.bodySmallMuted),
              ],
              const SizedBox(height: C.s16),

              // Primary referrals: Imagine 3D & Assess + Tutor Chat
              _LaunchTile(
                glyph: ClubesGlyph.imagine3d,
                accent: C.pink,
                title: 'Explore in Imagine 3D',
                subtitle: 'Interactive 3D simulation, labels & experiments for this subtopic',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onOpenImagine(node.title);
                },
              ),
              const SizedBox(height: C.s10),
              _LaunchTile(
                glyph: ClubesGlyph.assess,
                accent: C.sun,
                title: 'Practice in Assess',
                subtitle: 'Fresh active-recall questions grounded in this subtopic',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onOpenAssess(node.title);
                },
              ),
              const SizedBox(height: C.s10),
              _LaunchTile(
                glyph: ClubesGlyph.tutorChat,
                accent: C.blue,
                title: 'Learn with Tutor in Chat',
                subtitle: 'Read club materials, ask questions & generate visual diagrams',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onOpenTutor(node.title);
                },
              ),
              const SizedBox(height: C.s12),
              if (!node.isCompleted)
                TextButton.icon(
                  onPressed: () {
                    state.completePathNode(clubId, node.id);
                    Navigator.of(sheetCtx).pop();
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Mark subtopic complete'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final club = state.clubById(clubId);
    final nodes = state.pathNodesFor(clubId);
    final isMentor = club.mentor.id == state.user.id;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (nodes.isEmpty) {
      return EmptyState(
        icon: Icons.route_rounded,
        title: 'No subtopics published yet',
        body: isMentor
            ? 'Drop in your lesson notes or PDF and AI will organize subtopics for your learners.'
            : 'Once the mentor publishes materials, subtopics will appear here.',
        action: isMentor
            ? FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MentorIngestScreen(clubId: clubId),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Build lessons from material'),
              )
            : null,
      );
    }

    final completed = nodes.where((n) => n.isCompleted).length;
    final ratio = (completed / nodes.length).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: () => state.hydrateClub(clubId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
        children: [
          // Clean Subtopic Progress Strip
          Container(
            padding: const EdgeInsets.all(C.s14),
            decoration: BoxDecoration(
              color: dark ? C.darkCard : C.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? C.darkLine : C.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClubesIcon(ClubesGlyph.path, size: 18, color: scheme.primary),
                    const SizedBox(width: C.s8),
                    Expanded(
                      child: Text(
                        '${nodes.length} Subtopics · Tap any to open Imagine or Assess',
                        style: context.text.caption.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$completed/${nodes.length}',
                      style: C.labelSm.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: C.s8),
                MeterBar(value: ratio, color: club.tone.base, height: 5),
              ],
            ),
          ),
          const SizedBox(height: C.s12),

          // Subtopics-only list (tap card or quick chips -> Imagine / Assess / Tutor)
          for (var i = 0; i < nodes.length; i++) ...[
            _SubtopicCard(
              node: nodes[i],
              accent: club.tone.base,
              onTap: () => _showSubtopicLauncher(context, nodes[i]),
              onImagine: () => onOpenImagine(nodes[i].title),
              onAssess: () => onOpenAssess(nodes[i].title),
              onTutor: () => onOpenTutor(nodes[i].title),
            ),
            const SizedBox(height: C.s10),
          ],
        ],
      ),
    );
  }
}

class _SubtopicCard extends StatelessWidget {
  const _SubtopicCard({
    required this.node,
    required this.accent,
    required this.onTap,
    required this.onImagine,
    required this.onAssess,
    required this.onTutor,
  });

  final PathNode node;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onImagine;
  final VoidCallback onAssess;
  final VoidCallback onTutor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final done = node.isCompleted;
    final active = node.isActive;

    return Container(
      decoration: BoxDecoration(
        color: dark ? C.darkCard : C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.75)
              : (dark ? C.darkLine : C.line),
          width: active ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(C.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: done
                            ? C.mint.withValues(alpha: 0.18)
                            : active
                                ? accent.withValues(alpha: 0.18)
                                : (dark ? C.darkChip : C.chip),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: done
                              ? C.mint
                              : active
                                  ? accent
                                  : Colors.transparent,
                          width: 1.2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: done
                          ? const Icon(Icons.check_rounded, size: 17, color: C.mint)
                          : Text(
                              '${node.index + 1}',
                              style: C.labelSm.copyWith(
                                color: active ? accent : scheme.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    const SizedBox(width: C.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            node.title,
                            style: context.text.cardTitle.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (node.subtitle.isNotEmpty)
                            Text(
                              node.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.caption,
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: C.s10),
                Row(
                  children: [
                    _SubtopicChip(
                      glyph: ClubesGlyph.imagine3d,
                      label: 'Imagine',
                      color: C.pink,
                      onTap: onImagine,
                    ),
                    const SizedBox(width: C.s8),
                    _SubtopicChip(
                      glyph: ClubesGlyph.assess,
                      label: 'Assess',
                      color: C.sun,
                      onTap: onAssess,
                    ),
                    const SizedBox(width: C.s8),
                    _SubtopicChip(
                      glyph: ClubesGlyph.tutorChat,
                      label: 'Tutor Chat',
                      color: C.blue,
                      onTap: onTutor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubtopicChip extends StatelessWidget {
  const _SubtopicChip({
    required this.glyph,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final ClubesGlyph glyph;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = (!dark && color == C.sun) ? const Color(0xFF8A6500) : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: dark ? C.darkChip : C.chip,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClubesIcon(glyph, size: 13, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: C.labelSm.copyWith(
                fontSize: 11.5,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LaunchTile extends StatelessWidget {
  const _LaunchTile({
    required this.glyph,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final ClubesGlyph glyph;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LeafCard(
      tone: Tone.plain,
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: dark ? 0.2 : 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: ClubesIcon(
              glyph,
              size: 20,
              color: (!dark && accent == C.sun) ? const Color(0xFF8A6500) : accent,
            ),
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.cardTitle),
                Text(subtitle, style: context.text.caption),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14),
        ],
      ),
    );
  }
}
