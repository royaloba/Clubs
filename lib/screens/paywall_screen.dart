import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_widgets.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import 'club_workspace_screen.dart';

/// Streamlined Paywall with real Supabase Demo Payment checkout.
///
/// Extra info, verbose benefit lists, fake bank account details, and disclaimers
/// removed per product requirements.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({
    super.key,
    required this.club,
    this.forChildId,
    this.forChildName,
  });

  final Club club;
  final String? forChildId;
  final String? forChildName;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _completeDemoPayment() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      if (SupabaseService.isInitialized && state.isAuthenticated) {
        final res = await state.completeDemoPaidJoin(
          clubId: widget.club.id,
          studentId: widget.forChildId,
          paidByParent: widget.forChildId != null || state.role == UserRole.parent,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Demo payment confirmed (${res['reference']})')),
        );
      } else {
        state.completePaidJoin(
          widget.club.id,
          reference: 'DEMO-${DateTime.now().millisecondsSinceEpoch}',
        );
      }
      if (!mounted) return;
      if (widget.forChildId != null) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ClubWorkspaceScreen(clubId: widget.club.id),
          ),
        );
      }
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
    final state = context.watch<AppState>();
    final club = widget.club;
    final forChild = widget.forChildName;

    return Scaffold(
      appBar: AppBar(title: const Text('Join Club')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(C.s20, C.s16, C.s20, C.s28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LeafCard(
                tone: club.tone,
                radius: C.rLg,
                padding: const EdgeInsets.all(C.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Pill(text: 'DEMO PAYMENT MODE', tone: Tone.sun, dense: true),
                    const SizedBox(height: C.s12),
                    Text(club.title, style: context.text.screenTitle),
                    const SizedBox(height: C.s4),
                    Text('Teacher: ${club.mentor.name}', style: context.text.bodySmallMuted),
                    const SizedBox(height: C.s16),
                    Text(
                      club.priceLabel,
                      style: C.h1(32).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (forChild != null) ...[
                      const SizedBox(height: C.s6),
                      Text('Enrolling $forChild', style: context.text.bodySmall),
                    ],
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: C.s12),
                LeafCard(
                  tone: Tone.pink,
                  radius: C.rMd,
                  padding: const EdgeInsets.all(C.s12),
                  child: Text(_error!, style: context.text.bodySmall),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: _busy ? null : _completeDemoPayment,
                child: _busy
                    ? const PulsingDots(color: Colors.white)
                    : Text(
                        forChild != null
                            ? 'Approve & Pay (Demo)'
                            : 'Complete Demo Payment',
                      ),
              ),
              if (state.role == UserRole.student &&
                  state.age < 18 &&
                  state.parentLinkCode != null) ...[
                const SizedBox(height: C.s10),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Ask your parent to sign in with code ${state.parentLinkCode} to approve.',
                              ),
                            ),
                          );
                        },
                  child: const Text('Ask a parent to pay'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
