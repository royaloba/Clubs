import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';

/// Role-specific onboarding after authentication:
///  - Student: age (NDPA under-18 check), interests, optional school code.
///  - Teacher: qualification & TRCN/credential verification (strict admin review).
///  - Parent: link child immediately via 6-character student code.
class RoleSetupScreen extends StatefulWidget {
  const RoleSetupScreen({super.key});

  @override
  State<RoleSetupScreen> createState() => _RoleSetupScreenState();
}

class _RoleSetupScreenState extends State<RoleSetupScreen> {
  UserRole _role = UserRole.student;
  int _step = 0; // 0 = pick role, 1 = role-specific form
  bool _submitting = false;
  String? _error;

  // Shared
  late final TextEditingController _nameCtrl;

  // Student
  int _age = 14;
  final Set<String> _interests = {'Science'};
  final _schoolCodeCtrl = TextEditingController();

  // Teacher qualification
  final _institutionCtrl = TextEditingController();
  String _qualification = 'B.Ed';
  final _trcnCtrl = TextEditingController();
  int _yearsExperience = 2;
  final Set<String> _subjects = {'PHY'};
  final _headlineCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  Uint8List? _credBytes;
  String? _credFileName;

  // Parent
  final _childCodeCtrl = TextEditingController();

  static const _interestChoices = <String>[
    'Science',
    'Engineering',
    'Tech',
    'Creative',
    'Math',
  ];

  static const _qualifications = <String>[
    'B.Ed',
    'B.Sc / B.Eng + PGDE',
    'NCE',
    'M.Ed / M.Sc',
    'Ph.D',
    'Industry Specialist',
  ];

