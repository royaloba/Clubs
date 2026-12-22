import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../data/club_covers.dart';
import '../models/tone.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';

/// Production authentication screen:
/// - In-app Google Sign-In (same-tab PKCE on Web, in-app Custom Tab on Android)
/// - Email + Password Sign Up / Sign In / Password Reset
/// - Built-in Email Verification (6-digit OTP code + Resend Email + Link Check)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = true;
  bool _awaitingVerify = false;
  bool _showOAuthCodeHelper = false;
  bool _busy = false;
  bool _obscure = true;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  String? _error;
  String? _notice;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _oauthCodeCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    _oauthCodeCtrl.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        t.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  String _friendlyAuthError(AuthException e) {
    final msg = e.message;
    final lower = msg.toLowerCase();
    if (lower.contains('already exists') || lower.contains('already been registered')) {
      return 'An account with this email already exists. Tap Sign In below, or use Continue with Google.';
    }
    if (lower.contains('rate limit') || lower.contains('over_email_send_rate_limit')) {
      return 'Too many requests right now. Wait a moment and try again.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Your email is not confirmed yet. Enter the 6-digit code from your inbox or tap Resend email.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password. If you first signed up with Google, use Continue with Google.';
    }
    return msg;
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (_isSignUp) {
        final res = await SupabaseService.signUpWithEmail(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          displayName: _nameCtrl.text.trim(),
        );
        if (res.session == null) {
          setState(() {
            _awaitingVerify = true;
            _notice =
                'Verification sent to ${_emailCtrl.text.trim()}. Enter the 6-digit code from your email or click the confirmation link.';
          });
          _startResendCooldown();
        } else if (mounted) {
          await context.read<AppState>().syncFromSupabase();
        }
      } else {
        await SupabaseService.signInWithEmail(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
        if (mounted) {
          await context.read<AppState>().syncFromSupabase();
        }
      }
    } on AuthException catch (e) {
      final unconfirmed = e.message.toLowerCase().contains('email not confirmed');
      final alreadyExists = e.message.toLowerCase().contains('already exists');
      setState(() {
        _error = _friendlyAuthError(e);
        if (unconfirmed) _awaitingVerify = true;
        if (alreadyExists) _isSignUp = false;
      });
    } on FunctionException catch (e) {
      final details = e.details;
      final serverMsg = details is Map && details['error'] != null
          ? details['error'].toString()
          : (e.reasonPhrase ?? 'Could not create account.');
      final alreadyExists = serverMsg.toLowerCase().contains('already exists');
      setState(() {
        _error = serverMsg;
        if (alreadyExists) _isSignUp = false;
      });
    } catch (_) {
      setState(() => _error = 'Could not connect. Check your internet and retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit code from your verification email.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await SupabaseService.verifyEmailOtp(
        email: _emailCtrl.text.trim(),
        token: code,
      );
      if (mounted) {
        await context.read<AppState>().syncFromSupabase();
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error = 'Verification failed. Check the code and retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendEmail() async {
    if (_resendCooldown > 0) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await SupabaseService.resendConfirmationEmail(_emailCtrl.text.trim());
      setState(() {
        _notice = 'Fresh verification email sent to ${_emailCtrl.text.trim()}. Check spam/junk too.';
      });
      _startResendCooldown();
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error = 'Could not resend email right now.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInAfterLinkConfirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SupabaseService.signInWithEmail(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      if (mounted) {
        await context.read<AppState>().syncFromSupabase();
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error = 'Could not connect. Check your internet and retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInGoogle() async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final launched = await SupabaseService.signInWithGoogle();
      if (!launched && mounted) {
        setState(() => _error = 'Could not open Google sign-in. Try email sign-in below.');
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error =
          'Google sign-in could not launch. Ensure Google Auth and Redirect URLs are configured in Supabase.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exchangePastedOAuthCode() async {
    final raw = _oauthCodeCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Paste the redirect URL (containing ?code=...) or the code itself.');
      return;
    }
    String code = raw;
    final parsed = Uri.tryParse(raw);
    if (parsed != null && parsed.queryParameters.containsKey('code')) {
      code = parsed.queryParameters['code']!.trim();
    } else if (raw.contains('code=')) {
      code = raw.split('code=').last.split('&').first.trim();
    }
    if (code.isEmpty) {
      setState(() => _error = 'No ?code=... found in that link.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await SupabaseService.client.auth.exchangeCodeForSession(code);
      if (mounted) {
        await context.read<AppState>().syncFromSupabase();
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error = 'Could not complete Google Sign-In with that code. Try signing in with Google again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter your email address first to reset your password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SupabaseService.resetPassword(email);
      setState(() => _notice = 'Password reset link sent to $email.');
    } on AuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<AppState>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(C.s24, C.s24, C.s24, C.s32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const ClubesLogo(size: 36),
                        const SizedBox(width: C.s10),
                        Expanded(
                          child: Text(
                            'Clubes',
                            style: context.text.screenTitle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: state.isDark ? 'Light mode' : 'Dark mode',
                          onPressed: state.toggleTheme,
                          icon: Icon(
                            state.isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: C.s16),

                    // Bespoke 3D editorial header artwork (0 ms offline load)
                    Container(
                      height: 132,
                      decoration: BoxDecoration(
                        borderRadius: C.leaf(C.rLg),
                        border: Border.all(
                          color: scheme.outlineVariant,
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: C.leaf(C.rLg - 1),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              ClubCovers.authHero,
                              cacheWidth: 720,
                              filterQuality: FilterQuality.medium,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: C.darkCard,
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    const Color(0xFF090A16).withValues(alpha: 0.45),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: C.s20),

                    if (_awaitingVerify) ...[
                      _buildVerifyEmailView(context, scheme),
                    ] else ...[
                      Text(
                        _isSignUp ? 'Create your account' : 'Welcome back',
                        style: C.h1(28).copyWith(color: scheme.onSurface),
                      ),
                      const SizedBox(height: C.s6),
                      Text(
                        _isSignUp
                            ? 'For students, qualified teachers, and parents.'
                            : 'Sign in to continue to your clubs.',
                        style: context.text.bodyMuted,
                      ),
                      const SizedBox(height: C.s20),

                      // Google Sign-In
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _signInGoogle,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                        label: const Text('Continue with Google'),
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(
                                    () => _showOAuthCodeHelper = !_showOAuthCodeHelper,
                                  ),
                          child: Text(
                            _showOAuthCodeHelper
                                ? 'Hide Google redirect helper'
                                : 'Redirected to localhost? Finish Google sign-in',
                            style: context.text.caption.copyWith(color: scheme.primary),
                          ),
                        ),
                      ),
                      if (_showOAuthCodeHelper) ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _oauthCodeCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Paste localhost:3000/?code=... link',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: C.s8),
                            FilledButton(
                              onPressed: _busy ? null : _exchangePastedOAuthCode,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding: const EdgeInsets.symmetric(horizontal: C.s14),
                              ),
                              child: const Text('Finish'),
                            ),
                          ],
                        ),
                        const SizedBox(height: C.s12),
                      ],

                      const SizedBox(height: C.s20),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: C.s12),
                            child: Text('or with email', style: context.text.caption),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: C.s20),

                      if (_error != null) ...[
                        _AlertBanner(text: _error!, tone: Tone.pink),
                        const SizedBox(height: C.s14),
                      ],
                      if (_notice != null) ...[
                        _AlertBanner(text: _notice!, tone: Tone.mint),
                        const SizedBox(height: C.s14),
                      ],

                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter your full name'
                              : null,
                        ),
                        const SizedBox(height: C.s12),
                      ],

                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Enter a valid email'
                            : null,
                      ),
                      const SizedBox(height: C.s12),

                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitEmail(),
                        decoration: InputDecoration(
                          hintText: 'Password (min 6 characters)',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Password must be at least 6 characters'
                            : null,
                      ),

                      if (!_isSignUp)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _busy ? null : _forgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                        )
                      else
                        const SizedBox(height: C.s16),

                      FilledButton(
                        onPressed: _busy ? null : _submitEmail,
                        child: _busy
                            ? const PulsingDots(color: Colors.white)
                            : Text(_isSignUp ? 'Create account' : 'Sign in'),
                      ),

                      const SizedBox(height: C.s16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _isSignUp
                                ? 'Already have an account?'
                                : 'New to Clubes?',
                            style: context.text.bodySmallMuted,
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                      _isSignUp = !_isSignUp;
                                      _error = null;
                                      _notice = null;
                                    }),
                            child: Text(_isSignUp ? 'Sign in' : 'Sign up'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerifyEmailView(BuildContext context, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Verify your email',
          style: C.h1(28).copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: C.s6),
        Text(
          'We sent a verification email to ${_emailCtrl.text.trim()}. Enter the 6-digit code below or click the link in your inbox.',
          style: context.text.bodyMuted,
        ),
        const SizedBox(height: C.s20),
        if (_error != null) ...[
          _AlertBanner(text: _error!, tone: Tone.pink),
          const SizedBox(height: C.s12),
        ],
        if (_notice != null) ...[
          _AlertBanner(text: _notice!, tone: Tone.mint),
          const SizedBox(height: C.s12),
        ],
        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 8,
          style: C.h2.copyWith(letterSpacing: 6),
          decoration: const InputDecoration(
            hintText: '6-digit code',
            counterText: '',
          ),
          onSubmitted: (_) => _verifyOtp(),
        ),
        const SizedBox(height: C.s12),
        FilledButton(
          onPressed: _busy ? null : _verifyOtp,
          child: _busy
              ? const PulsingDots(color: Colors.white)
              : const Text('Verify code'),
        ),
        const SizedBox(height: C.s10),
        OutlinedButton(
          onPressed: _busy ? null : _signInAfterLinkConfirm,
          child: const Text('I clicked the email link — Sign in'),
        ),
        const SizedBox(height: C.s10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: (_busy || _resendCooldown > 0) ? null : _resendEmail,
              child: Text(
                _resendCooldown > 0
                    ? 'Resend in ${_resendCooldown}s'
                    : 'Resend email',
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _awaitingVerify = false;
                        _isSignUp = false;
                        _error = null;
                        _notice = null;
                      }),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.text, required this.tone});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    return LeafCard(
      tone: tone,
      radius: C.rMd,
      padding: const EdgeInsets.all(C.s12),
      child: Text(
        text,
        style: context.text.bodySmall.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
