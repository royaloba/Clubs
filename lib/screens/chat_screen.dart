import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../core/widgets/clubes_widgets.dart';
import '../core/widgets/speaker_button.dart';
import '../models/models.dart';
import '../models/production_models.dart';
import '../models/tone.dart';
import '../services/guardrail_service.dart';
import '../services/model_router.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../widgets/interactive_lab_view.dart';
import 'imagine_screen.dart';
import 'mentor_ingest_screen.dart';

/// Live Tutor & Group Chat interface for a club.
///
/// Serves as the primary Tutor space with:
///  - Learning Resources & Materials drawer/shelf displayed directly in Chat
///  - Active Subtopic context selector AND effortless Side-Question toggle
///    so learners can ask separate/tangent questions without losing context
///  - Real-time AI illustration generator grounded in the club's materials
///  - AssistLevel strip (Guide / Explain / Answer — Answer visible to mentor)
///  - Interactive 3D/2D Imagine lab cards inline in chat
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.clubId,
    this.initialSubtopic,
    this.embedded = false,
  });

  final String clubId;
  final String? initialSubtopic;
  final bool embedded;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  Mode _mode = Mode.tutor;
  AssistLevel _assistLevel = AssistLevel.guide;
  String? _selectedSubtopic;
  String? _selectedMaterialTitle;
  bool _isSideQuestion = false;
  bool _showResources = true;
  bool _sending = false;
  bool _aiWorking = false;
  bool _illustrating = false;
  String? _statusError;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _selectedSubtopic = widget.initialSubtopic;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      state.hydrateClub(widget.clubId);
      if (SupabaseService.isInitialized && state.isAuthenticated) {
        _channel = SupabaseService.subscribeClubChat(
          clubId: widget.clubId,
          onNewMessage: (msg) {
            if (!mounted) return;
            context.read<AppState>().addMessage(msg, clubId: widget.clubId);
            _scrollToBottom();
          },
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubtopic != oldWidget.initialSubtopic &&
        widget.initialSubtopic != null &&
        widget.initialSubtopic!.isNotEmpty) {
      setState(() {
        _selectedSubtopic = widget.initialSubtopic;
        _isSideQuestion = false;
      });
    }
  }

  @override
  void dispose() {
    unawaited(SupabaseService.removeChannel(_channel));
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 160,
          duration: C.base,
          curve: C.curve,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    final state = context.read<AppState>();
    if (state.needsGuardian) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Share your parent link code in Profile to unlock chat.'),
        ),
      );
      return;
    }

    const safety = SafetyFilter();
    if (safety.isCrisis(text)) {
      _inputCtrl.clear();
      state.addMessage(
        ChatMessage(
          id: 'safety_${DateTime.now().millisecondsSinceEpoch}',
          senderId: 'lucy',
          senderName: AppConfig.assistantName,
          sentAt: DateTime.now(),
          text: safety.crisisMessage(schoolName: state.schoolName),
          fromAi: true,
          mode: _mode,
        ),
        clubId: widget.clubId,
      );
      _scrollToBottom();
      return;
    }

    final scope = _isSideQuestion ? 'side' : 'topic';
    final subtopic = _selectedSubtopic ?? '';
    final matTitle = _selectedMaterialTitle;
    _inputCtrl.clear();
    setState(() {
      _sending = true;
      _aiWorking = true;
      _statusError = null;
    });

    try {
      final sent = await SupabaseService.sendChatMessage(
        clubId: widget.clubId,
        text: text,
        senderName: state.user.name,
        mode: _mode,
        attachment: {
          'scope': scope,
          if (subtopic.isNotEmpty) 'subtopic': subtopic,
        },
      );
      if (mounted) {
        state.addMessage(sent, clubId: widget.clubId);
        _scrollToBottom();
      }

      if (_mode == Mode.imagine) {
        final subtopics = state.lessonOutline(widget.clubId);
        final scene = await SupabaseService.generateImagineScene(
          clubId: widget.clubId,
          subtopic: subtopic.isNotEmpty
              ? subtopic
              : (subtopics.isNotEmpty
                  ? subtopics.first
                  : state.clubById(widget.clubId).title),
          prompt: text,
          detailLevel: 'medium',
          postToChat: true,
          onUsage: (u) {
            if (mounted) context.read<AppState>().applyUsageMap(u);
          },
        );
        if (mounted) {
          state.addImagineScene(scene);
        }
      } else {
        final res = await SupabaseService.askLucyChat(
          clubId: widget.clubId,
          message: text,
          mode: _mode,
          assistLevel: _assistLevel.name,
          subtopic: subtopic,
          questionScope: scope,
          materialTitle: matTitle,
          onUsage: (u) {
            if (mounted) context.read<AppState>().applyUsageMap(u);
          },
        );
        if (mounted && res['message'] is Map<String, dynamic>) {
          state.addMessage(
            ChatMessage.fromJson(Map<String, dynamic>.from(res['message'] as Map)),
            clubId: widget.clubId,
          );
          _scrollToBottom();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusError = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _aiWorking = false;
        });
      }
    }
  }

  Future<void> _generateInlineIllustration({
    required String topic,
    String? materialSnippet,
  }) async {
    if (_illustrating) return;
    setState(() {
      _illustrating = true;
      _statusError = null;
    });
    try {
      final res = await SupabaseService.generateConceptIllustration(
        clubId: widget.clubId,
        topic: topic,
        materialSnippet: materialSnippet,
        postToChat: true,
        onUsage: (u) {
          if (mounted) context.read<AppState>().applyUsageMap(u);
        },
      );
      if (mounted && res['message'] is Map<String, dynamic>) {
        context.read<AppState>().addMessage(
              ChatMessage.fromJson(Map<String, dynamic>.from(res['message'] as Map)),
              clubId: widget.clubId,
            );
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusError = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _illustrating = false);
    }
  }

  void _openMaterialSheet(ClubMaterial material) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: dark ? C.darkSurface : C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => SafeArea(
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(C.s20, C.s14, C.s20, C.s24),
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
              Row(
                children: [
                  Icon(material.kind.icon, color: scheme.primary),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: Text(material.title, style: context.text.screenTitle),
                  ),
                ],
              ),
              const SizedBox(height: C.s10),
              Wrap(
                spacing: C.s8,
                runSpacing: C.s6,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      setState(() {
                        _selectedMaterialTitle = material.title;
                        _isSideQuestion = false;
                        _inputCtrl.text = 'Explain the key idea in "${material.title}"';
                      });
                    },
                    icon: ClubesIcon(ClubesGlyph.tutorChat, size: 16, color: Colors.white),
                    label: const Text('Ask Tutor'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      _generateInlineIllustration(
                        topic: material.title,
                        materialSnippet: material.extractedText.isNotEmpty
                            ? material.extractedText
                            : material.sections.join(', '),
                      );
                    },
                    icon: ClubesIcon(
                      ClubesGlyph.illustrate,
                      size: 16,
                      color: scheme.primary,
                    ),
                    label: const Text('Illustrate'),
                  ),
                ],
              ),
              if (material.sections.isNotEmpty) ...[
                const SizedBox(height: C.s16),
                Text('Key concepts', style: context.text.cardTitle),
                const SizedBox(height: C.s8),
                Wrap(
                  spacing: C.s6,
                  runSpacing: C.s6,
                  children: [
                    for (final s in material.sections)
                      Pill(text: s, tone: Tone.blue, dense: true),
                  ],
                ),
              ],
              if (material.extractedText.isNotEmpty) ...[
                const SizedBox(height: C.s16),
                Text('Material notes', style: context.text.cardTitle),
                const SizedBox(height: C.s8),
                LeafCard(
                  tone: Tone.plain,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s14),
                  child: SelectableText(
                    material.extractedText,
                    style: context.text.body,
                  ),
                ),
              ] else ...[
                const SizedBox(height: C.s16),
                Text(
                  'Ask ${AppConfig.assistantName} anything about "${material.title}" in the chat below.',
                  style: context.text.bodySmallMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openImagineAttachment(ChatMessage msg) async {
    final sceneId = msg.imagineSceneId;
    if (sceneId == null || sceneId.isEmpty) return;

    final state = context.read<AppState>();
    ImagineScene? scene;
    for (final s in state.imagineScenesFor(widget.clubId)) {
      if (s.id == sceneId) {
        scene = s;
        break;
      }
    }
    scene ??= await SupabaseService.fetchImagineSceneById(sceneId);
    if (scene == null || !mounted) return;
    state.addImagineScene(scene);

    final loaded = scene;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s16, C.s14, C.s16, C.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loaded.title,
                      style: Theme.of(sheetCtx).textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Pill(
                    text: loaded.is3d ? '3D Three.js' : '2D Interactive',
                    tone: loaded.is3d ? Tone.blue : Tone.mint,
                    dense: true,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ],
              ),
              if (loaded.summary.isNotEmpty) ...[
                Text(loaded.summary, style: Theme.of(sheetCtx).textTheme.bodySmall),
                const SizedBox(height: C.s8),
              ],
              InteractiveLabView(scene: loaded, height: 420),
              if (loaded.challengePrompt.isNotEmpty) ...[
                const SizedBox(height: C.s10),
                LeafCard(
                  tone: Tone.sun,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s10),
                  child: Text(loaded.challengePrompt, style: Theme.of(sheetCtx).textTheme.bodySmall),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final club = state.clubById(widget.clubId);
    final messages = state.messagesFor(widget.clubId);
    final materials = state.materialsFor(widget.clubId);
    final subtopics = state.lessonOutline(widget.clubId);
    final isMentor = club.mentor.id == state.user.id;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final currentTopic = _selectedSubtopic ??
        (subtopics.isNotEmpty ? subtopics.first : club.title);

    final content = Column(
      children: [
        // ---------------------------------------- Learning Resources & Materials Shelf
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(C.s12, C.s8, C.s12, C.s8),
          decoration: BoxDecoration(
            color: dark ? C.darkSurface : C.surface,
            border: Border(bottom: BorderSide(color: dark ? C.darkLine : C.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.menu_book_rounded, size: 15, color: scheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      materials.isEmpty
                          ? 'Tutor & Club Materials'
                          : 'Club Resources (${materials.length})',
                      style: C.labelSm.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isMentor)
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MentorIngestScreen(clubId: widget.clubId),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add'),
                    ),
                  if (materials.isNotEmpty)
                    InkWell(
                      onTap: () => setState(() => _showResources = !_showResources),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Icon(
                          _showResources
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              if (_showResources && materials.isNotEmpty) ...[
                const SizedBox(height: C.s6),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: materials.length,
                    separatorBuilder: (_, _) => const SizedBox(width: C.s6),
                    itemBuilder: (context, i) {
                      final mat = materials[i];
                      final focused = _selectedMaterialTitle == mat.title;
                      return InkWell(
                        onTap: () => _openMaterialSheet(mat),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: focused
                                ? scheme.primary.withValues(alpha: 0.18)
                                : (dark ? C.darkChip : C.chip),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: focused
                                  ? scheme.primary
                                  : (dark ? C.darkLineStrong : C.line),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(mat.kind.icon, size: 14, color: scheme.primary),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 160),
                                child: Text(
                                  mat.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: C.labelSm.copyWith(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: C.s8),
              // Compact Assist Level & Mode Strip
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final lvl in [
                      AssistLevel.guide,
                      AssistLevel.explain,
                      AssistLevel.answer,
                    ]) ...[
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          lvl == AssistLevel.answer ? 'Full Answer' : lvl.label,
                          style: C.labelSm,
                        ),
                        selected: _mode != Mode.imagine && _assistLevel == lvl,
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          _mode = Mode.tutor;
                          _assistLevel = lvl;
                        }),
                      ),
                      const SizedBox(width: C.s6),
                    ],
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      avatar: ClubesIcon(
                        ClubesGlyph.imagine3d,
                        size: 14,
                        color: _mode == Mode.imagine ? Colors.white : C.pink,
                      ),
                      label: Text('3D in Chat', style: C.labelSm),
                      selected: _mode == Mode.imagine,
                      showCheckmark: false,
                      onSelected: (_) => setState(() {
                        _mode = _mode == Mode.imagine ? Mode.tutor : Mode.imagine;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (state.needsGuardian)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: C.s16, vertical: C.s10),
            color: C.sunTint,
            child: Text(
              'Read-only until a parent approves chat (share code ${state.parentLinkCode ?? ''} in Profile).',
              style: C.labelSm.copyWith(color: C.ink),
            ),
          ),

        if (_statusError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: C.s16, vertical: C.s8),
            color: C.pinkTint,
            child: Text(_statusError!, style: C.labelSm.copyWith(color: C.ink)),
          ),

        // ---------------------------------------- Live Message Stream
        Expanded(
          child: RepaintBoundary(
            child: messages.isEmpty
                ? EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'Tutor & Class Chat',
                    body:
                        'Read club materials above, ask ${AppConfig.assistantName} step-by-step questions, tap Side Question for separate curiosity, or generate real-time illustrations.',
                  )
                : ListView.separated(
                    controller: _scrollCtrl,
                    cacheExtent: 120,
                    padding: const EdgeInsets.fromLTRB(C.s14, C.s12, C.s14, C.s16),
                    itemCount: messages.length + ((_aiWorking || _illustrating) ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: C.s10),
                    itemBuilder: (context, i) {
                      if ((_aiWorking || _illustrating) && i == messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: LeafCard(
                            tone: _illustrating ? Tone.pink : _mode.tone,
                            radius: C.rMd,
                            padding: const EdgeInsets.symmetric(
                              horizontal: C.s14,
                              vertical: C.s10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const PulsingDots(size: 5),
                                const SizedBox(width: C.s8),
                                Text(
                                  _illustrating
                                      ? 'Generating live illustration from material...'
                                      : _mode == Mode.imagine
                                          ? 'Building interactive 3D lab...'
                                          : '${AppConfig.assistantName} is thinking...',
                                  style: context.text.caption,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final msg = messages[i];
                      final mine = msg.senderId == state.user.id && !msg.fromAi;
                      return _ChatBubble(
                        message: msg,
                        mine: mine,
                        onOpenImagine: msg.hasImagineScene
                            ? () => _openImagineAttachment(msg)
                            : null,
                        onIllustrate: msg.fromAi && !msg.hasIllustration && !_illustrating
                            ? () => _generateInlineIllustration(
                                  topic: currentTopic,
                                  materialSnippet: msg.text,
                                )
                            : null,
                      );
                    },
                  ),
          ),
        ),

        // ---------------------------------------- Context + Side-Question + Composer
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(C.s12, C.s8, C.s12, C.s10),
            decoration: BoxDecoration(
              color: dark ? C.darkSurface : C.surface,
              border: Border(top: BorderSide(color: dark ? C.darkLine : C.line)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Context & Side-Question Strip
                Row(
                  children: [
                    // Main Topic vs Separate Side Question Toggle
                    InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _isSideQuestion = !_isSideQuestion);
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: C.fast,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _isSideQuestion
                              ? C.sun.withValues(alpha: dark ? 0.22 : 0.30)
                              : (dark ? C.darkChip : C.chip),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _isSideQuestion
                                ? C.sun
                                : (dark ? C.darkLineStrong : C.line),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isSideQuestion
                                  ? Icons.alt_route_rounded
                                  : Icons.topic_outlined,
                              size: 13,
                              color: _isSideQuestion
                                  ? (dark ? C.sun : const Color(0xFF7A5600))
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isSideQuestion ? 'Side Question' : 'Topic Context',
                              style: C.labelSm.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _isSideQuestion
                                    ? (dark ? C.sun : C.ink)
                                    : scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: C.s6),
                    if (!_isSideQuestion && subtopics.isNotEmpty)
                      Expanded(
                        child: PopupMenuButton<String>(
                          tooltip: 'Change active subtopic context',
                          onSelected: (v) => setState(() => _selectedSubtopic = v),
                          itemBuilder: (_) => [
                            for (final s in subtopics)
                              PopupMenuItem(value: s, child: Text(s)),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: dark ? C.darkCard : C.paper,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: dark ? C.darkLine : C.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    currentTopic,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: C.labelSm.copyWith(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          'Ask anything outside the main lesson thread',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.caption,
                        ),
                      ),
                    const SizedBox(width: C.s6),
                    // Real-time illustration trigger
                    InkWell(
                      onTap: _illustrating || state.needsGuardian
                          ? null
                          : () {
                              final prompt = _inputCtrl.text.trim().isNotEmpty
                                  ? _inputCtrl.text.trim()
                                  : currentTopic;
                              _generateInlineIllustration(
                                topic: prompt,
                                materialSnippet: materials.isNotEmpty
                                    ? materials.first.extractedText
                                    : club.focus,
                              );
                            },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: C.pink.withValues(alpha: dark ? 0.18 : 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClubesIcon(ClubesGlyph.illustrate, size: 13, color: C.pink),
                            const SizedBox(width: 4),
                            Text(
                              'Illustrate',
                              style: C.labelSm.copyWith(
                                fontSize: 11,
                                color: dark ? C.pink : const Color(0xFFA61B52),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: C.s8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        enabled: !state.needsGuardian && !_sending,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: state.needsGuardian
                              ? 'Waiting for parent approval'
                              : _mode == Mode.imagine
                                  ? 'Prompt an interactive 3D lab...'
                                  : _isSideQuestion
                                      ? 'Ask a separate side question...'
                                      : 'Ask ${AppConfig.assistantName} about $currentTopic...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: C.s16,
                            vertical: C.s10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: C.s8),
                    IconButton.filled(
                      onPressed: state.needsGuardian || _sending ? null : _send,
                      icon: Icon(
                        _mode == Mode.imagine
                            ? Icons.auto_awesome_rounded
                            : Icons.send_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(
        title: Text(club.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Open Imagine Studio',
            icon: ClubesIcon(ClubesGlyph.imagine3d, size: 20, color: scheme.onSurface),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ImagineScreen(clubId: widget.clubId),
              ),
            ),
          ),
        ],
      ),
      body: content,
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.mine,
    this.onOpenImagine,
    this.onIllustrate,
  });

  final ChatMessage message;
  final bool mine;
  final VoidCallback? onOpenImagine;
  final VoidCallback? onIllustrate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final align = mine ? Alignment.centerRight : Alignment.centerLeft;
    final tone = message.fromAi
        ? (message.mode?.tone ?? Tone.blue)
        : (mine ? Tone.blue : Tone.plain);

    return Align(
      alignment: align,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        child: LeafCard(
          tone: tone,
          radius: C.rMd,
          soft: mine ? 1 : 3,
          padding: const EdgeInsets.all(C.s12),
          border: tone == Tone.plain
              ? Border.all(color: scheme.outlineVariant)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.fromAi ? AppConfig.assistantName : message.senderName,
                    style: context.text.caption.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (message.isSideQuestion) ...[
                    const SizedBox(width: C.s6),
                    const Pill(text: 'Side Q', tone: Tone.sun, dense: true),
                  ],
                  if (message.fromMentor) ...[
                    const SizedBox(width: C.s6),
                    const Pill(text: 'Mentor', tone: Tone.mint, dense: true),
                  ],
                  if (message.fromAi) ...[
                    const SizedBox(width: C.s6),
                    SpeakerButton(id: 'msg_${message.id}', text: message.text, size: 28),
                  ],
                ],
              ),
              const SizedBox(height: C.s4),
              Text(message.text, style: context.text.body),
              if (message.hasIllustration) ...[
                const SizedBox(height: C.s10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      message.illustrationUrl!,
                      cacheWidth: 640,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: C.darkCard,
                        alignment: Alignment.center,
                        child: Text('Illustration saved', style: context.text.caption),
                      ),
                    ),
                  ),
                ),
              ],
              if (onIllustrate != null) ...[
                const SizedBox(height: C.s6),
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: onIllustrate,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClubesIcon(ClubesGlyph.illustrate, size: 12, color: C.pink),
                          const SizedBox(width: 4),
                          Text(
                            'Visualise this',
                            style: C.labelSm.copyWith(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (message.hasImagineScene && onOpenImagine != null) ...[
                const SizedBox(height: C.s10),
                LeafCard(
                  tone: Tone.plain,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s12),
                  border: Border.all(color: scheme.primary, width: 1.4),
                  onTap: onOpenImagine,
                  child: Row(
                    children: [
                      ClubesIcon(ClubesGlyph.imagine3d, size: 20, color: scheme.primary),
                      const SizedBox(width: C.s10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.attachmentData['title'] as String? ??
                                  'Interactive Lab',
                              style: context.text.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Tap to interact live (${message.attachmentData['engine'] == 'threejs' ? '3D' : '2D'})',
                              style: context.text.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.play_circle_fill_rounded, color: C.blue),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
