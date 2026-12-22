import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/clubes_theme.dart';
import '../core/theme/semantic_text.dart';
import '../core/widgets/clubes_icons.dart';
import '../models/models.dart';
import '../services/connectivity_service.dart';
import '../state/app_state.dart';
import 'home_screen.dart';
import 'kids_portal_screen.dart';
import 'my_clubs_screen.dart';
import 'parent_home_screen.dart';
import 'profile_screen.dart';
import 'requests_screen.dart';
import 'teacher_home_screen.dart';

/// Root role- and workspace-aware shell.
///
/// Supports seamless dual-role switching: any Student can switch into Mentor
/// Studio to create & teach a club, and any Mentor can switch into Learner mode
/// to browse, request, and join clubs.
///
/// Learner bottom navigation (YouTube-inspired 4-tab bar with custom icons):
///   Home · My Clubs · Requests (+) · Me
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with TickerProviderStateMixin {
  int _index = 0;
  late final PageController _pages = PageController();
  late final List<AnimationController> _tabs = List.generate(
    4,
    (_) => AnimationController(
      vsync: this,
      duration: C.base,
      reverseDuration: C.fast,
    ),
  );

  static const _labels = ['Home', 'My Clubs', 'Requests', 'Me'];
  static const _glyphs = [
    ClubesGlyph.home,
    ClubesGlyph.clubs,
    ClubesGlyph.requests,
    ClubesGlyph.profile,
  ];

  AppState? _appState;

  @override
  void initState() {
    super.initState();
    _tabs[0].value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.read<AppState>();
    if (!identical(_appState, next)) {
      _appState?.tabRequest.removeListener(_onTabRequest);
      _appState = next;
      _appState!.tabRequest.addListener(_onTabRequest);
    }
  }

  void _onTabRequest() {
    if (!mounted) return;
    final notifier = _appState?.tabRequest;
    if (notifier == null) return;
    final i = notifier.value;
    if (i >= 0 && i < _labels.length) {
      notifier.value = -1;
      if (i != _index) _go(i);
    }
  }

  @override
  void dispose() {
    _appState?.tabRequest.removeListener(_onTabRequest);
    _pages.dispose();
    for (final c in _tabs) {
      c.dispose();
    }
    super.dispose();
  }

  void _go(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    _tabs[_index].reverse();
    _tabs[i].forward();
    setState(() => _index = i);
    if (_pages.hasClients) {
      _pages.animateToPage(i, duration: C.base, curve: C.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.isMentorWorkspace) {
      return const TeacherHomeScreen();
    }

    if (state.role == UserRole.parent) {
      return const ParentHomeScreen();
    }

    if (state.isKidMode) {
      return const KidsHomeShell();
    }

    return Scaffold(
      extendBody: false,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: state.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  HomeScreen(),
                  MyClubsScreen(),
                  RequestsScreen(embedded: true),
                  ProfileScreen(),
                ],
              ),
            ),
            const _OfflineBanner(),
          ],
        ),
      ),
      bottomNavigationBar: _BottomTabBar(
        index: _index,
        labels: _labels,
        glyphs: _glyphs,
        tabs: _tabs,
        onTap: _go,
      ),
    );
  }
}

class _BottomTabBar extends StatelessWidget {
  const _BottomTabBar({
    required this.index,
    required this.labels,
    required this.glyphs,
    required this.tabs,
    required this.onTap,
  });

  final int index;
  final List<String> labels;
  final List<ClubesGlyph> glyphs;
  final List<AnimationController> tabs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? C.darkBg : C.surface,
        border: Border(
          top: BorderSide(color: dark ? C.darkLine : C.line, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: C.s6, vertical: C.s6),
          child: Row(
            children: List.generate(labels.length, (i) {
              final active = i == index;
              final fg = active
                  ? (dark ? Colors.white : C.ink)
                  : (dark ? C.darkMuted : C.muted);
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  borderRadius: BorderRadius.circular(14),
                  splashColor: scheme.primary.withValues(alpha: 0.10),
                  highlightColor: Colors.transparent,
                  child: AnimatedBuilder(
                    animation: tabs[i],
                    builder: (context, _) {
                      final t = C.curve.transform(tabs[i].value);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Transform.scale(
                              scale: 1 + 0.08 * t,
                              child: ClubesIcon(
                                glyphs[i],
                                size: i == 2 ? 25 : 23,
                                color: fg,
                                filled: active,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.caption.copyWith(
                                fontSize: 10.5,
                                fontWeight:
                                    active ? FontWeight.w800 : FontWeight.w500,
                                color: fg,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Slim banner shown cleanly ABOVE the bottom bar whenever the connection is
/// slow or offline.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final net = context.watch<ConnectivityService>();
    if (!net.isSlow) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      color: net.isOffline
          ? (dark ? C.sunTintDeep : C.sunTint)
          : (dark ? C.mintTintDeep : C.mintTint),
      padding: const EdgeInsets.symmetric(horizontal: C.s16, vertical: 7),
      child: Row(
        children: [
          Icon(
            net.isOffline
                ? Icons.cloud_off_rounded
                : Icons.data_saver_on_rounded,
            size: 14,
            color: net.isOffline ? scheme.error : scheme.tertiary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              net.isOffline
                  ? 'Offline — your work is saved and will sync'
                  : 'Saving data — video and audio are paused',
              style: context.text.caption.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
