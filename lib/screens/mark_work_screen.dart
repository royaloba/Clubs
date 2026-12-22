import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';

/// Flexible Live Teacher Note & Photo Marking Screen.
///
/// Supports 6 note & assignment types (Auto-Detect, Math/Calculations, Essay,
/// Labelled Diagram, Class Notes, Code/Logic), customizable max score & rubric,
/// and BOTH exercise-book photo capture AND typed/pasted student notes.
///
/// Enforces the core product invariant:
///  - AI transcribes and prepares a visible **DRAFT** only.
///  - Only the teacher's confirmed mark is saved to Postgres (`teacher_score`).
class MarkWorkScreen extends StatefulWidget {
  const MarkWorkScreen({super.key, this.studentName});

  final String? studentName;

  @override
  State<MarkWorkScreen> createState() => _MarkWorkScreenState();
}

class _MarkWorkScreenState extends State<MarkWorkScreen> {
  final _picker = ImagePicker();
  final _assignmentCtrl = TextEditingController(text: 'Classwork Exercise');
  final _typedNoteCtrl = TextEditingController();
  final _customRubricCtrl = TextEditingController();
  final _transcriptCtrl = TextEditingController();
  final _feedbackCtrl = TextEditingController();

  String? _clubId;
  String? _studentId;
  Uint8List? _photoBytes;
  String _noteType = 'auto';
  String _detectedType = 'auto';
  int _maxScore = 10;
  bool _pasteMode = false;

  bool _reading = false;
  bool _saving = false;
  String? _error;

  double _confidence = 0;
  int _aiDraftScore = 0;
  int _teacherScore = 0;
  bool _hasDraft = false;
  List<Map<String, dynamic>> _rubricBreakdown = const [];

  static const _noteTypes = <String, String>{
    'auto': 'Auto-detect',
    'math_calc': 'Math / Calc',
    'essay': 'Essay',
    'diagram': 'Diagram',
    'short_notes': 'Class Notes',
    'code_logic': 'Code / Logic',
  };

