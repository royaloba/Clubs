import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';

/// Live Teacher Material Ingest screen backed by `club-materials` Storage and
/// `ai-ingest` Edge Function (Gemini 3.8 Flash).
class MentorIngestScreen extends StatefulWidget {
  const MentorIngestScreen({super.key, this.clubId});
  final String? clubId;

  @override
  State<MentorIngestScreen> createState() => _MentorIngestScreenState();
}

class _MentorIngestScreenState extends State<MentorIngestScreen> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  Uint8List? _fileBytes;
  String? _fileName;
  String _fileKind = 'notes';
  bool _ingesting = false;
  bool _publishing = false;
  bool _generateVisual = true;
  String? _error;

  List<Map<String, dynamic>> _drafts = const [];
  final Set<String> _acceptedIds = {};

  String get _clubId => widget.clubId ?? context.read<AppState>().activeClubId;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'md', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (res != null && res.files.isNotEmpty) {
        final f = res.files.first;
        if (f.bytes != null) {
          setState(() {
            _fileBytes = f.bytes;
            _fileName = f.name;
            _fileKind = f.name.toLowerCase().endsWith('.pdf') ? 'document' : 'notes';
            if (_titleCtrl.text.trim().isEmpty) {
              _titleCtrl.text = f.name.replaceAll(RegExp(r'\.[^.]+$'), '');
            }
          });
        }
      }
    } catch (_) {
      setState(() => _error = 'Could not open file picker.');
    }
  }

  Future<void> _draftWithAi() async {
    final title = _titleCtrl.text.trim().isEmpty ? 'Lesson Notes' : _titleCtrl.text.trim();
    final notes = _notesCtrl.text.trim();
    if (_fileBytes == null && notes.isEmpty) {
      setState(() => _error = 'Upload a file or paste your lesson notes first.');
      return;
    }

    setState(() {
      _ingesting = true;
      _error = null;
    });

    try {
      String? mime;
      if (_fileName != null) {
        final lower = _fileName!.toLowerCase();
        mime = lower.endsWith('.pdf')
            ? 'application/pdf'
            : lower.endsWith('.png')
                ? 'image/png'
                : lower.endsWith('.jpg') || lower.endsWith('.jpeg')
                    ? 'image/jpeg'
                    : 'text/plain';
      }

      final res = await SupabaseService.ingestMaterial(
        clubId: _clubId,
        title: title,
        kind: _fileKind,
        extractedText: notes,
        fileBytes: _fileBytes,
        fileName: _fileName,
        contentType: mime,
      );

      final rawDrafts = (res['drafts'] as List<dynamic>? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _drafts = rawDrafts;
        _acceptedIds
          ..clear()
          ..addAll(rawDrafts.map((d) => d['id'] as String));
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _ingesting = false);
    }
  }

  Future<void> _publish() async {
    if (_acceptedIds.isEmpty) return;
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      await SupabaseService.publishLearningObjects(_acceptedIds.toList());
      if (_generateVisual) {
        try {
          final topic = _titleCtrl.text.trim().isNotEmpty
              ? _titleCtrl.text.trim()
              : (_drafts.isNotEmpty
                  ? (_drafts.first['subtopic'] as String? ?? 'Lesson Concept')
                  : 'Lesson Concept');
          await SupabaseService.generateConceptIllustration(
            clubId: _clubId,
            topic: topic,
            materialSnippet: _notesCtrl.text.trim(),
            postToChat: true,
          );
        } catch (_) {
          // Non-fatal: published subtopics still land cleanly
        }
      }
      if (!mounted) return;
      await context.read<AppState>().hydrateClub(_clubId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Published ${_acceptedIds.length} subtopic(s) to Path & Chat')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Lesson Studio')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
          children: [
            // Visual 3-step studio header
            Container(
              padding: const EdgeInsets.all(C.s14),
              decoration: BoxDecoration(
                color: dark ? C.darkCard : C.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: dark ? C.darkLine : C.line),
              ),
              child: Row(
                children: [
                  _StepDot(num: '1', label: 'Material', active: true),
                  const Spacer(),
                  _StepDot(num: '2', label: 'AI Subtopics', active: _drafts.isNotEmpty),
                  const Spacer(),
                  _StepDot(num: '3', label: 'Publish', active: _publishing),
                ],
              ),
            ),
            const SizedBox(height: C.s14),
            if (_error != null) ...[
              LeafCard(
                tone: Tone.pink,
                radius: C.rMd,
                padding: const EdgeInsets.all(C.s12),
                child: Text(_error!, style: context.text.bodySmall),
              ),
              const SizedBox(height: C.s12),
            ],

            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(hintText: 'Material title (e.g. Electric Circuits & Power)'),
            ),
            const SizedBox(height: C.s10),
            OutlinedButton.icon(
              onPressed: _ingesting ? null : _pickFile,
              icon: const Icon(Icons.attach_file_rounded),
              label: Text(_fileName ?? 'Upload PDF, text, or image notes'),
            ),
            const SizedBox(height: C.s10),
            TextField(
              controller: _notesCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Or paste your lesson notes here...',
              ),
            ),
            const SizedBox(height: C.s8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Generate real-time illustration on publish'),
              subtitle: Text(
                'Creates a material-grounded visual diagram directly in Chat',
                style: context.text.caption,
              ),
              value: _generateVisual,
              onChanged: (v) => setState(() => _generateVisual = v),
            ),
            const SizedBox(height: C.s10),
            FilledButton.icon(
              onPressed: _ingesting ? null : _draftWithAi,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: _ingesting
                  ? const PulsingDots(color: Colors.white)
                  : const Text('Draft subtopics with AI'),
            ),

            if (_drafts.isNotEmpty) ...[
              const SizedBox(height: C.s24),
              Text('Review drafted lessons (${_acceptedIds.length} selected)',
                  style: context.text.sectionTitle),
              const SizedBox(height: C.s10),
              for (final d in _drafts)
                Padding(
                  padding: const EdgeInsets.only(bottom: C.s10),
                  child: LeafCard(
                    tone: _acceptedIds.contains(d['id']) ? Tone.blue : Tone.plain,
                    radius: C.rMd,
                    padding: const EdgeInsets.all(C.s12),
                    border: Border.all(color: scheme.outlineVariant),
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _acceptedIds.contains(d['id']),
                      onChanged: (v) {
                        setState(() {
                          final id = d['id'] as String;
                          if (v == true) {
                            _acceptedIds.add(id);
                          } else {
                            _acceptedIds.remove(id);
                          }
                        });
                      },
                      title: Text(d['title'] as String? ?? 'Lesson', style: context.text.cardTitle),
                      subtitle: Text(
                        (d['body'] as Map?)?['summary'] as String? ?? '',
                        style: context.text.bodySmallMuted,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: C.s12),
              FilledButton(
                onPressed: (_acceptedIds.isEmpty || _publishing) ? null : _publish,
                child: _publishing
                    ? const PulsingDots(color: Colors.white)
                    : Text('Publish ${_acceptedIds.length} accepted lesson(s)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.num, required this.label, required this.active});
  final String num;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 11,
          backgroundColor: active ? scheme.primary : scheme.surfaceContainerHighest,
          child: Text(
            num,
            style: C.labelSm.copyWith(
              fontSize: 10.5,
              color: active ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: C.labelSm.copyWith(
            color: active ? scheme.onSurface : scheme.onSurfaceVariant,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
