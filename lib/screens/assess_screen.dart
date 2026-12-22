import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../core/widgets/speaker_button.dart';
import '../models/production_models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'imagine_screen.dart';

/// Real-time AI-generated Assess screen.
///
/// Questions are generated freshly on-demand from the club's grounded material
/// via the `ai-assess` Edge Function (Gemini 3.8 Flash) and verified
/// server-side via `assess-submit` (no fixed hardcoded banks, no XP).
class AssessScreen extends StatefulWidget {
  const AssessScreen({
    super.key,
    this.clubId,
    this.initialConcept,
    this.materialConcepts = const [],
    this.embedded = false,
  });

  final String? clubId;
  final String? initialConcept;
  final List<String> materialConcepts;
  final bool embedded;

  @override
  State<AssessScreen> createState() => _AssessScreenState();
}

class _AssessScreenState extends State<AssessScreen> {
  String _subtopic = '';
  LiveAssessSession? _session;
  int _index = 0;
  int? _picked;
  bool? _feltSure; // Subtle confidence calibration (research best practice)
  bool _showHint = false;
  bool _loading = false;
  bool _submitting = false;
  AssessAnswerVerdict? _verdict;
  String? _error;

  String get _clubId =>
      widget.clubId ?? context.read<AppState>().activeClubId;

