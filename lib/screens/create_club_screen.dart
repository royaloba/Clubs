import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'club_workspace_screen.dart';

/// Multi-step club creation procedure for verified teachers.
///
/// Enforces strict admin qualification approval (`mentor_verified = true`),
/// collects club metadata, subject area, demo pricing, and starter
/// subtopics, then calls `public.create_club` RPC and optionally generates
/// cover art via `ai-illustrate`.
class CreateClubScreen extends StatefulWidget {
  const CreateClubScreen({super.key});

  @override
  State<CreateClubScreen> createState() => _CreateClubScreenState();
}

class _CreateClubScreenState extends State<CreateClubScreen> {
  final _titleCtrl = TextEditingController();
  final _focusCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '3500');
  final _subtopicCtrl = TextEditingController();

  String _category = 'Science';
  String? _subjectCode = 'PHY';
  Tone _tone = Tone.blue;
  int _weeks = 8;
  final int _weeklyMinutes = 60;
  int _maxMembers = 40;
  bool _isPaid = false;
  bool _generateCover = true;
  final List<String> _subtopics = ['Introduction & Core Concepts'];

  bool _busy = false;
  String? _error;

  static const _categories = ['Science', 'Engineering', 'Tech', 'Math', 'Creative'];
  static const _subjects = <String, String>{
    'PHY': 'Physics',
    'MTH': 'Mathematics',
    'CHM': 'Chemistry',
    'BIO': 'Biology',
    'CS': 'Computer Science',
    'ROB': 'Robotics & Engineering',
    'AI': 'AI & Data',
    'ART': 'Design & Creative',
    'ENG': 'Writing & Literature',
  };

  @override
  void dispose() {
    _titleCtrl.dispose();
    _focusCtrl.dispose();
    _priceCtrl.dispose();
    _subtopicCtrl.dispose();
    super.dispose();
  }

  void _addSubtopic() {
    final text = _subtopicCtrl.text.trim();
    if (text.isEmpty) return;
    if (!_subtopics.contains(text)) {
      setState(() => _subtopics.add(text));
    }
    _subtopicCtrl.clear();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final focus = _focusCtrl.text.trim();
    if (title.length < 3) {
      setState(() => _error = 'Enter a club title (at least 3 characters).');
      return;
    }
    if (focus.length < 10) {
      setState(() => _error = 'Describe what students will learn in this club.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final price = _isPaid ? (int.tryParse(_priceCtrl.text.trim()) ?? 0) : 0;
      final created = await SupabaseService.createClub(
        title: title,
        focus: focus,
        category: _category,
        subjectCode: _subjectCode,
        tone: _tone.name,
        weeks: _weeks,
        weeklyMinutes: _weeklyMinutes,
        maxMembers: _maxMembers,
        isPaid: _isPaid && price > 0,
        priceNaira: price,
        tags: [
          _category,
          ?_subjectCode,
        ],
        subtopics: _subtopics,
      );

      final clubId = created['id'] as String;
      if (_generateCover) {
        try {
          await SupabaseService.generateClubCover(
            clubId: clubId,
            title: title,
            focus: focus,
          );
        } catch (_) {
          // Non-fatal: club still opens cleanly with procedural cover
        }
      }

      if (!mounted) return;
      final state = context.read<AppState>();
      await state.refreshClubs();
      await state.hydrateClub(clubId);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ClubWorkspaceScreen(clubId: clubId),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create a Club')),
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

            Text('Club details', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(hintText: 'Club title (e.g. Applied Physics Lab)'),
            ),
            const SizedBox(height: C.s10),
            TextField(
              controller: _focusCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'One-sentence learning goal'),
            ),
            const SizedBox(height: C.s14),

            Text('Category', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            Wrap(
              spacing: C.s8,
              runSpacing: C.s6,
              children: _categories.map((c) {
                return ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _category = c),
                );
              }).toList(),
            ),
            const SizedBox(height: C.s14),

            Text('Subject', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            DropdownButtonFormField<String?>(
              initialValue: _subjectCode,
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('General / Cross-subject')),
                ..._subjects.entries.map(
                  (e) => DropdownMenuItem<String?>(
                    value: e.key,
                    child: Text('${e.key} · ${e.value}'),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _subjectCode = v),
            ),
            const SizedBox(height: C.s14),

            Text('Color tone', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            Wrap(
              spacing: C.s8,
              children: [Tone.blue, Tone.mint, Tone.pink, Tone.sun].map((t) {
                return ChoiceChip(
                  label: Text(t.name.toUpperCase()),
                  selected: _tone == t,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _tone = t),
                );
              }).toList(),
            ),
            const SizedBox(height: C.s14),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Weeks: $_weeks', style: context.text.bodySmall),
                      Slider(
                        value: _weeks.toDouble(),
                        min: 2,
                        max: 14,
                        divisions: 12,
                        onChanged: (v) => setState(() => _weeks = v.round()),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Max students: $_maxMembers', style: context.text.bodySmall),
                      Slider(
                        value: _maxMembers.toDouble(),
                        min: 10,
                        max: 120,
                        divisions: 11,
                        onChanged: (v) => setState(() => _maxMembers = v.round()),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Paid club (Demo checkout)'),
              value: _isPaid,
              onChanged: (v) => setState(() => _isPaid = v),
            ),
            if (_isPaid) ...[
              TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Price per term in Naira (e.g. 3500)',
                  prefixText: '₦ ',
                ),
              ),
              const SizedBox(height: C.s12),
            ],

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Generate AI cover art'),
              value: _generateCover,
              onChanged: (v) => setState(() => _generateCover = v),
            ),

            const SizedBox(height: C.s12),
            Text('Starter subtopics (for Path, Imagine & Assess)', style: context.text.cardTitle),
            const SizedBox(height: C.s8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtopicCtrl,
                    onSubmitted: (_) => _addSubtopic(),
                    decoration: const InputDecoration(hintText: 'Add a subtopic...'),
                  ),
                ),
                const SizedBox(width: C.s8),
                IconButton.filled(
                  onPressed: _addSubtopic,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: C.s8),
            Wrap(
              spacing: C.s8,
              runSpacing: C.s6,
              children: _subtopics.map((s) {
                return InputChip(
                  label: Text(s),
                  onDeleted: _subtopics.length > 1
                      ? () => setState(() => _subtopics.remove(s))
                      : null,
                );
              }).toList(),
            ),

            const SizedBox(height: C.s24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const PulsingDots(color: Colors.white)
                  : const Text('Create & publish club'),
            ),
          ],
        ),
      ),
    );
  }
}
