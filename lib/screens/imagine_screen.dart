import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../data/imagine_demos.dart';
import '../models/production_models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../widgets/interactive_lab_view.dart';
import 'assess_screen.dart';

/// Prompt-driven interactive 3D (Three.js) & 2D (Canvas) Imagine Studio.
///
/// Powered by Gemini 4 Hydrogen for live custom 3D physics explainers, and
/// pre-loaded with 4 detailed interactive breakable-physics 3D demos
/// (V3 Engine, Robotics Arm, Power Circuit & Coil, Wind Turbine).
class ImagineScreen extends StatefulWidget {
  const ImagineScreen({
    super.key,
    this.clubId,
    this.initialLabId,
    this.labId,
    this.concept,
    this.materialConcepts = const [],
    this.initialScene,
    this.autoGenerate = false,
    this.afterTutor = false,
    this.embedded = false,
  });

  final String? clubId;
  final String? initialLabId;
  final String? labId;
  final String? concept;
  final List<String> materialConcepts;
  final ImagineScene? initialScene;
  final bool autoGenerate;
  final bool afterTutor;
  final bool embedded;

  @override
  State<ImagineScreen> createState() => _ImagineScreenState();
}

class _ImagineScreenState extends State<ImagineScreen> {
  final _promptCtrl = TextEditingController();
  String _selectedSubtopic = '';
  String _enginePref = 'threejs'; // threejs | auto | canvas2d
  String _detailLevel = 'medium'; // low | medium | max
  ImagineScene? _activeScene;
  bool _generating = false;
  bool _sharingToChat = false;
  String? _error;

  String get _clubId =>
      widget.clubId ?? context.read<AppState>().activeClubId;

  List<String> _subtopicsFor(AppState state) {
    final list = <String>[
      ...widget.materialConcepts,
      ...state.lessonOutline(_clubId),
    ];
    final seen = <String>{};
    final dedup = <String>[];
    for (final s in list) {
      final clean = s.trim();
      if (clean.isNotEmpty && seen.add(clean.toLowerCase())) {
        dedup.add(clean);
      }
    }
    if (dedup.isEmpty) {
      final club = state.clubById(_clubId);
      dedup.add(club.title);
    }
    return dedup;
  }