  static const _subjectsCatalog = <String, String>{
    'MTH': 'Mathematics',
    'PHY': 'Physics',
    'CHM': 'Chemistry',
    'BIO': 'Biology',
    'ENG': 'English',
    'DGT': 'Digital Tech',
    'CHS': 'Civic & Heritage',
    'TRD-SPV': 'Solar PV',
    'TRD-CHR': 'Hardware Repairs',
  };

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _nameCtrl = TextEditingController(
      text: state.user.name == 'Clubes Member' ? '' : state.user.name,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _schoolCodeCtrl.dispose();
    _institutionCtrl.dispose();
    _trcnCtrl.dispose();
    _headlineCtrl.dispose();
    _bioCtrl.dispose();
    _childCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCredential() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final f = result.files.first;
        if (f.bytes != null) {
          setState(() {
            _credBytes = f.bytes;
            _credFileName = f.name;
          });
        }
      }
    } catch (_) {
      setState(() => _error = 'Could not pick file. You can continue without it.');
    }
  }

  Future<void> _complete() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Please enter your full name.');
      return;
    }

    if (_role == UserRole.mentor) {
      if (_institutionCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Enter your school or institution name.');
        return;
      }
      if (_trcnCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Enter your TRCN number or teaching credential ID.');
        return;
      }
      if (_subjects.isEmpty) {
        setState(() => _error = 'Select at least one subject you teach.');
        return;
      }
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      String? credPath;
      if (_role == UserRole.mentor && _credBytes != null && _credFileName != null) {
        final ext = _credFileName!.toLowerCase();
        final mime = ext.endsWith('.pdf')
            ? 'application/pdf'
            : ext.endsWith('.png')
                ? 'image/png'
                : 'image/jpeg';
        credPath = await SupabaseService.uploadTeacherCredential(
          bytes: _credBytes!,
          fileName: _credFileName!,
          contentType: mime,
        );
      }

      await SupabaseService.completeOnboarding(
        displayName: name,
        role: _role,
        age: _role == UserRole.student ? _age : 25,
        interests: _interests.toList(),
        schoolCode: _schoolCodeCtrl.text.trim().isEmpty
            ? null
            : _schoolCodeCtrl.text.trim().toUpperCase(),
        headline: _role == UserRole.mentor
            ? (_headlineCtrl.text.trim().isEmpty
                ? '$_qualification · ${_institutionCtrl.text.trim()}'
                : _headlineCtrl.text.trim())
            : null,
        bio: _role == UserRole.mentor ? _bioCtrl.text.trim() : null,
        institution: _role == UserRole.mentor ? _institutionCtrl.text.trim() : null,
        qualification: _role == UserRole.mentor ? _qualification : null,
        trcnId: _role == UserRole.mentor ? _trcnCtrl.text.trim() : null,
        yearsExperience: _yearsExperience,
        subjects: _subjects.toList(),
        credentialPath: credPath,
      );

      // If parent entered a child link code, link right away
      if (_role == UserRole.parent && _childCodeCtrl.text.trim().length >= 4) {
        try {
          await SupabaseService.linkChildByCode(_childCodeCtrl.text.trim());
        } catch (e) {
          // Non-fatal: parent can still enter the code on Parent Home
          debugPrint('Initial child link note: $e');
        }
      }

      if (mounted) {
        await context.read<AppState>().syncFromSupabase();
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: _step == 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _submitting ? null : () => setState(() => _step = 0),
              )
            : null,
        title: const Row(
          children: [
            ClubesLogo(size: 26),
            SizedBox(width: C.s8),
            Text('Complete Setup'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _submitting
                ? null
                : () => context.read<AppState>().signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(C.s20, C.s12, C.s20, C.s32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    LeafCard(
                      tone: Tone.pink,
                      radius: C.rMd,
                      padding: const EdgeInsets.all(C.s12),
                      child: Text(
                        _error!,
                        style: context.text.bodySmall
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: C.s14),
                  ],
                  if (_step == 0) _buildRolePicker(scheme) else _buildRoleForm(scheme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRolePicker(ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Who are you joining as?', style: C.h1(26).copyWith(color: scheme.onSurface)),
        const SizedBox(height: C.s16),
        _RoleOptionCard(
          title: 'Student',
          subtitle: 'Join clubs, learn with Lucy, build in Imagine, take real-time Assess.',
          icon: Icons.school_rounded,
          tone: Tone.blue,
          selected: _role == UserRole.student,
          onTap: () => setState(() => _role = UserRole.student),
        ),
        const SizedBox(height: C.s12),
        _RoleOptionCard(
          title: 'Teacher / Mentor',
          subtitle: 'Verify your teaching credentials, create clubs, ingest notes, mark work.',
          icon: Icons.workspace_premium_rounded,
          tone: Tone.mint,
          selected: _role == UserRole.mentor,
          onTap: () => setState(() => _role = UserRole.mentor),
        ),
        const SizedBox(height: C.s12),
        _RoleOptionCard(
          title: 'Parent / Guardian',
          subtitle: 'Link your child, monitor progress & marks, manage NDPA chat consent.',
          icon: Icons.family_restroom_rounded,
          tone: Tone.sun,
          selected: _role == UserRole.parent,
          onTap: () => setState(() => _role = UserRole.parent),
        ),
        const SizedBox(height: C.s24),
        FilledButton(
          onPressed: () => setState(() {
            _step = 1;
            _error = null;
          }),
          child: const Text('Continue'),
        ),
      ],
    );
  }

  Widget _buildRoleForm(ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          switch (_role) {
            UserRole.student => 'Student details',
            UserRole.mentor => 'Teacher qualification',
            UserRole.parent => 'Parent & child link',
          },
          style: C.h1(24).copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: C.s16),
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Full name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: C.s16),

        if (_role == UserRole.student) ...[
          Row(
            children: [
              Text('Age: $_age', style: context.text.cardTitle),
              const Spacer(),
              Pill(
                text: _age < 18 ? 'Parent approval for chat' : '18+ Adult',
                tone: _age < 18 ? Tone.sun : Tone.mint,
                dense: true,
              ),
            ],
          ),
          Slider(
            value: _age.toDouble(),
            min: 7,
            max: 24,
            divisions: 17,
            label: '$_age',
            onChanged: (v) => setState(() => _age = v.round()),
          ),
          const SizedBox(height: C.s12),
          Text('Interests', style: context.text.cardTitle),
          const SizedBox(height: C.s8),
          Wrap(
            spacing: C.s8,
            runSpacing: C.s8,
            children: _interestChoices.map((c) {
              final on = _interests.contains(c);
              return FilterChip(
                label: Text(c),
                selected: on,
                onSelected: (_) => setState(() {
                  if (on) {
                    _interests.remove(c);
                  } else {
                    _interests.add(c);
                  }
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: C.s16),
          TextField(
            controller: _schoolCodeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'School code (optional)',
              prefixIcon: Icon(Icons.apartment_rounded),
            ),
          ),
        ],

        if (_role == UserRole.mentor) ...[
          LeafCard(
            tone: Tone.sun,
            radius: C.rMd,
            padding: const EdgeInsets.all(C.s12),
            child: Text(
              'Teachers undergo qualification review before publishing clubs. '
              'Submit your credentials accurately for admin verification.',
              style: context.text.bodySmall,
            ),
          ),
          const SizedBox(height: C.s14),
          TextField(
            controller: _institutionCtrl,
            decoration: const InputDecoration(
              hintText: 'School or institution name',
              prefixIcon: Icon(Icons.school_outlined),
            ),
          ),
          const SizedBox(height: C.s12),
          DropdownButtonFormField<String>(
            initialValue: _qualification,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.workspace_premium_outlined),
            ),
            items: _qualifications
                .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _qualification = v);
            },
          ),
          const SizedBox(height: C.s12),
          TextField(
            controller: _trcnCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'TRCN registration or Staff Credential ID',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: C.s12),
          Row(
            children: [
              Text('Teaching experience: $_yearsExperience yrs',
                  style: context.text.bodySmall),
              const Spacer(),
              IconButton(
                onPressed: _yearsExperience > 0
                    ? () => setState(() => _yearsExperience--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              IconButton(
                onPressed: () => setState(() => _yearsExperience++),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: C.s8),
          Text('Subjects Taught', style: context.text.cardTitle),
          const SizedBox(height: C.s8),
          Wrap(
            spacing: C.s8,
            runSpacing: C.s8,
            children: _subjectsCatalog.entries.map((e) {
              final on = _subjects.contains(e.key);
              return FilterChip(
                label: Text('${e.key} · ${e.value}'),
                selected: on,
                onSelected: (_) => setState(() {
                  if (on) {
                    _subjects.remove(e.key);
                  } else {
                    _subjects.add(e.key);
                  }
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: C.s12),
          TextField(
            controller: _headlineCtrl,
            decoration: const InputDecoration(
              hintText: 'Short headline (e.g. SS2 Physics Teacher)',
            ),
          ),
          const SizedBox(height: C.s12),
          OutlinedButton.icon(
            onPressed: _pickCredential,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(
              _credFileName ?? 'Upload TRCN / Staff ID (PDF or photo)',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],

        if (_role == UserRole.parent) ...[
          TextField(
            controller: _childCodeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: "Child's 6-character link code (optional now)",
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
          const SizedBox(height: C.s8),
          Text(
            'Your child can find their 6-character code in their Profile tab. '
            'You can link one or more children anytime.',
            style: context.text.bodySmallMuted,
          ),
        ],

        const SizedBox(height: C.s24),
        FilledButton(
          onPressed: _submitting ? null : _complete,
          child: _submitting
              ? const PulsingDots(color: Colors.white)
              : Text(
                  _role == UserRole.mentor
                      ? 'Submit for verification'
                      : 'Finish setup',
                ),
        ),
      ],
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Tone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LeafCard(
      tone: selected ? tone : Tone.plain,
      radius: C.rLg,
      onTap: onTap,
      border: Border.all(
        color: selected ? scheme.primary : scheme.outlineVariant,
        width: selected ? 2 : 1,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.primary),
          ),
          const SizedBox(width: C.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.cardTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: context.text.bodySmallMuted),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ],
      ),
    );
  }
}
