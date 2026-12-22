import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/connectivity_service.dart';
import '../services/performance_profile.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'legal_screen.dart';
import 'school_pricing_screen.dart';

/// Production Settings screen — zero mock role switchers, zero demo sliders,
/// zero recruitment disclaimers.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _openLegal(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LegalScreen(initialSectionId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final conn = context.watch<ConnectivityService>();
    final perf = context.watch<PerformanceProfile>();
    final scheme = Theme.of(context).colorScheme;
    final email = SupabaseService.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(C.s16, C.s12, C.s16, C.s32),
        children: [
          LeafCard(
            tone: Tone.plain,
            radius: C.rLg,
            padding: const EdgeInsets.all(C.s14),
            border: Border.all(color: scheme.outlineVariant),
            child: Row(
              children: [
                Avatar(name: state.user.name, size: 44, seed: state.user.id.hashCode),
                const SizedBox(width: C.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.user.name, style: context.text.cardTitle),
                      if (email.isNotEmpty)
                        Text(email, style: context.text.caption),
                    ],
                  ),
                ),
                Pill(text: state.role.label, tone: Tone.blue, dense: true),
              ],
            ),
          ),

          const SizedBox(height: C.s16),
          Text('PREFERENCES', style: context.text.eyebrow),
          const SizedBox(height: C.s8),
          LeafCard(
            tone: Tone.plain,
            radius: C.rLg,
            padding: EdgeInsets.zero,
            border: Border.all(color: scheme.outlineVariant),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Dark Mode'),
                  value: state.isDark,
                  onChanged: state.setDark,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Low-Data Mode'),
                  subtitle: const Text('Save mobile data on slow connections'),
                  value: conn.userLowData,
                  onChanged: conn.setUserLowData,
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Low-End Device Mode'),
                  subtitle: const Text('Lighter graphics for 3D labs & lists'),
                  value: perf.isLowEnd,
                  onChanged: perf.setLowEnd,
                ),
              ],
            ),
          ),

          const SizedBox(height: C.s16),
          Text('SCHOOLS & LEGAL', style: context.text.eyebrow),
          const SizedBox(height: C.s8),
          LeafCard(
            tone: Tone.plain,
            radius: C.rLg,
            padding: EdgeInsets.zero,
            border: Border.all(color: scheme.outlineVariant),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.apartment_rounded),
                  title: const Text('School Plans & Pricing'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SchoolPricingScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openLegal(context, 'terms'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openLegal(context, 'privacy'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('Child Data Protection'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openLegal(context, 'child'),
                ),
              ],
            ),
          ),

          const SizedBox(height: C.s24),
          OutlinedButton.icon(
            onPressed: () => state.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
