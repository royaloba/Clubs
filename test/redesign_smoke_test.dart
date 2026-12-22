import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:clubes/core/theme/clubes_theme.dart';
import 'package:clubes/data/imagine_demos.dart';
import 'package:clubes/models/models.dart';
import 'package:clubes/models/tone.dart';
import 'package:clubes/screens/assess_screen.dart';
import 'package:clubes/screens/auth_screen.dart';
import 'package:clubes/screens/chat_screen.dart';
import 'package:clubes/screens/club_detail_screen.dart';
import 'package:clubes/screens/club_workspace_screen.dart';
import 'package:clubes/screens/create_club_screen.dart';
import 'package:clubes/screens/home_screen.dart';
import 'package:clubes/screens/home_shell.dart';
import 'package:clubes/screens/imagine_screen.dart';
import 'package:clubes/screens/kids_portal_screen.dart';
import 'package:clubes/screens/learning_report_screen.dart';
import 'package:clubes/screens/parent_home_screen.dart';
import 'package:clubes/screens/paywall_screen.dart';
import 'package:clubes/screens/profile_screen.dart';
import 'package:clubes/screens/role_setup_screen.dart';
import 'package:clubes/screens/search_screen.dart';
import 'package:clubes/screens/settings_screen.dart';
import 'package:clubes/screens/splash_screen.dart';
import 'package:clubes/screens/teacher_home_screen.dart';
import 'package:clubes/services/connectivity_service.dart';
import 'package:clubes/services/performance_profile.dart';
import 'package:clubes/services/tts_service.dart';
import 'package:clubes/state/app_state.dart';
import 'package:clubes/state/requests_state.dart';

Club _sampleClub({bool isPaid = false}) => Club(
      id: isPaid ? 'c_ai_paid' : 'c_physics',
      title: isPaid ? 'AI & Digital Systems' : 'Physics & Circuits Lab',
      focus: 'Hands-on circuits and logic experiments.',
      mentor: const Person(
        id: 'm_1',
        name: 'Engr. Tunde Adeyemi',
        role: UserRole.mentor,
        verified: true,
      ),
      tone: Tone.blue,
      category: 'Science',
      subjectCode: 'PHY',
      isPaid: isPaid,
      priceNaira: isPaid ? 3500 : 0,
    );

AppState _fixtureState() {
  final free = _sampleClub();
  final paid = _sampleClub(isPaid: true);
  return AppState(testMode: true)
    ..clubs = [free, paid]
    ..activeClubId = free.id;
}

Widget _wrap(Widget child, {AppState? state, bool dark = true}) {
  final appState = state ?? _fixtureState();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: appState),
      ChangeNotifierProvider<RequestsState>(create: (_) => RequestsState()),
      ChangeNotifierProvider<ConnectivityService>(
        create: (_) => ConnectivityService(),
      ),
      ChangeNotifierProvider<TtsService>(create: (_) => TtsService()),
      ChangeNotifierProvider<PerformanceProfile>(
        create: (_) => PerformanceProfile(),
      ),
    ],
    child: MaterialApp(
      theme: C.light(),
      darkTheme: C.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: child,
    ),
  );
}

