import 'package:clubes/core/theme/clubes_theme.dart';
import 'package:clubes/models/models.dart';
import 'package:clubes/models/tone.dart';
import 'package:clubes/screens/onboarding_screen.dart';
import 'package:clubes/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the intro builds and the first win reaches the Logbook',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs: prefs, testMode: true)
      ..clubs = const [
        Club(
          id: 'c_coding',
          title: 'Coding & Circuits',
          focus: 'Build real circuits and scripts.',
          mentor: Person(id: 'm1', name: 'Teacher Ada', role: UserRole.mentor, verified: true),
          tone: Tone.blue,
          category: 'Coding',
        ),
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: C.light(),
          darkTheme: C.dark(),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // If the page count reads `_screens` while building a page, this line
    // never returns: it is a stack overflow, not a slow frame.
    expect(find.text('Join a club.\nMake something real.'), findsOneWidget);

    await tester.tap(find.text('Find my club'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('13–15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Coding'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Goal: the first card is enough for the test.
    await tester.tap(find.text('Something I built'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Never tried'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try a 60-second win'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Slider), const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(find.text('You did it. The robot reached the flag.'), findsOneWidget);

    await tester.tap(find.text('Save this to my Logbook'));
    await tester.pumpAndSettle();
    expect(find.text('Saved to your Logbook'), findsOneWidget);
    expect(state.logEntries.any((e) => e.title == 'Make the robot move'), isTrue);

    await tester.tap(find.text('See my club'));
    await tester.pumpAndSettle();
    expect(find.text('Start with this club'), findsOneWidget);
  });

  testWidgets('a parent connects with the six-digit code', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs: prefs, testMode: true)
      ..clubs = const [
        Club(
          id: 'c_coding',
          title: 'Coding & Circuits',
          focus: 'Build real circuits and scripts.',
          mentor: Person(id: 'm1', name: 'Teacher Ada', role: UserRole.mentor, verified: true),
          tone: Tone.blue,
          category: 'Coding',
        ),
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: C.light(),
          darkTheme: C.dark(),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Find my club'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("I'm a parent"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '482193');
    await tester.pump();
    await tester.tap(find.text('Continue as parent'));
    await tester.pumpAndSettle();

    expect(state.role, UserRole.parent);
    expect(state.isParentView, isTrue);
    expect(state.onboarded, isTrue);

    final restored = AppState(prefs: prefs);
    expect(restored.role, UserRole.parent);
    expect(restored.isParentView, isTrue);
  });
}