  List<String> _subtopicsFor(AppState state) {
    final all = <String>[
      ...widget.materialConcepts,
      ...state.lessonOutline(_clubId),
    ];
    final seen = <String>{};
    final out = <String>[];
    for (final s in all) {
      final clean = s.trim();
      if (clean.isNotEmpty && seen.add(clean.toLowerCase())) out.add(clean);
    }
    if (out.isEmpty) {
      out.add(state.clubById(_clubId).title);
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final topics = _subtopicsFor(context.read<AppState>());
      final start = (widget.initialConcept != null &&
              widget.initialConcept!.trim().isNotEmpty)
          ? widget.initialConcept!.trim()
          : (topics.isNotEmpty ? topics.first : '');
      setState(() => _subtopic = start);
      if (start.isNotEmpty && SupabaseService.isInitialized) {
        _startSession(start);
      }
    });
  }

  Future<void> _startSession(String subtopic) async {
    if (_clubId.isEmpty || subtopic.isEmpty) return;
    setState(() {
      _subtopic = subtopic;
      _loading = true;
      _error = null;
      _session = null;
      _index = 0;
      _picked = null;
      _feltSure = null;
      _verdict = null;
      _showHint = false;
    });

    try {
      final session = await SupabaseService.generateRealtimeAssess(
        clubId: _clubId,
        subtopic: subtopic,
        count: 5,
        onUsage: (u) {
          if (mounted) context.read<AppState>().applyUsageMap(u);
        },
      );
      if (!mounted) return;
      setState(() => _session = session);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitAnswer(int optionIndex) async {
    final session = _session;
    if (session == null || _submitting || _verdict != null) return;
    final q = session.questions[_index];
    setState(() {
      _picked = optionIndex;
      _submitting = true;
      _error = null;
    });

    try {
      final verdict = await SupabaseService.submitAssessAnswer(
        sessionId: session.sessionId,
        questionId: q.id,
        selectedIndex: optionIndex,
        hintUsed: _showHint,
      );
      if (!mounted) return;
      context.read<AppState>().observeMastery(
            concept: _subtopic,
            correct: verdict.correct,
            hintLevel: _showHint ? 1 : 0,
          );
      setState(() => _verdict = verdict);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _picked = null;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _next() {
    final session = _session;
    if (session == null) return;
    setState(() {
      _index++;
      _picked = null;
      _feltSure = null;
      _verdict = null;
      _showHint = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final topics = _subtopicsFor(state);
    final scheme = Theme.of(context).colorScheme;

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
      children: [
        // Subtopic chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: topics.length,
            separatorBuilder: (_, _) => const SizedBox(width: C.s8),
            itemBuilder: (context, i) {
              final t = topics[i];
              return ChoiceChip(
                label: Text(t),
                selected: t == _subtopic,
                showCheckmark: false,
                onSelected: (_) => _startSession(t),
              );
            },
          ),
        ),
        const SizedBox(height: C.s14),

        if (_error != null) ...[
          LeafCard(
            tone: Tone.pink,
            radius: C.rMd,
            padding: const EdgeInsets.all(C.s12),
            child: Row(
              children: [
                Expanded(child: Text(_error!, style: context.text.bodySmall)),
                TextButton(
                  onPressed: _loading ? null : () => _startSession(_subtopic),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          const SizedBox(height: C.s12),
        ],

        if (_loading)
          LeafCard(
            tone: Tone.blue,
            radius: C.rLg,
            padding: const EdgeInsets.symmetric(vertical: C.s48, horizontal: C.s20),
            child: Column(
              children: [
                const PulsingDots(size: 8),
                const SizedBox(height: C.s12),
                Text('Generating fresh questions...', style: context.text.cardTitle),
                const SizedBox(height: C.s4),
                Text(_subtopic, style: context.text.bodySmallMuted),
              ],
            ),
          )
        else if (_session == null)
          EmptyState(
            icon: Icons.fact_check_outlined,
            title: 'Real-time Assess',
            body: 'Pick a subtopic to generate fresh questions grounded in your club notes.',
            action: FilledButton(
              onPressed: _subtopic.isEmpty ? null : () => _startSession(_subtopic),
              child: const Text('Generate questions'),
            ),
          )
        else if (_index >= _session!.questions.length)
          _buildSummary(context, scheme)
        else
          _buildQuestionCard(context, scheme),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Assess')),
      body: SafeArea(child: body),
    );
  }

  Widget _buildQuestionCard(BuildContext context, ColorScheme scheme) {
    final session = _session!;
    final q = session.questions[_index];
    final progress = (_index + 1) / session.questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Question ${_index + 1} of ${session.questions.length}',
              style: context.text.caption,
            ),
            const Spacer(),
            SpeakerButton(id: 'assess_${q.id}', text: q.prompt, size: 34),
          ],
        ),
        const SizedBox(height: C.s8),
        MeterBar(value: progress, height: 6),
        const SizedBox(height: C.s16),

        LeafCard(
          tone: Tone.plain,
          radius: C.rLg,
          padding: const EdgeInsets.all(C.s16),
          border: Border.all(color: scheme.outlineVariant),
          child: Text(q.prompt, style: context.text.sectionTitle),
        ),
        const SizedBox(height: C.s10),

        // Subtle confidence calibration (thumb-zone 2-choice check)
        if (_verdict == null) ...[
          Row(
            children: [
              Text('Confidence:', style: context.text.caption),
              const SizedBox(width: C.s8),
              ChoiceChip(
                label: const Text('Guessing'),
                selected: _feltSure == false,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _feltSure = false),
              ),
              const SizedBox(width: C.s6),
              ChoiceChip(
                label: const Text('Pretty sure'),
                selected: _feltSure == true,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _feltSure = true),
              ),
            ],
          ),
          const SizedBox(height: C.s10),
        ] else
          const SizedBox(height: C.s4),

        for (var i = 0; i < q.options.length; i++) ...[
          _OptionTile(
            label: q.options[i],
            index: i,
            picked: _picked == i,
            verdict: _verdict,
            onTap: (_verdict != null || _submitting) ? null : () => _submitAnswer(i),
          ),
          const SizedBox(height: C.s10),
        ],

        if (_verdict == null && q.hint.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _showHint = !_showHint),
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
              label: Text(_showHint ? 'Hide hint' : 'Need a hint?'),
            ),
          ),
          if (_showHint)
            LeafCard(
              tone: Tone.sun,
              radius: C.rMd,
              padding: const EdgeInsets.all(C.s12),
              child: Text(q.hint, style: context.text.bodySmall),
            ),
        ],

        if (_submitting) ...[
          const SizedBox(height: C.s12),
          const Center(child: PulsingDots()),
        ],

        if (_verdict != null) ...[
          const SizedBox(height: C.s12),
          LeafCard(
            tone: _verdict!.correct ? Tone.mint : Tone.pink,
            radius: C.rMd,
            padding: const EdgeInsets.all(C.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _verdict!.correct ? 'Correct' : 'Not quite',
                      style: context.text.cardTitle,
                    ),
                    const Spacer(),
                    Pill(
                      text: _verdict!.correct
                          ? (_feltSure == true ? 'Review in 5d' : 'Review in 2d')
                          : 'Review in 10m',
                      tone: _verdict!.correct ? Tone.mint : Tone.sun,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: C.s4),
                Text(_verdict!.explanation, style: context.text.bodySmall),
                if (!_verdict!.correct && _feltSure == true) ...[
                  const SizedBox(height: C.s6),
                  Text(
                    'Good catch — this felt familiar, so revisiting this explanation locks it in.',
                    style: context.text.caption,
                  ),
                ],
                if (_verdict!.needsHelp) ...[
                  const SizedBox(height: C.s6),
                  Text(
                    'Your teacher has been notified to check in with you on this topic.',
                    style: context.text.caption,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: C.s14),
          FilledButton(
            onPressed: _next,
            child: Text(
              _index + 1 >= session.questions.length ? 'See results' : 'Next question',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummary(BuildContext context, ColorScheme scheme) {
    final score = _verdict?.sessionScore ?? 0;
    final total = _session?.questions.length ?? 5;
    return LeafCard(
      tone: Tone.mint,
      radius: C.rLg,
      padding: const EdgeInsets.all(C.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Session complete', style: context.text.screenTitle),
          const SizedBox(height: C.s6),
          Text(
            'You scored $score out of $total on $_subtopic.',
            style: context.text.bodyMuted,
          ),
          const SizedBox(height: C.s16),
          FilledButton.icon(
            onPressed: () => _startSession(_subtopic),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Generate new questions'),
          ),
          const SizedBox(height: C.s10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ImagineScreen(
                  clubId: _clubId,
                  concept: _subtopic,
                  autoGenerate: true,
                ),
              ),
            ),
            icon: const Icon(Icons.view_in_ar_rounded),
            label: const Text('Explore in Imagine'),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.index,
    required this.picked,
    required this.verdict,
    required this.onTap,
  });

  final String label;
  final int index;
  final bool picked;
  final AssessAnswerVerdict? verdict;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Tone tone = Tone.plain;
    Color borderColor = scheme.outlineVariant;
    if (verdict != null) {
      if (index == verdict!.correctIndex) {
        tone = Tone.mint;
        borderColor = C.mint;
      } else if (picked && !verdict!.correct) {
        tone = Tone.pink;
        borderColor = C.pink;
      }
    } else if (picked) {
      tone = Tone.blue;
      borderColor = scheme.primary;
    }

    return LeafCard(
      tone: tone,
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s14),
      border: Border.all(color: borderColor, width: picked ? 2 : 1),
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: scheme.surfaceContainerHigh,
            child: Text(
              String.fromCharCode(65 + index),
              style: C.labelSm.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(width: C.s12),
          Expanded(child: Text(label, style: context.text.body)),
        ],
      ),
    );
  }
}
