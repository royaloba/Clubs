import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'home_screen.dart';
import 'my_clubs_screen.dart';
import 'profile_screen.dart';

/// Simplified shell for learners aged 6–12.
///
/// Bottom bar uses **Home** (renamed from Play), **Clubs**, and **Profile**.
/// Zero XP, zero streaks, zero Star Quests, zero "see what Zara built" card;
/// Child Data Protection now lives in the Profile tab.
class KidsHomeShell extends StatefulWidget {
  const KidsHomeShell({super.key});

  @override
  State<KidsHomeShell> createState() => _KidsHomeShellState();
}

class _KidsHomeShellState extends State<KidsHomeShell> {
  int _index = 0;
  AppState? _bound;

  void _onTabRequest() {
    final next = _bound?.tabRequest.value ?? -1;
    if (next >= 0 && next < 3 && mounted) {
      setState(() => _index = next);
      _bound!.tabRequest.value = -1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    if (_bound != state) {
      _bound?.tabRequest.removeListener(_onTabRequest);
      _bound = state;
      _bound!.tabRequest.addListener(_onTabRequest);
    }
  }

  @override
  void dispose() {
    _bound?.tabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const pages = <Widget>[
      HomeScreen(),
      MyClubsScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Clubs',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

/// Standalone alias kept for compatibility.
class KidsPortalScreen extends StatelessWidget {
  const KidsPortalScreen({super.key});

  @override
  Widget build(BuildContext context) => const KidsHomeShell();
}
