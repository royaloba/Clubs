// The intro screens read top-to-bottom: body first, then the two actions.
// Keeping the child above the labels is intentional, so the generic widget
// ordering lint is suppressed for this file only.
// ignore_for_file: sort_child_properties_last

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_logo.dart';
import '../core/widgets/clubes_widgets.dart';
import '../core/widgets/lucy_mascot.dart';
import '../models/models.dart';
import '../models/tone.dart';
import '../state/app_state.dart';

/// The first five minutes.
///
/// The research on onboarding is consistent: the winning flows are 12–25
/// screens but only 2–4 minutes, the questions are about taste, goal and
/// confidence — never demographics — and value is shown before the paywall.
/// This is a deliberately shorter Nigerian-first version:
///
///   1. Who is setting this up?   (role door, like ClassDojo)
///   2. How old are you?          (age gate before account creation)
///   3. What could you spend a Saturday on?
///   4. What do you want to walk away with?
///   5. How much have you done?
///   6. Here is your club, and why.
///
/// The first "win" is the recommendation plus a real club the student can
/// open, not a tutorial. Under-18s get the guardian step on the last screen;
/// they can keep exploring while consent is pending, but the club chat stays
/// read-only until a grown-up says yes.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  final _guardian = TextEditingController();
  final _mentorTopic = TextEditingController();
  final _parentCode = TextEditingController();
  final _schoolCode = TextEditingController();

  int _index = 0;
  UserRole _role = UserRole.student;
  int? _age;
  final Set<String> _interests = {};
  String? _goal;
  String? _experience;
  bool _parentHere = false;
  bool _requestSent = false;
  double _winValue = 0;
  bool _winSaved = false;

  static const _ageOptions = <(String, String, int)>[
    ('10–12', 'Primary / JSS', 11),
    ('13–15', 'JSS / SS1', 14),
    ('16–17', 'SS2 / SS3', 17),
    ('18+', 'University / adult', 21),
  ];

  static const _interestOptions = <(String, String, IconData, Tone)>[
    ('Coding', 'Coding', Icons.code_rounded, Tone.mint),
    ('Robotics', 'Robotics', Icons.smart_toy_rounded, Tone.blue),
    ('Engineering', 'Engineering', Icons.rocket_launch_rounded, Tone.pink),
    ('Writing', 'Writing', Icons.edit_note_rounded, Tone.sun),
    ('Science', 'Science', Icons.science_rounded, Tone.blue),
    ('Film', 'Film', Icons.movie_rounded, Tone.pink),
    ('Music', 'Music', Icons.music_note_rounded, Tone.mint),
    ('Design', 'Design', Icons.palette_rounded, Tone.sun),
    ('Debate', 'Debate', Icons.campaign_rounded, Tone.pink),
    ('Chess', 'Chess', Icons.grid_4x4_rounded, Tone.mint),
    ('Business', 'Business', Icons.storefront_rounded, Tone.sun),
    ('Space', 'Aerospace', Icons.flight_rounded, Tone.blue),
  ];

  static const _goals = <(String, String, String, IconData, Tone)>[
    ('build', 'Something I built', 'A real thing I can show', Icons.handyman_rounded, Tone.mint),
    ('school', 'A skill for school', 'Make classwork make sense', Icons.school_rounded, Tone.blue),
    ('portfolio', 'A portfolio', 'For applications and interviews', Icons.workspace_premium_rounded, Tone.sun),
    ('people', 'People who get it', 'A club that builds together', Icons.groups_rounded, Tone.pink),
  ];

  static const _levels = <(String, String, String)>[
    ('never', 'Never tried', 'Start me at the beginning'),
    ('tutorials', 'A few tutorials', 'I know some basics'),
    ('small', "I've built small things", 'Skip the very basics'),
    ('shipped', "I've shipped something", 'Challenge me'),
  ];

  @override
  void dispose() {
    _pages.dispose();
    _guardian.dispose();
    _mentorTopic.dispose();
    _parentCode.dispose();
    _schoolCode.dispose();
    super.dispose();
  }

  bool get _isStudent => _role == UserRole.student;

  /// The number of pages in the current branch.
  ///
  /// This must not call `_screens`: each page reads the count while it is
  /// being built, and `_screens` builds the pages. That is a stack overflow,
  /// not a page count. Keep the arithmetic here instead.
  int get _pageCount {
    return _isStudent ? 8 : 3;
  }

  List<Widget> get _screens {
    final screens = <Widget>[
      _welcome(),
      _roleScreen(),
    ];
    if (_isStudent) {
      screens.addAll([
        _ageScreen(),
        _interestsScreen(),
        _goalScreen(),
        _experienceScreen(),
        _winScreen(),
        _recommendationScreen(),
      ]);
    } else {
      screens.add(_branchScreen());
    }
    return screens;
  }

  void _go(int next) {
    if (next < 0 || next >= _pageCount) return;
    HapticFeedback.selectionClick();
    setState(() => _index = next);
    _pages.animateToPage(
      next,
      duration: C.base,
      curve: C.curve,
    );
  }

  void _next() {
    if (_index == 2 && _isStudent && _age == null) return;
    if (_index == 3 && _isStudent && _interests.isEmpty) return;
    if (_index == 4 && _isStudent && _goal == null) return;
    if (_index == 5 && _isStudent && _experience == null) return;
    if (_index == _pageCount - 1) {
      _finish();
      return;
    }
    _go(_index + 1);
  }

  String get _goalLabel {
    for (final g in _goals) {
      if (g.$1 == _goal) return g.$2;
    }
    return 'something real';
  }

  Club? get _recommendation {
    final state = context.read<AppState>();
    final matches = state.clubs
        .where((c) =>
            _interests.contains(c.category) && !state.myClubIds.contains(c.id))
        .toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    if (matches.isNotEmpty) return matches.first;
    return state.discoverClubs.isEmpty ? null : state.discoverClubs.first;
  }

  void _finish({Club? rec}) {
    final state = context.read<AppState>();
    if (_role == UserRole.parent) {
      state.completeOnboarding(
        age: 35,
        interests: const {},
        goal: 'parent',
        experience: '',
      );
      state.setRole(UserRole.parent);
      return;
    }
    if (_role == UserRole.mentor) {
      state.completeOnboarding(
        age: 30,
        interests: _interests,
        goal: 'mentor',
        experience: _mentorTopic.text.trim(),
      );
      state.setRole(UserRole.mentor);
      return;
    }

    final chosen = rec ?? _recommendation;
    state.completeOnboarding(
      age: _age ?? 14,
      interests: _interests,
      goal: _goal ?? 'build',
      experience: _experience ?? 'never',
      recommendedClubId: chosen?.id,
      recommendationReason: chosen == null
          ? ''
          : 'Because you picked ${_interests.take(2).join(' and ')} '
              'and want $_goalLabel.',
      guardianApproved: _parentHere,
      guardianContact: _guardian.text.trim().isEmpty
          ? null
          : _guardian.text.trim(),
      schoolCode: _schoolCode.text.trim().isEmpty
          ? null
          : _schoolCode.text.trim(),
    );
  }

  // --------------------------------------------------------------- screens

  Widget _welcome() {
    final w = MediaQuery.sizeOf(context).width;
    return _Page(
      key: const ValueKey('welcome'),
      eyebrow: 'WELCOME TO CLUBES',
      title: 'Join a club.\nMake something real.',
      subtitle: 'Small groups. Real mentors. Verified work.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: C.s14),
              child: const LucyMascot(
                mood: LucyMood.wave,
                size: 84,
                animate: false,
              ),
            ),
          ),
          _Feature(
            icon: Icons.auto_awesome_rounded,
            tone: Tone.pink,
            title: 'AI that teaches, not answers',
            body: 'Tutor, Imagine and Assess from your mentor\'s material.',
          ),
          const SizedBox(height: C.s10),
          _Feature(
            icon: Icons.handyman_rounded,
            tone: Tone.mint,
            title: 'Build every week',
            body: 'Robots, labs, writing and projects — not passive videos.',
          ),
          const SizedBox(height: C.s10),
          _Feature(
            icon: Icons.verified_rounded,
            tone: Tone.sun,
            title: 'Mentor-verified Logbook',
            body: 'Confirmed marks only, ready to share anytime.',
          ),
          const SizedBox(height: C.s16),
          Text(
            w < 360
                ? 'Works offline. Built for a ₦80,000 phone.'
                : 'Works offline. Built for the phone in your bag.',
            style: context.text.caption,
          ),
        ],
      ),
      primaryLabel: 'Find my club',
      onPrimary: _next,
      secondaryLabel: 'I already have an account',
      onSecondary: () => _finish(),
      showBack: false,
      pageIndex: 0,
      pageCount: _pageCount,
    );
  }

  Widget _roleScreen() {
    return _Page(
      key: const ValueKey('role'),
      eyebrow: _isStudent ? 'STEP 1 OF 7' : 'STEP 1 OF 2',
      title: "Who's setting this up?",
      subtitle: 'The app changes shape for each person. Pick yours.',
      child: Column(
        children: [
          _ChoiceCard(
            icon: Icons.school_rounded,
            tone: Tone.blue,
            title: "I'm a student",
            body: 'Join clubs, learn with the AI, build a Logbook.',
            selected: _role == UserRole.student,
            onTap: () => setState(() => _role = UserRole.student),
          ),
          const SizedBox(height: C.s10),
          _ChoiceCard(
            icon: Icons.family_restroom_rounded,
            tone: Tone.pink,
            title: "I'm a parent",
            body: 'Approve your child, see their work, pay for a club.',
            selected: _role == UserRole.parent,
            onTap: () => setState(() => _role = UserRole.parent),
          ),
          const SizedBox(height: C.s10),
          _ChoiceCard(
            icon: Icons.groups_rounded,
            tone: Tone.mint,
            title: "I'm a mentor",
            body: 'Run a club, drop in material, let the AI draft the lessons.',
            selected: _role == UserRole.mentor,
            onTap: () => setState(() => _role = UserRole.mentor),
          ),
        ],
      ),
      primaryLabel: 'Continue',
      onPrimary: _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 1,
      pageCount: _pageCount,
    );
  }

  Widget _ageScreen() {
    return _Page(
      key: const ValueKey('age'),
      eyebrow: 'STEP 2 OF 7',
      title: 'How old are you?',
      subtitle:
          'Under-18s need a parent\'s OK. Age also sets how big the text is and how long a lesson runs.',
      child: Column(
        children: [
          for (var i = 0; i < _ageOptions.length; i += 2) ...[
            Row(
              children: [
                Expanded(child: _ageCard(_ageOptions[i])),
                const SizedBox(width: C.s10),
                Expanded(child: _ageCard(_ageOptions[i + 1])),
              ],
            ),
            if (i < _ageOptions.length - 2) const SizedBox(height: C.s10),
          ],
          if (_age != null && _age! <= 12) ...[
            const SizedBox(height: C.s14),
            LeafCard(
              tone: Tone.sun,
              radius: C.rMd,
              padding: const EdgeInsets.all(C.s12),
              child: Row(
                children: [
                  const LucyMascot(
                    mood: LucyMood.cheer,
                    size: 40,
                    animate: false,
                  ),
                  const SizedBox(width: C.s10),
                  Expanded(
                    child: Text(
                      'Kids Mode activates automatically: bigger buttons, read-aloud voice, and parent-locked settings.',
                      style: context.text.bodySmallMuted.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: C.s14),
          Row(
            children: [
              const Icon(Icons.shield_outlined, size: 15, color: C.mint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Your age is private. Mentors only see your club and your work.',
                  style: context.text.caption,
                ),
              ),
            ],
          ),
        ],
      ),
      primaryLabel: 'Continue',
      onPrimary: _age == null ? null : _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 2,
      pageCount: _pageCount,
    );
  }

  Widget _ageCard((String, String, int) option) {
    final on = _age == option.$3;
    return _ChoiceCard(
      icon: option.$3 <= 12 ? Icons.child_care_rounded : Icons.person_rounded,
      tone: option.$3 <= 12 ? Tone.sun : Tone.blue,
      title: option.$1,
      body: option.$2,
      selected: on,
      compact: true,
      onTap: () => setState(() => _age = option.$3),
    );
  }

  Widget _interestsScreen() {
    return _Page(
      key: const ValueKey('interests'),
      eyebrow: 'STEP 3 OF 7',
      title: 'What could you spend a whole Saturday on?',
      subtitle: 'Pick at least one. We use this to find your first club.',
      child: Wrap(
        spacing: C.s8,
        runSpacing: C.s8,
        children: [
          for (final i in _interestOptions)
            _InterestPill(
              label: i.$1,
              icon: i.$3,
              tone: i.$4,
              selected: _interests.contains(i.$2),
              onTap: () {
                setState(() {
                  _interests.contains(i.$2)
                      ? _interests.remove(i.$2)
                      : _interests.add(i.$2);
                });
              },
            ),
        ],
      ),
      primaryLabel: _interests.isEmpty ? 'Pick one to continue' : 'Continue',
      onPrimary: _interests.isEmpty ? null : _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 3,
      pageCount: _pageCount,
    );
  }

  Widget _goalScreen() {
    return _Page(
      key: const ValueKey('goal'),
      eyebrow: 'STEP 4 OF 7',
      title: 'What do you want to walk away with?',
      subtitle: 'One answer. It changes what we put in front of you.',
      child: Column(
        children: [
          for (final g in _goals) ...[
            _ChoiceCard(
              icon: g.$4,
              tone: g.$5,
              title: g.$2,
              body: g.$3,
              selected: _goal == g.$1,
              onTap: () => setState(() => _goal = g.$1),
            ),
            const SizedBox(height: C.s10),
          ],
        ],
      ),
      primaryLabel: 'Continue',
      onPrimary: _goal == null ? null : _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 4,
      pageCount: _pageCount,
    );
  }

  Widget _experienceScreen() {
    return _Page(
      key: const ValueKey('experience'),
      eyebrow: 'STEP 5 OF 7',
      title: 'How much have you done?',
      subtitle:
          'This picks your starting point, not your level. You can move faster later.',
      child: Column(
        children: [
          for (final l in _levels) ...[
            _ChoiceCard(
              icon: switch (l.$1) {
                'never' => Icons.spa_rounded,
                'tutorials' => Icons.play_lesson_rounded,
                'small' => Icons.construction_rounded,
                _ => Icons.rocket_launch_rounded,
              },
              tone: switch (l.$1) {
                'never' => Tone.sun,
                'tutorials' => Tone.blue,
                'small' => Tone.mint,
                _ => Tone.pink,
              },
              title: l.$2,
              body: l.$3,
              selected: _experience == l.$1,
              onTap: () => setState(() => _experience = l.$1),
            ),
            const SizedBox(height: C.s10),
          ],
        ],
      ),
      primaryLabel: 'Try a 60-second win',
      onPrimary: _experience == null ? null : _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 5,
      pageCount: _pageCount,
    );
  }

  /// The first win. It is deliberately small, real and finishable in under a
  /// minute: a student should leave onboarding with something in the Logbook,
  /// not a promise.
  Widget _winScreen() {
    final done = _winValue >= 0.8;
    return _Page(
      key: const ValueKey('win'),
      eyebrow: 'STEP 6 OF 7 · YOUR FIRST WIN',
      title: 'Make the robot move.',
      subtitle:
          'One slider, about 60 seconds. This is the kind of thing you will '
          'build in a club.',
      child: Column(
        children: [
          LeafCard(
            tone: Tone.mint,
            radius: C.rLg,
            soft: 2,
            padding: const EdgeInsets.all(C.s16),
            child: Column(
              children: [
                SizedBox(
                  height: 104,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final travel = constraints.maxWidth - 72;
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Positioned(
                            left: 24,
                            right: 24,
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: C.mint,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12 + travel * _winValue,
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: const BoxDecoration(
                                color: C.mint,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.smart_toy_rounded,
                                  color: C.ink, size: 24),
                            ),
                          ),
                          Positioned(
                            right: 4,
                            child: Icon(
                              Icons.flag_rounded,
                              color: Theme.of(context).colorScheme.onSurface,
                              size: 26,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Slider(
                  value: _winValue,
                  onChanged: (v) => setState(() => _winValue = v),
                  activeColor: C.mint,
                  inactiveColor: C.mintTint,
                ),
                Text(
                  done
                      ? 'You did it. The robot reached the flag.'
                      : 'Drag the slider until the robot reaches the flag.',
                  textAlign: TextAlign.center,
                  style: context.text.bodySmallMuted.copyWith(
                    color: done
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: done ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: C.s14),
          if (done)
            OutlinedButton.icon(
              onPressed: _winSaved ? null : _saveWin,
              icon: Icon(
                _winSaved
                    ? Icons.check_circle_rounded
                    : Icons.bookmark_add_rounded,
                size: 18,
              ),
              label: Text(
                _winSaved
                    ? 'Saved to your Logbook'
                    : 'Save this to my Logbook',
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
        ],
      ),
      primaryLabel: 'See my club',
      onPrimary: _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 6,
      pageCount: _pageCount,
    );
  }

  void _saveWin() {
    final state = context.read<AppState>();
    final rec = _recommendation;
    state.addLogEntry(LogEntry(
      id: 'log_win_${DateTime.now().microsecondsSinceEpoch}',
      title: 'Make the robot move',
      clubId: rec?.id ?? 'c_robotics',
      clubTitle: rec?.title ?? 'Robotics',
      completedAt: DateTime.now(),
      mode: Mode.tutor,
      verifiedByMentor: false,
      note: 'Waiting for your mentor to verify',
      evidence: '60-second slider challenge',
      points: 20,
    ));
    setState(() => _winSaved = true);
  }

  Widget _recommendationScreen() {
    final rec = _recommendation;
    final reasons = _interests.take(2).join(' and ');
    return _Page(
      key: const ValueKey('recommendation'),
      eyebrow: 'STEP 7 OF 7 · YOUR START',
      title: rec == null ? 'You are early.' : 'Start here.',
      subtitle: rec == null
          ? 'No clubs are open yet. Explore and we will put the first one here.'
          : 'Because you picked $reasons and want $_goalLabel.',
      child: Column(
        children: [
          if (rec != null) _RecommendationCard(club: rec),
          if (rec != null) const SizedBox(height: C.s14),
          TextField(
            controller: _schoolCode,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'School code (optional, e.g. KNG-2026)',
              prefixIcon: Icon(Icons.school_outlined),
            ),
          ),
          const SizedBox(height: C.s14),
          if (_age != null && _age! < 18) _guardianCard(),
          if (rec != null) ...[
            const SizedBox(height: C.s14),
            Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 14, color: C.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Free to explore. You only pay if the mentor set a price.',
                    style: C.labelSm.copyWith(color: C.muted),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      primaryLabel: rec == null ? 'Explore clubs' : 'Start with this club',
      onPrimary: () => _finish(rec: rec),
      secondaryLabel: 'See all clubs first',
      onSecondary: () => _finish(),
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 7,
      pageCount: _pageCount,
    );
  }

  Widget _guardianCard() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(C.s14),
      decoration: BoxDecoration(
        color: dark ? C.sunTintDeep : C.sunTint,
        borderRadius: C.leaf(C.rMd, soft: 1),
        border: Border.all(color: C.sun.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.family_restroom_rounded, size: 18, color: C.sun),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _requestSent
                      ? 'Request sent to your grown-up'
                      : 'A grown-up needs to say yes',
                  style: C.label.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _requestSent
                ? 'You can keep exploring. The club chat unlocks when they approve.'
                : 'You can look around now. The club chat and ${AppConfig.assistantName} unlock after approval.',
            style: C.bodySm.copyWith(
              color: dark ? Colors.white70 : C.inkSoft,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: C.s10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _showGuardianSheet,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    side: BorderSide(color: C.sun.withValues(alpha: 0.8)),
                    foregroundColor: dark ? Colors.white : C.ink,
                  ),
                  child: Text(_requestSent ? 'Send again' : 'Ask a grown-up'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showGuardianSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            C.s20,
            C.s20,
            C.s20,
            MediaQuery.viewInsetsOf(ctx).bottom + C.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ask a grown-up', style: C.h2.copyWith(fontSize: 22)),
              const SizedBox(height: 6),
              Text(
                'We send one message with the club, the mentor and the price. '
                'No newsletter, no spam.',
                style: C.bodySm.copyWith(color: C.muted),
              ),
              const SizedBox(height: C.s16),
              TextField(
                controller: _guardian,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Parent\'s WhatsApp number or email',
                ),
              ),
              const SizedBox(height: C.s12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final contact = _guardian.text.trim();
                    if (contact.isEmpty) return;
                    context.read<AppState>().requestGuardian(contact);
                    setState(() => _requestSent = true);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Request sent. You can keep exploring.'),
                      ),
                    );
                  },
                  child: const Text('Send request'),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _parentHere = true;
                    _requestSent = false;
                  });
                  context.read<AppState>().approveGuardian(
                        contact: _guardian.text.trim().isEmpty
                            ? null
                            : _guardian.text.trim(),
                      );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Approved for this demo. Chat unlocked.'),
                    ),
                  );
                },
                child: const Text('My parent is here — approve now (demo)'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _branchScreen() {
    if (_role == UserRole.parent) {
      return _Page(
        key: const ValueKey('parent'),
        eyebrow: 'PARENT SETUP',
        title: 'Connect to your child.',
        subtitle:
            'Ask your child for the 6-digit club code, or open the invite link they sent you.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _parentCode,
              keyboardType: TextInputType.number,
              maxLength: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '6-digit code',
                counterText: '',
              ),
            ),
            TextButton(
              onPressed: () {
                _parentCode.text = '482193';
                setState(() {});
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
              ),
              child: const Text('I don\'t have a code — use the demo child'),
            ),
            const SizedBox(height: C.s12),
            _InfoRow(
              icon: Icons.visibility_outlined,
              text: 'You see the clubs, the work and the mentor — not a private chat.',
            ),
            const SizedBox(height: C.s8),
            _InfoRow(
              icon: Icons.payments_outlined,
              text: 'You approve any paid club before a naira leaves your account.',
            ),
            const SizedBox(height: C.s8),
            _InfoRow(
              icon: Icons.shield_outlined,
              text: 'Group spaces only. No DMs. Report or block in every message.',
            ),
          ],
        ),
        primaryLabel: 'Continue as parent',
        onPrimary: _parentCode.text.length == 6 ? _next : null,
        showBack: true,
        onBack: () => _go(_index - 1),
        pageIndex: 2,
        pageCount: _pageCount,
      );
    }

    return _Page(
      key: const ValueKey('mentor'),
      eyebrow: 'MENTOR SETUP',
      title: 'What will your club build?',
      subtitle:
          'You bring the material and the standard. The AI drafts the lessons; you approve every one.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _mentorTopic,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'e.g. Build a line-following robot',
            ),
          ),
          const SizedBox(height: C.s12),
          _InfoRow(
            icon: Icons.auto_awesome_rounded,
            text: 'Drop a PDF, slide deck, video or voice note. The AI drafts Tutor, Imagine and Assess.',
          ),
          const SizedBox(height: C.s8),
          _InfoRow(
            icon: Icons.fact_check_outlined,
            text: 'You accept, edit or reject each item before it reaches the club.',
          ),
          const SizedBox(height: C.s8),
          _InfoRow(
            icon: Icons.account_balance_outlined,
            text: 'Set your own price. Get paid to your bank, not a wallet.',
          ),
        ],
      ),
      primaryLabel: 'Create my club',
      onPrimary: _next,
      showBack: true,
      onBack: () => _go(_index - 1),
      pageIndex: 2,
      pageCount: _pageCount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -80,
            right: -60,
            child: _Glow(color: C.blue, size: 220, opacity: dark ? .18 : .10),
          ),
          Positioned(
            bottom: -100,
            left: -70,
            child: _Glow(color: C.pink, size: 240, opacity: dark ? .14 : .08),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(C.s16, C.s8, C.s16, 0),
                  child: Row(
                    children: [
                      const ClubesWordmark(size: 19),
                      const Spacer(),
                      if (_index > 0)
                        Text(
                          '${_index + 1} / ${_screens.length}',
                          style: C.labelSm.copyWith(color: C.muted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: C.s8),
                _Progress(
                  index: _index,
                  count: _screens.length,
                  tone: _isStudent ? Tone.blue : Tone.mint,
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _index = i),
                    children: _screens,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ pieces

class _Page extends StatelessWidget {
  const _Page({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    required this.primaryLabel,
    required this.onPrimary,
    required this.pageIndex,
    required this.pageCount,
    this.secondaryLabel,
    this.onSecondary,
    this.showBack = true,
    this.onBack,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool showBack;
  final VoidCallback? onBack;
  final int pageIndex;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final compact = h < 700;
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(C.s20, compact ? C.s10 : C.s20, C.s20, C.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: C.eyebrow.copyWith(color: scheme.primary, letterSpacing: 1.1),
          ),
          const SizedBox(height: C.s8),
          Text(
            title,
            style: C.h1(compact ? 28 : 34)
                .copyWith(height: 1.04, color: scheme.onSurface),
          ),
          const SizedBox(height: C.s8),
          Text(
            subtitle,
            style: C.body.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 14.5,
            ),
          ),
          SizedBox(height: compact ? C.s16 : C.s24),
          child,
          SizedBox(height: compact ? C.s20 : C.s32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onPrimary,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 56),
                backgroundColor: C.blue,
                foregroundColor: Colors.white,
                disabledBackgroundColor: C.blue.withValues(alpha: 0.35),
                disabledForegroundColor: Colors.white70,
              ),
              child: Text(primaryLabel),
            ),
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: C.s4),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
            ),
          ],
          if (showBack && onBack != null) ...[
            const SizedBox(height: C.s2),
            Center(
              child: TextButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.index,
    required this.count,
    required this.tone,
  });

  final int index;
  final int count;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: C.s20),
      child: Row(
        children: List.generate(count, (i) {
          final done = i < index;
          final active = i == index;
          return Expanded(
            child: AnimatedContainer(
              duration: C.base,
              curve: C.curve,
              height: 4,
              margin: EdgeInsets.only(right: i == count - 1 ? 0 : 5),
              decoration: BoxDecoration(
                color: done
                    ? C.mint
                    : active
                        ? tone.base
                        : (dark ? C.darkLine : C.line),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final Tone tone;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      label: compact ? title : '$title. $body',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? (dark ? tone.softDark : tone.soft)
            : (dark ? C.darkSurface : C.surface),
        borderRadius: C.leaf(C.rMd, soft: 1),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: C.fast,
            padding: EdgeInsets.all(compact ? C.s10 : C.s14),
            decoration: BoxDecoration(
              borderRadius: C.leaf(C.rMd, soft: 1),
              border: Border.all(
                color: selected
                    ? tone.base
                    : (dark ? C.darkLine : C.line),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: compact ? 32 : 38,
                  height: compact ? 32 : 38,
                  decoration: BoxDecoration(
                    color: tone.base.withValues(alpha: dark ? .22 : .14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: compact ? 17 : 20, color: tone.base),
                ),
                const SizedBox(width: C.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: C.label.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 14 : 15,
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: C.bodySm.copyWith(
                            color: dark ? Colors.white70 : C.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 20, color: tone.base)
                else
                  Icon(
                    Icons.circle_outlined,
                    size: 20,
                    color: dark ? C.darkLineStrong : C.lineStrong,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InterestPill extends StatelessWidget {
  const _InterestPill({
    required this.label,
    required this.icon,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Tone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? (dark ? tone.softDark : tone.soft)
            : (dark ? C.darkSurface : C.surface),
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: C.fast,
            padding: const EdgeInsets.symmetric(horizontal: C.s14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? tone.base
                    : (dark ? C.darkLineStrong : C.lineStrong),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: selected ? tone.base : C.muted),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: C.label.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Tone tone;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: dark ? tone.softDark : tone.soft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 20, color: tone.base),
        ),
        const SizedBox(width: C.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: C.label.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                body,
                style: C.bodySm.copyWith(
                  color: dark ? Colors.white70 : C.muted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: C.mint),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: C.bodySm.copyWith(color: C.muted, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.club});
  final Club club;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? C.darkSurface : C.surface,
        borderRadius: C.leaf(C.rLg, soft: 0),
        border: Border.all(color: dark ? C.darkLine : C.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 104,
            width: double.infinity,
            color: dark ? club.tone.softDark : club.tone.soft,
            child: Stack(
              children: [
                Positioned(
                  right: -18,
                  top: -18,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: club.tone.base.withValues(alpha: .22),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(C.s14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: club.tone.base,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              club.category.toUpperCase(),
                              style: C.eyebrow.copyWith(
                                color: club.tone == Tone.sun ? C.ink : Colors.white,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.star_rounded, size: 14, color: C.sun),
                          const SizedBox(width: 3),
                          Text(
                            club.rating.toStringAsFixed(1),
                            style: C.labelSm.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        club.title,
                        style: C.h3.copyWith(fontSize: 19),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(C.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  club.focus,
                  style: C.bodySm.copyWith(
                    color: dark ? Colors.white70 : C.muted,
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: C.s10),
                Row(
                  children: [
                    Avatar(name: club.mentor.name, size: 28, seed: club.mentor.name.length),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${club.mentor.name} · ${club.mentor.headline ?? 'Mentor'}',
                        style: C.labelSm.copyWith(
                          color: dark ? Colors.white70 : C.inkSoft,
                          fontSize: 11.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (club.mentor.verified)
                      const Icon(Icons.verified_rounded, size: 15, color: C.mint),
                  ],
                ),
                const SizedBox(height: C.s10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MiniPill(label: '${club.weeks} weeks'),
                    _MiniPill(label: '${club.weeklyMinutes} min/wk'),
                    Text(
                      club.priceLabel,
                      style: C.label.copyWith(
                        fontWeight: FontWeight.w800,
                        color: club.isFree ? C.mint : C.sun,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? C.darkChip : C.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: C.labelSm.copyWith(fontSize: 10.5)),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: opacity),
        ),
      ),
    );
  }
}