  static const _scoreScales = <int>[10, 20, 50, 100];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      final owned = state.clubs.where((c) => c.mentor.id == state.user.id).toList();
      if (owned.isNotEmpty) {
        setState(() => _clubId = owned.first.id);
        state.loadClubRoster(owned.first.id);
      }
    });
  }

  @override
  void dispose() {
    _assignmentCtrl.dispose();
    _typedNoteCtrl.dispose();
    _customRubricCtrl.dispose();
    _transcriptCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  List<String> _parsedCustomRubric() {
    return _customRubricCtrl.text
        .split(RegExp(r'[\n,;]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _capture(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _photoBytes = bytes;
        _pasteMode = false;
        _hasDraft = false;
        _error = null;
      });
      await _runAiDraft(photoBytes: bytes);
    } catch (_) {
      setState(() => _error = 'Could not capture photo.');
    }
  }

  Future<void> _runAiDraft({Uint8List? photoBytes, String? noteText}) async {
    setState(() {
      _reading = true;
      _error = null;
    });
    try {
      final res = await SupabaseService.transcribeAndDraftMark(
        photoBytes: photoBytes,
        noteText: noteText,
        noteType: _noteType,
        assignmentTitle: _assignmentCtrl.text.trim(),
        rubric: _parsedCustomRubric(),
        maxScore: _maxScore,
        onUsage: (u) {
          if (mounted) context.read<AppState>().applyUsageMap(u);
        },
      );
      if (!mounted) return;
      final draftScore = (res['ai_draft_score'] as num?)?.toInt() ?? 0;
      final rawBreak = (res['rubric_breakdown'] as List<dynamic>?) ?? const [];
      setState(() {
        _detectedType = res['detected_note_type'] as String? ?? _noteType;
        _transcriptCtrl.text = res['transcript'] as String? ?? '';
        _feedbackCtrl.text = res['ai_draft_feedback'] as String? ?? '';
        _confidence = (res['ocr_confidence'] as num?)?.toDouble() ?? 0.85;
        _aiDraftScore = draftScore.clamp(0, _maxScore);
        _teacherScore = _aiDraftScore;
        _rubricBreakdown = rawBreak
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _hasDraft = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  Future<void> _confirmAndSave() async {
    if (_clubId == null || _studentId == null) {
      setState(() => _error = 'Select a club and student first.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final club = context.read<AppState>().clubById(_clubId!);
      await SupabaseService.saveConfirmedTeacherMark(
        clubId: _clubId!,
        studentId: _studentId!,
        assignmentTitle: _assignmentCtrl.text.trim(),
        subjectCode: club.subjectCode ?? 'GEN',
        maxScore: _maxScore,
        aiScore: _aiDraftScore,
        aiFeedback: _feedbackCtrl.text.trim(),
        transcript: _transcriptCtrl.text.trim(),
        ocrConfidence: _confidence,
        teacherScore: _teacherScore,
        teacherFeedback: _feedbackCtrl.text.trim(),
        photoBytes: _photoBytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Confirmed teacher mark saved ($_teacherScore/$_maxScore)'),
        ),
      );
      setState(() {
        _photoBytes = null;
        _typedNoteCtrl.clear();
        _hasDraft = false;
        _rubricBreakdown = const [];
        _transcriptCtrl.clear();
        _feedbackCtrl.clear();
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final owned = state.clubs.where((c) => c.mentor.id == state.user.id).toList();
    final roster = _clubId == null ? const <Person>[] : state.rosterFor(_clubId!);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mark Work')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
          children: [
            if (_error != null) ...[
              LeafCard(
                tone: Tone.pink,
                radius: C.rMd,
                padding: const EdgeInsets.all(C.s12),
                child: Text(_error!, style: context.text.bodySmall),
              ),
              const SizedBox(height: C.s12),
            ],

            if (owned.isEmpty)
              const EmptyState(
                icon: Icons.camera_alt_outlined,
                title: 'Create a club first',
                body: 'Once students join your club, snap photos or paste notes here to draft and confirm marks.',
              )
            else ...[
              DropdownButtonFormField<String>(
                initialValue: _clubId,
                decoration: const InputDecoration(hintText: 'Select club'),
                items: owned
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.title)))
                    .toList(),
                onChanged: (v) {
                  setState(() {
                    _clubId = v;
                    _studentId = null;
                  });
                  if (v != null) state.loadClubRoster(v);
                },
              ),
              const SizedBox(height: C.s10),
              DropdownButtonFormField<String>(
                initialValue: roster.any((p) => p.id == _studentId) ? _studentId : null,
                decoration: const InputDecoration(hintText: 'Select student'),
                items: roster
                    .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                    .toList(),
                onChanged: (v) => setState(() => _studentId = v),
              ),
              const SizedBox(height: C.s10),
              TextField(
                controller: _assignmentCtrl,
                decoration: const InputDecoration(hintText: 'Assignment or note title'),
              ),
              const SizedBox(height: C.s12),

              // Flexible Note Type Picker
              Text('Note type', style: context.text.cardTitle),
              const SizedBox(height: C.s6),
              Wrap(
                spacing: C.s6,
                runSpacing: C.s6,
                children: _noteTypes.entries.map((e) {
                  final sel = _noteType == e.key;
                  return ChoiceChip(
                    label: Text(e.value),
                    selected: sel,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _noteType = e.key),
                  );
                }).toList(),
              ),
              const SizedBox(height: C.s12),

              // Max Score scale + Optional Custom Rubric
              Row(
                children: [
                  Text('Max score:', style: context.text.cardTitle),
                  const SizedBox(width: C.s8),
                  for (final s in _scoreScales) ...[
                    ChoiceChip(
                      label: Text('$s'),
                      selected: _maxScore == s,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() {
                        _maxScore = s;
                        if (_teacherScore > s) _teacherScore = s;
                      }),
                    ),
                    const SizedBox(width: C.s6),
                  ],
                ],
              ),
              const SizedBox(height: C.s10),
              TextField(
                controller: _customRubricCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Optional custom rubric (comma or new line separated)',
                ),
              ),
              const SizedBox(height: C.s14),

              // Input Modes: Camera / Gallery / Typed Note
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _reading ? null : () => _capture(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: const Text('Snap'),
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _reading ? null : () => _capture(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: C.s8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _reading
                          ? null
                          : () => setState(() => _pasteMode = !_pasteMode),
                      icon: const Icon(Icons.notes_rounded, size: 18),
                      label: const Text('Text'),
                    ),
                  ),
                ],
              ),

              if (_pasteMode) ...[
                const SizedBox(height: C.s12),
                TextField(
                  controller: _typedNoteCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    hintText: 'Paste or type student essay, class notes, or code to draft a review...',
                  ),
                ),
                const SizedBox(height: C.s8),
                FilledButton.tonalIcon(
                  onPressed: _reading
                      ? null
                      : () {
                          final txt = _typedNoteCtrl.text.trim();
                          if (txt.isEmpty) {
                            setState(() => _error = 'Enter student work text first.');
                            return;
                          }
                          _runAiDraft(noteText: txt);
                        },
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Draft AI Review'),
                ),
              ],

              if (_photoBytes != null) ...[
                const SizedBox(height: C.s14),
                ClipRRect(
                  borderRadius: C.leaf(C.rMd),
                  child: Image.memory(
                    _photoBytes!,
                    height: 180,
                    fit: BoxFit.cover,
                    cacheWidth: 600,
                  ),
                ),
              ],

              if (_reading) ...[
                const SizedBox(height: C.s16),
                LeafCard(
                  tone: Tone.blue,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s16),
                  child: Row(
                    children: [
                      const PulsingDots(),
                      const SizedBox(width: C.s12),
                      Expanded(
                        child: Text(
                          'Reading note & preparing draft rubric review...',
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (_hasDraft) ...[
                const SizedBox(height: C.s16),
                LeafCard(
                  tone: Tone.sun,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s12),
                  child: Row(
                    children: [
                      const Pill(text: 'AI DRAFT', tone: Tone.sun, dense: true),
                      const SizedBox(width: C.s8),
                      Expanded(
                        child: Text(
                          '${_noteTypes[_detectedType] ?? _detectedType} · Suggested $_aiDraftScore/$_maxScore (${(_confidence * 100).round()}% confidence). Only your confirmed score counts.',
                          style: context.text.caption,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_rubricBreakdown.isNotEmpty) ...[
                  const SizedBox(height: C.s12),
                  LeafCard(
                    tone: Tone.plain,
                    radius: C.rMd,
                    padding: const EdgeInsets.all(C.s12),
                    border: Border.all(color: scheme.outlineVariant),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RUBRIC BREAKDOWN (DRAFT)', style: context.text.eyebrow),
                        const SizedBox(height: C.s8),
                        for (final item in _rubricBreakdown)
                          Padding(
                            padding: const EdgeInsets.only(bottom: C.s6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  item['passed'] == true
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  size: 16,
                                  color: item['passed'] == true
                                      ? C.mint
                                      : C.pink,
                                ),
                                const SizedBox(width: C.s8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['criterion']?.toString() ?? '',
                                        style: context.text.bodySmall.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if ((item['note']?.toString() ?? '').isNotEmpty)
                                        Text(
                                          item['note'].toString(),
                                          style: context.text.caption,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: C.s12),
                Text('Editable transcript', style: context.text.cardTitle),
                const SizedBox(height: C.s6),
                TextField(controller: _transcriptCtrl, maxLines: 4),
                const SizedBox(height: C.s14),

                Text(
                  'Your confirmed mark: $_teacherScore / $_maxScore',
                  style: context.text.sectionTitle,
                ),
                Slider(
                  value: _teacherScore.toDouble(),
                  min: 0,
                  max: _maxScore.toDouble(),
                  divisions: _maxScore,
                  label: '$_teacherScore',
                  onChanged: (v) => setState(() => _teacherScore = v.round()),
                ),
                const SizedBox(height: C.s8),
                Text('Feedback to student', style: context.text.cardTitle),
                const SizedBox(height: C.s6),
                TextField(controller: _feedbackCtrl, maxLines: 3),
                const SizedBox(height: C.s16),
                FilledButton(
                  onPressed: _saving ? null : _confirmAndSave,
                  child: _saving
                      ? const PulsingDots(color: Colors.white)
                      : Text('Confirm & Save Mark ($_teacherScore/$_maxScore)'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