  @override
  void initState() {
    super.initState();
    _activeScene = widget.initialScene;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      final subtopics = _subtopicsFor(state);
      final initial = (widget.concept != null && widget.concept!.trim().isNotEmpty)
          ? widget.concept!.trim()
          : (subtopics.isNotEmpty ? subtopics.first : '');
      setState(() => _selectedSubtopic = initial);

      if (_activeScene == null) {
        final cached = state.imagineScenesFor(_clubId);
        final match = cached.where(
          (s) => s.subtopic.toLowerCase() == initial.toLowerCase(),
        );
        if (match.isNotEmpty) {
          setState(() => _activeScene = match.first);
        } else if (widget.autoGenerate && initial.isNotEmpty) {
          _generate(
            prompt:
                'Build a detailed interactive 3D explainer with step-by-step formulas and breakable physics for $initial',
            subtopic: initial,
          );
        } else {
          // Immediately load the club's flagship 3D interactive physics demo
          final demos = ImagineDemos.forClub(_clubId);
          if (demos.isNotEmpty) {
            setState(() => _activeScene = demos.first);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate({
    String? prompt,
    String? subtopic,
    bool forceRegenerate = false,
    bool postToChat = false,
  }) async {
    final topic = (subtopic ?? _selectedSubtopic).trim();
    final textPrompt = (prompt ?? _promptCtrl.text).trim().isNotEmpty
        ? (prompt ?? _promptCtrl.text).trim()
        : 'Create a detailed interactive 3D explainer with step-by-step formulas, sliders, and breakable physics for $topic';
    if (_clubId.isEmpty || textPrompt.isEmpty) return;

    setState(() {
      if (postToChat) {
        _sharingToChat = true;
      } else {
        _generating = true;
      }
      _error = null;
    });

    try {
      final scene = await SupabaseService.generateImagineScene(
        clubId: _clubId,
        subtopic: topic.isEmpty ? textPrompt : topic,
        prompt: textPrompt,
        engine: _enginePref,
        detailLevel: _detailLevel,
        postToChat: postToChat,
        afterTutor: widget.afterTutor,
        forceRegenerate: forceRegenerate,
        onUsage: (u) {
          if (mounted) context.read<AppState>().applyUsageMap(u);
        },
      );
      if (!mounted) return;
      context.read<AppState>().addImagineScene(scene);
      setState(() => _activeScene = scene);
      if (postToChat) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Shared interactive 3D lab to club chat')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
          _sharingToChat = false;
        });
      }
    }
  }

  void _openFullscreen(ImagineScene scene) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FullscreenLabScreen(scene: scene),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final subtopics = _subtopicsFor(state);
    final savedScenes = state.imagineScenesFor(_clubId);
    final demos = ImagineDemos.forClub(_clubId);
    final scheme = Theme.of(context).colorScheme;
    final screenW = MediaQuery.sizeOf(context).width;
    final viewportHeight = screenW >= 720 ? 540.0 : 470.0;

    final body = ListView(
      padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
      children: [
        // ---------------------------------------- 1. Interactive 3D Demos Strip
        Row(
          children: [
            Icon(Icons.view_in_ar_rounded, size: 16, color: scheme.primary),
            const SizedBox(width: C.s6),
            Text('3D Physics Demos', style: context.text.eyebrow),
          ],
        ),
        const SizedBox(height: C.s8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: demos.length,
            separatorBuilder: (_, _) => const SizedBox(width: C.s8),
            itemBuilder: (context, i) {
              final demo = demos[i];
              final selected = _activeScene?.id == demo.id;
              return ChoiceChip(
                avatar: Icon(
                  switch (demo.id) {
                    '40000000-0000-4000-8000-000000000001' => Icons.settings_rounded,
                    '40000000-0000-4000-8000-000000000002' => Icons.precision_manufacturing_rounded,
                    '40000000-0000-4000-8000-000000000003' => Icons.bolt_rounded,
                    _ => Icons.wind_power_rounded,
                  },
                  size: 16,
                  color: selected ? scheme.onPrimary : scheme.primary,
                ),
                label: Text(demo.title.replaceFirst('3D ', '')),
                selected: selected,
                showCheckmark: false,
                selectedColor: scheme.primary,
                labelStyle: C.labelSm.copyWith(
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                ),
                onSelected: (_) => setState(() {
                  _activeScene = demo;
                  _selectedSubtopic = demo.subtopic;
                  _error = null;
                }),
              );
            },
          ),
        ),
        const SizedBox(height: C.s12),

        // ---------------------------------------- 2. Club Subtopics (per lesson)
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: subtopics.length,
            separatorBuilder: (_, _) => const SizedBox(width: C.s8),
            itemBuilder: (context, i) {
              final topic = subtopics[i];
              final selected = topic == _selectedSubtopic;
              return ChoiceChip(
                label: Text(topic),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) {
                  setState(() => _selectedSubtopic = topic);
                  final existing = savedScenes.where(
                    (s) => s.subtopic.toLowerCase() == topic.toLowerCase(),
                  );
                  if (existing.isNotEmpty) {
                    setState(() => _activeScene = existing.first);
                  } else {
                    _generate(
                      prompt:
                          'Build an interactive 3D physics explainer with step-by-step formulas and breakable stress states for $topic',
                      subtopic: topic,
                    );
                  }
                },
              );
            },
          ),
        ),
        const SizedBox(height: C.s12),

        // ---------------------------------------- 3. Prompt bar + 3D/2D toggle
        LeafCard(
          tone: Tone.plain,
          radius: C.rLg,
          padding: const EdgeInsets.all(C.s12),
          border: Border.all(color: scheme.outlineVariant),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _generate(),
                      decoration: InputDecoration(
                        hintText:
                            'Describe any 3D machine, circuit, or experiment to build...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: C.s14,
                          vertical: C.s10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  FilledButton(
                    onPressed: _generating ? null : () => _generate(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: C.s16),
                    ),
                    child: _generating
                        ? const PulsingDots(color: Colors.white, size: 4)
                        : const Text('Build 3D'),
                  ),
                ],
              ),
              const SizedBox(height: C.s10),
              Wrap(
                spacing: C.s6,
                runSpacing: C.s6,
                children: [
                  _EngineChip(
                    label: '3D Interactive',
                    selected: _enginePref == 'threejs',
                    onTap: () => setState(() => _enginePref = 'threejs'),
                  ),
                  _EngineChip(
                    label: 'Auto 3D/2D',
                    selected: _enginePref == 'auto',
                    onTap: () => setState(() => _enginePref = 'auto'),
                  ),
                  _EngineChip(
                    label: '2D Canvas',
                    selected: _enginePref == 'canvas2d',
                    onTap: () => setState(() => _enginePref = 'canvas2d'),
                  ),
                ],
              ),
              const SizedBox(height: C.s10),
              _DetailLevelSlider(
                value: _detailLevel,
                onChanged: (next) => setState(() => _detailLevel = next),
              ),
            ],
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
                  onPressed: _generating ? null : () => _generate(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          const SizedBox(height: C.s12),
        ],

        // ---------------------------------------- 4. Interactive 3D Viewport
        if (_generating)
          LeafCard(
            tone: Tone.blue,
            radius: C.rLg,
            padding: const EdgeInsets.symmetric(vertical: C.s48, horizontal: C.s20),
            child: Column(
              children: [
                const PulsingDots(size: 8),
                const SizedBox(height: C.s14),
                Text(
                  'Building your 3D physics lab...',
                  style: context.text.cardTitle,
                ),
                const SizedBox(height: C.s4),
                Text(
                  _selectedSubtopic,
                  style: context.text.bodySmallMuted,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else if (_activeScene != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  _activeScene!.title,
                  style: context.text.sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Open Full 3D Studio',
                onPressed: () => _openFullscreen(_activeScene!),
                icon: const Icon(Icons.fullscreen_rounded),
              ),
              Pill(
                text: _activeScene!.is3d ? '3D Physics' : '2D Lab',
                tone: _activeScene!.is3d ? Tone.blue : Tone.mint,
                dense: true,
              ),
            ],
          ),
          if (_activeScene!.summary.isNotEmpty) ...[
            const SizedBox(height: C.s4),
            Text(_activeScene!.summary, style: context.text.bodySmallMuted),
          ],
          const SizedBox(height: C.s10),
          InteractiveLabView(
            scene: _activeScene!,
            height: viewportHeight,
          ),
          const SizedBox(height: C.s10),
          if (_activeScene!.challengePrompt.isNotEmpty)
            LeafCard(
              tone: Tone.sun,
              radius: C.rMd,
              padding: const EdgeInsets.all(C.s12),
              child: Row(
                children: [
                  const Icon(Icons.science_outlined, size: 18),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: Text(
                      _activeScene!.challengePrompt,
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: C.s12),
          Wrap(
            spacing: C.s8,
            runSpacing: C.s8,
            children: [
              FilledButton.icon(
                onPressed: () => _openFullscreen(_activeScene!),
                icon: const Icon(Icons.open_in_full_rounded, size: 18),
                label: const Text('Full 3D'),
              ),
              FilledButton.tonalIcon(
                onPressed: _sharingToChat
                    ? null
                    : () => _generate(
                          prompt: _activeScene!.prompt,
                          subtopic: _activeScene!.subtopic,
                          postToChat: true,
                        ),
                icon: const Icon(Icons.forum_outlined, size: 18),
                label: Text(_sharingToChat ? 'Sharing...' : 'Share to Chat'),
              ),
              OutlinedButton.icon(
                onPressed: _generating
                    ? null
                    : () => _generate(
                          prompt: _activeScene!.prompt,
                          subtopic: _activeScene!.subtopic,
                          forceRegenerate: true,
                        ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Regenerate'),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AssessScreen(
                      clubId: _clubId,
                      initialConcept: _activeScene!.subtopic,
                      materialConcepts: subtopics,
                    ),
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Assess'),
              ),
            ],
          ),
        ] else
          EmptyState(
            icon: Icons.auto_awesome_rounded,
            title: 'Generate an interactive 3D lab',
            body: 'Pick a 3D demo or subtopic above, or describe any experiment to build.',
            action: FilledButton.icon(
              onPressed: _selectedSubtopic.isEmpty
                  ? null
                  : () => _generate(
                        prompt: 'Build an interactive 3D simulation for $_selectedSubtopic',
                        subtopic: _selectedSubtopic,
                      ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text('Build $_selectedSubtopic'),
            ),
          ),

        // ---------------------------------------- 5. Saved Club Labs
        if (savedScenes.isNotEmpty) ...[
          const SizedBox(height: C.s20),
          Text('Saved club labs', style: context.text.cardTitle),
          const SizedBox(height: C.s8),
          for (final scene in savedScenes.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: C.s8),
              child: LeafCard(
                tone: scene.id == _activeScene?.id ? Tone.blue : Tone.plain,
                radius: C.rMd,
                padding: const EdgeInsets.all(C.s12),
                border: Border.all(color: scheme.outlineVariant),
                onTap: () => setState(() {
                  _activeScene = scene;
                  _selectedSubtopic = scene.subtopic;
                }),
                child: Row(
                  children: [
                    Icon(
                      scene.is3d
                          ? Icons.view_in_ar_rounded
                          : Icons.tune_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: C.s10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            scene.title,
                            style: context.text.cardTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            scene.subtopic,
                            style: context.text.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Pill(
                      text: scene.is3d ? '3D' : '2D',
                      tone: scene.is3d ? Tone.blue : Tone.mint,
                      dense: true,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.afterTutor ? 'Imagine: $_selectedSubtopic' : 'Imagine',
        ),
        actions: [
          if (_activeScene != null)
            IconButton(
              tooltip: 'Full 3D',
              onPressed: () => _openFullscreen(_activeScene!),
              icon: const Icon(Icons.fullscreen_rounded),
            ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}

class _EngineChip extends StatelessWidget {
  const _EngineChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(
        label,
        style: C.labelSm.copyWith(
          color: selected ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: scheme.primary,
      onSelected: (_) => onTap(),
    );
  }
}

/// 3-stop Detail Level slider (Low / Medium / Max) with a short luminous
/// glow pulse animation when the user slides to Max, plus a clear daily usage
/// heads-up. Zero BackdropFilter so it stays smooth on budget phones.
class _DetailLevelSlider extends StatefulWidget {
  const _DetailLevelSlider({
    required this.value,
    required this.onChanged,
  });

  final String value; // 'low' | 'medium' | 'max'
  final ValueChanged<String> onChanged;

  @override
  State<_DetailLevelSlider> createState() => _DetailLevelSliderState();
}

class _DetailLevelSliderState extends State<_DetailLevelSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  static const _levels = ['low', 'medium', 'max'];
  static const _labels = ['Low', 'Medium', 'Max'];

  int get _index {
    final i = _levels.indexOf(widget.value);
    return i < 0 ? 1 : i;
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  void _selectIndex(int idx) {
    final clamped = idx.clamp(0, 2);
    final next = _levels[clamped];
    if (next == 'max' && widget.value != 'max') {
      _glowCtrl.forward(from: 0);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isMax = widget.value == 'max';
    final isLow = widget.value == 'low';

    final accent = isMax ? C.sun : (isLow ? C.mint : C.blue);

    return AnimatedBuilder(
      animation: _glowCtrl,
      builder: (context, child) {
        // Short blooming pulse that peaks smoothly then settles cleanly.
        final t = _glowCtrl.value;
        final pulse = isMax ? (1.0 - (t * 2 - 1).abs()).clamp(0.0, 1.0) : 0.0;
        final restingGlow = isMax ? 0.22 : 0.0;
        final glowStrength = (restingGlow + pulse * 0.65).clamp(0.0, 0.9);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: C.curve,
          padding: const EdgeInsets.fromLTRB(C.s12, C.s10, C.s12, C.s10),
          decoration: BoxDecoration(
            color: isMax
                ? (dark
                    ? const Color(0xFF241E12)
                    : const Color(0xFFFFF8E1))
                : (dark
                    ? const Color(0xFF13162D)
                    : const Color(0xFFF5F7FD)),
            borderRadius: C.leaf(C.rMd, soft: 1),
            border: Border.all(
              color: isMax
                  ? C.sun.withValues(alpha: 0.55 + pulse * 0.45)
                  : scheme.outlineVariant,
              width: isMax ? 1.5 : 1.0,
            ),
            boxShadow: glowStrength > 0.02
                ? [
                    BoxShadow(
                      color: C.sun.withValues(alpha: glowStrength * 0.45),
                      blurRadius: 12 + pulse * 14,
                      spreadRadius: pulse * 2.5,
                    ),
                    BoxShadow(
                      color: C.pink.withValues(alpha: pulse * 0.28),
                      blurRadius: 18,
                    ),
                  ]
                : const [],
          ),
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isMax
                    ? Icons.auto_awesome_rounded
                    : Icons.tune_rounded,
                size: 16,
                color: isMax ? (dark ? C.sun : const Color(0xFF9A6B00)) : scheme.primary,
              ),
              const SizedBox(width: C.s6),
              Text('Detail level', style: context.text.cardTitle),
              const Spacer(),
              Pill(
                text: _labels[_index],
                tone: isMax ? Tone.sun : (isLow ? Tone.mint : Tone.blue),
                dense: true,
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.18),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: _index.toDouble(),
              min: 0,
              max: 2,
              divisions: 2,
              label: _labels[_index],
              onChanged: (v) => _selectIndex(v.round()),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < _labels.length; i++)
                GestureDetector(
                  onTap: () => _selectIndex(i),
                  child: Text(
                    _labels[i],
                    style: context.text.caption.copyWith(
                      fontWeight: i == _index ? FontWeight.w800 : FontWeight.w500,
                      color: i == _index
                          ? (i == 2
                              ? (dark ? C.sun : const Color(0xFF9A6B00))
                              : scheme.primary)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: C.curve,
            child: isMax
                ? Padding(
                    padding: const EdgeInsets.only(top: C.s8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: dark ? C.sun : const Color(0xFF9A6B00),
                        ),
                        const SizedBox(width: C.s4),
                        Expanded(
                          child: Text(
                            'Max builds ultra-detailed 3D physics and uses a larger share of your daily AI meter.',
                            style: context.text.caption.copyWith(
                              color: dark ? const Color(0xFFFFE599) : const Color(0xFF7A5200),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
