import 'package:flutter/material.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../data/portals.dart';
import '../models/tone.dart';

/// Legal policies: Terms of Service, Privacy Policy, and Child Data Protection.
/// Recruitment & Assessment Disclaimers removed per product requirements.
class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key, this.initialSectionId});

  final String? initialSectionId;

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    final sections = PortalData.legalSections;
    var initial = 0;
    if (widget.initialSectionId != null) {
      final idx = sections.indexWhere((s) => s.id == widget.initialSectionId);
      if (idx >= 0) initial = idx;
    }
    _tabs = TabController(
      length: sections.length,
      vsync: this,
      initialIndex: initial,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sections = PortalData.legalSections;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety & Legal'),
        bottom: TabBar(
          controller: _tabs,
          tabs: sections
              .map((s) => Tab(
                    text: switch (s.id) {
                      'terms' => 'Terms',
                      'privacy' => 'Privacy',
                      'child' => 'Child data',
                      _ => s.title,
                    },
                  ))
              .toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: sections.map((section) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(C.s16, C.s16, C.s16, C.s32),
            itemCount: section.paragraphs.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: C.s10),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text(section.title, style: context.text.sectionTitle);
              }
              return LeafCard(
                tone: Tone.plain,
                radius: C.rMd,
                padding: const EdgeInsets.all(C.s14),
                border: Border.all(color: scheme.outlineVariant),
                child: Text(section.paragraphs[i - 1], style: context.text.body),
              );
            },
          );
        }).toList(),
      ),
    );
  }
}
