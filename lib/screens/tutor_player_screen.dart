import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../core/widgets/lucy_mascot.dart';
import '../core/widgets/speaker_button.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';
import 'assess_screen.dart';
import 'imagine_screen.dart';

/// Step-by-step Tutor lesson player.
///
/// After completing every Tutor session, offers and launches a tailored
/// **Imagine** interactive 3D/2D session for the exact subtopic just taught.
/// Zero XP, zero Logbook writes.
class TutorPlayerScreen extends StatefulWidget {
  const TutorPlayerScreen({
    super.key,
    required this.clubId,
    required this.node,
  });

  final String clubId;
  final PathNode node;

  @override
  State<TutorPlayerScreen> createState() => _TutorPlayerScreenState();
}

class _TutorPlayerScreenState extends State<TutorPlayerScreen> {
  int _step = 0;
  bool _showHint = false;
  bool _finished = false;
  int _elapsedSeconds = 0;
  Timer? _focusTimer;
  final _answerCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _focusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_finished) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  String get _focusLabel {
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  List<TutorStep> get _steps {
    if (widget.node.steps.isNotEmpty) return widget.node.steps;
    return [
      TutorStep(
        heading: widget.node.title,
        body: widget.node.subtitle.isNotEmpty
            ? widget.node.subtitle
            : 'Explore ${widget.node.title} step by step using your club notes.',
        prompt: 'In one sentence, what is the main idea of ${widget.node.title}?',
        hint: 'Look at the relationship between the main quantities or concepts.',
      ),
    ];
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step + 1 < _steps.length) {
      setState(() {
        _step++;
        _showHint = false;
        _answerCtrl.clear();
      });
      return;
    }

    await context.read<AppState>().completePathNode(widget.clubId, widget.node.id);
    if (mounted) {
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final outline = state.lessonOutline(widget.clubId);

    if (_finished) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.node.title)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(C.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Center(child: LucyMascot(mood: LucyMood.cheer, size: 72)),
                const SizedBox(height: C.s16),
                Text(
                  'Lesson complete',
                  style: C.h1(28).copyWith(color: scheme.onSurface),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: C.s8),
                Text(
                  'Now explore "${widget.node.title}" hands-on in an interactive Imagine session.',
                  style: context.text.bodyMuted,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: C.s24),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => ImagineScreen(
                          clubId: widget.clubId,
                          concept: widget.node.title,
                          materialConcepts: outline,
                          autoGenerate: true,
                          afterTutor: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.view_in_ar_rounded),
                  label: const Text('Start Imagine Interactive Session'),
                ),
                const SizedBox(height: C.s10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => AssessScreen(
                          clubId: widget.clubId,
                          initialConcept: widget.node.title,
                          materialConcepts: outline,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text('Take Real-Time Assess'),
                ),
                const SizedBox(height: C.s8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to Club'),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }

    final current = _steps[_step];
    final progress = (_step + 1) / _steps.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.node.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: C.s12),
            child: SpeakerButton(
              id: 'tutor_${widget.node.id}_$_step',
              text: '${current.heading}. ${current.body}',
              size: 36,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, C.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MeterBar(value: progress, height: 6),
              const SizedBox(height: C.s6),
              Row(
                children: [
                  Text('Step ${_step + 1} of ${_steps.length}', style: context.text.caption),
                  const Spacer(),
                  Icon(Icons.timer_outlined, size: 13, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text('Focus $_focusLabel', style: context.text.caption),
                ],
              ),
              const SizedBox(height: C.s16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LeafCard(
                        tone: Tone.blue,
                        radius: C.rLg,
                        padding: const EdgeInsets.all(C.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(current.heading, style: context.text.sectionTitle),
                            const SizedBox(height: C.s8),
                            Text(current.body, style: context.text.body),
                          ],
                        ),
                      ),
                      const SizedBox(height: C.s16),
                      Text(current.prompt, style: context.text.cardTitle),
                      const SizedBox(height: C.s4),
                      Text(
                        'Try recalling from memory first before checking a hint.',
                        style: context.text.caption,
                      ),
                      const SizedBox(height: C.s8),
                      TextField(
                        controller: _answerCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Write your thought...',
                        ),
                      ),
                      if (current.hint.isNotEmpty) ...[
                        const SizedBox(height: C.s8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(() => _showHint = !_showHint),
                            icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                            label: Text(_showHint ? 'Hide hint' : 'Hint'),
                          ),
                        ),
                        if (_showHint)
                          LeafCard(
                            tone: Tone.sun,
                            radius: C.rMd,
                            padding: const EdgeInsets.all(C.s12),
                            child: Text(current.hint, style: context.text.bodySmall),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: C.s12),
              FilledButton(
                onPressed: _next,
                child: Text(
                  _step + 1 < _steps.length ? 'Continue' : 'Finish & Imagine',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