void main() {
  testWidgets('SplashScreen renders pure animation with zero text',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(child: const SizedBox.shrink()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Text), findsNothing);
    await tester.pump(const Duration(milliseconds: 1700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeShell renders clean tabs with removed clutter gone',
      (tester) async {
    final state = _fixtureState();
    await tester.pumpWidget(_wrap(const HomeShell(), state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Home'), findsWidgets);
    expect(find.text('My Clubs'), findsWidgets);
    expect(find.text('Requests'), findsWidgets);
    expect(find.text('Me'), findsWidgets);
    expect(C.darkBg, const Color(0xFF000000));
    expect(find.text('Star quests'), findsNothing);
    expect(find.text('Top verified talent'), findsNothing);
    expect(find.text('Logbook'), findsNothing);
  });

  testWidgets('Age <= 12 routes to KidsHomeShell with Home tab (not Play)',
      (tester) async {
    final state = _fixtureState()..setAge(9);
    await tester.pumpWidget(_wrap(const HomeShell(), state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(KidsHomeShell), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Play'), findsNothing);
    expect(find.textContaining('Zara'), findsNothing);
  });

  testWidgets('Child Data Protection lives in Profile tab', (tester) async {
    final state = _fixtureState();
    await tester.pumpWidget(_wrap(const ProfileScreen(), state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Child Data Protection'), findsOneWidget);
    expect(find.text('Logbook'), findsNothing);
  });

  testWidgets('Parent role routes to ParentHomeScreen', (tester) async {
    final state = _fixtureState()..setRole(UserRole.parent);
    await tester.pumpWidget(_wrap(const HomeShell(), state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(ParentHomeScreen), findsOneWidget);
    expect(find.text('Parent Overview'), findsOneWidget);
  });

  testWidgets('Mentor role routes to TeacherHomeScreen', (tester) async {
    final state = _fixtureState()..setRole(UserRole.mentor);
    await tester.pumpWidget(_wrap(const HomeShell(), state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(TeacherHomeScreen), findsOneWidget);
    expect(find.text('Studio'), findsWidgets);
    expect(find.text('Mark Work'), findsWidgets);
    expect(find.text('Classes'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);

    // Dual-role check: switching to learner mode renders HomeScreen
    state.setMentorWorkspace(false);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('AuthScreen and RoleSetupScreen render cleanly', (tester) async {
    await tester.pumpWidget(_wrap(const AuthScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(const RoleSetupScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher / Mentor'), findsOneWidget);
    expect(find.text('Parent / Guardian'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ClubWorkspaceScreen scopes Path/Chat/Imagine/Assess per club',
      (tester) async {
    final state = _fixtureState();
    await tester.pumpWidget(
      _wrap(const ClubWorkspaceScreen(clubId: 'c_physics'), state: state),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Path'), findsWidgets);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Imagine'), findsWidgets);
    expect(find.text('Assess'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Paid club join succeeds via completePaidJoin & streamlined Paywall',
      (tester) async {
    final state = _fixtureState();
    final paidClub = state.clubs.firstWhere((c) => c.isPaid);
    expect(state.joinClub(paidClub.id), isFalse);
    expect(state.completePaidJoin(paidClub.id, reference: 'TEST-1'), isTrue);
    expect(state.myClubIds.contains(paidClub.id), isTrue);

    await tester.pumpWidget(
      _wrap(PaywallScreen(club: paidClub), state: state),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Key screens render cleanly in Light Mode without exceptions',
      (tester) async {
    final state = _fixtureState();
    final club = state.clubs.first;
    final screens = <Widget>[
      const ProfileScreen(),
      const SettingsScreen(),
      const SearchScreen(),
      const LearningReportScreen(),
      ClubDetailScreen(clubId: club.id),
      ChatScreen(clubId: club.id),
      ImagineScreen(clubId: club.id),
      AssessScreen(clubId: club.id),
    ];

    for (final screen in screens) {
      await tester.pumpWidget(_wrap(screen, state: state, dark: false));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull,
          reason: 'Failed rendering ${screen.runtimeType}');
    }
  });

  test('All 4 flagship 3D breakable-physics demos are Mali-4xx safe & complete',
      () {
    expect(ImagineDemos.all.length, 4);
    for (final demo in ImagineDemos.all) {
      expect(demo.is3d, isTrue, reason: '${demo.title} must be 3D');
      expect(demo.htmlCode, contains('THREE'));
      expect(demo.htmlCode, contains('CLUBES_LOW_END'));
      expect(demo.htmlCode, contains('nextBtn'));
      expect(demo.htmlCode, contains('formulaEq'));
      expect(demo.htmlCode, contains('repairBtn'));
      expect(demo.htmlCode.toLowerCase(), isNot(contains('backdrop-filter')));
    }
  });

  testWidgets('ImagineScreen displays all 4 3D Physics Demos, Detail slider, and Max glow notice',
      (tester) async {
    final state = _fixtureState();
    await tester.pumpWidget(
      _wrap(const ImagineScreen(clubId: 'c_physics'), state: state),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('3D Physics Demos'), findsOneWidget);
    expect(find.text('V3 Engine Cutaway'), findsOneWidget);
    expect(find.text('Industrial Robotics Arm'), findsOneWidget);
    expect(find.text('Full 3D'), findsWidgets);
    expect(find.text('Detail level'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Medium'), findsWidgets);

    // Tap Max to trigger glowing animation & daily-usage warning
    await tester.tap(find.text('Max'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('daily AI meter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileScreen shows Fluid Daily AI Energy meter without dollar amounts',
      (tester) async {
    final state = _fixtureState();
    await tester.pumpWidget(_wrap(const ProfileScreen(), state: state));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('DAILY AI ENERGY'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('\$3'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NERDC wording is removed from Teacher screens', (tester) async {
    final state = _fixtureState()
      ..setRole(UserRole.mentor)
      ..mentorVerified = true;
    await tester.pumpWidget(_wrap(const CreateClubScreen(), state: state));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('NERDC'), findsNothing);
    expect(find.text('Subject'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
