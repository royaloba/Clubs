// Marketing capture harness.
//
// Renders the real screens offscreen at phone size and writes PNGs to
// marketing/launch_video/ui/. These are the actual widgets — no mockups,
// no redrawn UI — so the ad cannot promise something the app does not do.
//
// Run with:
//   flutter test --update-goldens test/capture/marketing_capture_test.dart
//
// Fonts are loaded by hand because the test environment ships Ahem by
// default, which would render every glyph as a black box.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:clubes/core/theme/clubes_theme.dart';
import 'package:clubes/screens/chat_screen.dart';
import 'package:clubes/screens/home_screen.dart';
import 'package:clubes/screens/logbook_screen.dart';
import 'package:clubes/screens/mark_work_screen.dart';
import 'package:clubes/screens/mentor_ingest_screen.dart';
import 'package:clubes/screens/school_pricing_screen.dart';
import 'package:clubes/screens/teacher_dashboard_screen.dart';
import 'package:clubes/screens/teacher_home_screen.dart';
import 'package:clubes/models/models.dart';
import 'package:clubes/services/connectivity_service.dart';
import 'package:clubes/services/performance_profile.dart';
import 'package:clubes/services/tts_service.dart';
import 'package:clubes/state/app_state.dart';
import 'package:clubes/state/requests_state.dart';

const _out = 'marketing/launch_video/ui';

Future<void> _loadFonts() async {
  const files = {
    'Bricolage Grotesque': [
      'assets/fonts/BricolageGrotesque-Bold.ttf',
      'assets/fonts/BricolageGrotesque-ExtraBold.ttf',
    ],
    'Figtree': [
      'assets/fonts/Figtree-Regular.ttf',
      'assets/fonts/Figtree-Medium.ttf',
      'assets/fonts/Figtree-SemiBold.ttf',
      'assets/fonts/Figtree-Bold.ttf',
    ],
  };
  for (final entry in files.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  // Material icons live in the SDK, not in the app bundle.
  final iconFont = File('C:/src/flutter/bin/cache/artifacts/material_fonts/'
      'materialicons-regular.otf');
  if (iconFont.existsSync()) {
    final l = FontLoader('MaterialIcons');
    final bytes = iconFont.readAsBytesSync();
    l.addFont(Future.value(ByteData.view(bytes.buffer)));
    await l.load();
  }
}

Widget _host(Widget child, AppState state) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: state),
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
      debugShowCheckedModeBanner: false,
      theme: C.light(),
      home: child,
    ),
  );
}

void main() {
  setUpAll(() async {
    Directory(_out).createSync(recursive: true);
    await _loadFonts();
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget child, {
    AppState? state,
    Size size = const Size(412, 915),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final st = state ?? AppState();
    await tester.pumpWidget(_host(child, st));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../$_out/$name.png'),
    );
  }

  testWidgets('teacher home', (t) async {
    final st = AppState();
    st.setRole(UserRole.mentor);
    await shoot(t, 'teacher_home', const TeacherHomeScreen(), state: st);
  });

  testWidgets('mark work', (t) async {
    await shoot(t, 'mark_work', const MarkWorkScreen(studentName: 'Ada Okoro'));
  });

  testWidgets('mentor ingest', (t) async {
    await shoot(t, 'mentor_ingest',
        const MentorIngestScreen(clubId: 'c_science'));
  });

  testWidgets('chat', (t) async {
    await shoot(t, 'chat', const ChatScreen(clubId: 'c_science'));
  });

  testWidgets('logbook', (t) async {
    await shoot(t, 'logbook', const LogbookScreen());
  });

  testWidgets('explore', (t) async {
    await shoot(t, 'explore', const HomeScreen());
  });

  testWidgets('dashboard', (t) async {
    await shoot(t, 'dashboard',
        const TeacherDashboardScreen(clubId: 'c_science'));
  });

  testWidgets('pricing', (t) async {
    await shoot(t, 'pricing', const SchoolPricingScreen());
  });
}
