import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/theme/clubes_theme.dart';
import 'core/widgets/clubes_widgets.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/role_setup_screen.dart';
import 'screens/splash_screen.dart';
import 'services/connectivity_service.dart';
import 'services/crash_log.dart';
import 'services/performance_profile.dart';
import 'services/supabase_service.dart';
import 'services/tts_service.dart';
import 'state/app_state.dart';
import 'state/requests_state.dart';

void main() {
  runZonedGuarded(() {
    unawaited(_start());
  }, (error, stack) {
    debugPrint('Uncaught zone error: $error');
  });
}

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (details) => StartupErrorScreen(details: details);

  try {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  } catch (_) {}

  final profile = PerformanceProfile();
  try {
    profile.configure();
  } catch (_) {}

  try {
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        profile.isLowEnd ? 48 << 20 : 64 << 20;
  } catch (_) {}

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance()
        .timeout(const Duration(seconds: 6));
  } catch (_) {
    prefs = null;
  }

  installCrashCapture(prefs);

  // Initialize live Supabase Auth + Postgres + Realtime before building UI.
  // Generous timeout ensures PKCE OAuth `?code=...` exchanges finish on slow networks.
  try {
    await SupabaseService.initialize().timeout(const Duration(seconds: 15));
  } catch (e) {
    debugPrint('Supabase init warning: $e');
  }

  runApp(ClubesApp(prefs: prefs, profile: profile));
}

class ClubesApp extends StatelessWidget {
  const ClubesApp({super.key, required this.prefs, required this.profile});

  static final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  final SharedPreferences? prefs;
  final PerformanceProfile profile;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState(prefs: prefs)),
        ChangeNotifierProvider(create: (_) => RequestsState(prefs: prefs)),
        ChangeNotifierProvider(
          create: (_) => ConnectivityService()..init(),
        ),
        ChangeNotifierProvider(create: (_) => TtsService()),
        ChangeNotifierProvider.value(value: profile),
      ],
      child: Consumer<AppState>(
        builder: (context, state, _) {
          // Smart router:
          //  1. Unauthenticated -> AuthScreen (Google + Email)
          //  2. Hydrating initial profile -> calm brand skeleton
          //  3. Onboarding incomplete -> RoleSetupScreen (Student / Teacher Qual / Parent Link)
          //  4. Authenticated & ready -> HomeShell (routes by role & age!)
          final Widget rootScreen;
          if (!state.isAuthenticated) {
            rootScreen = const AuthScreen();
          } else if (state.isHydrating && !state.onboarded) {
            rootScreen = const _HydratingScreen();
          } else if (!state.onboarded) {
            rootScreen = const RoleSetupScreen();
          } else {
            rootScreen = const HomeShell();
          }

          return MaterialApp(
            navigatorKey: _navKey,
            title: 'Clubes · ${AppConfig.assistantName}',
            debugShowCheckedModeBanner: false,
            theme: C.light(),
            darkTheme: C.dark(),
            themeMode: state.isDark ? ThemeMode.dark : ThemeMode.light,
            home: SplashScreen(child: rootScreen),
            builder: (context, child) {
              final dark = Theme.of(context).brightness == Brightness.dark;
              final mq = MediaQuery.of(context);
              final scaled = mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.9,
                  maxScaleFactor: 1.3,
                ),
              );

              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness:
                      dark ? Brightness.light : Brightness.dark,
                  statusBarBrightness:
                      dark ? Brightness.dark : Brightness.light,
                  systemNavigationBarColor:
                      dark ? C.night : C.paperNight,
                  systemNavigationBarIconBrightness:
                      dark ? Brightness.light : Brightness.dark,
                ),
                child: MediaQuery(data: scaled, child: child!),
              );
            },
          );
        },
      ),
    );
  }
}

class _HydratingScreen extends StatelessWidget {
  const _HydratingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: PulsingDots(size: 10),
      ),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, this.details});

  final FlutterErrorDetails? details;

  @override
  Widget build(BuildContext context) {
    final message = details?.exceptionAsString() ?? 'Unknown error.';
    return Material(
      color: const Color(0xFF0E0F1F),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFCF33),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.priority_high_rounded,
                  color: Color(0xFF15152E),
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Clubes could not start',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                message,
                style: const TextStyle(color: Color(0xFFEEF0FF), fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => SystemNavigator.pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
