import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/community.dart';
import 'screens/destinations.dart';
import 'screens/login.dart';
import 'screens/more.dart';
import 'screens/planner.dart';
import 'screens/shell.dart';
import 'state/auth.dart';
import 'state/cart.dart';
import 'state/theme_mode.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The saved theme is read first so the very first frame is already right.
  final theme = await ThemeController.create();
  // Web preview only: ?theme=dark opens the dark theme.
  if (kIsWeb && Uri.base.queryParameters['theme'] == 'dark') {
    await theme.setDark(true);
  }
  final auth = AuthState()..init();
  final cart = CartState()..load();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: cart),
      ChangeNotifierProvider.value(value: theme),
    ],
    child: const SaaferaApp(),
  ));
}

class SaaferaApp extends StatelessWidget {
  const SaaferaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeController>().mode;
    return MaterialApp(
      title: 'Saafera',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      // Status and navigation bar follow the theme (black bars on the dark theme).
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyleCompat(light: mode == ThemeMode.dark).style,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _previewScreen() ?? const _AuthGate(),
    );
  }
}

/// Web preview only: open a screen straight from the address bar,
/// e.g. http://localhost:8080/?preview=login (or signup, shell, dark).
/// Ignored in the phone app.
Widget? _previewScreen() {
  if (!kIsWeb) return null;
  return switch (Uri.base.queryParameters['preview']) {
    'login' => const LoginScreen(),
    'planner' => const PlannerScreen(),
    'signup' => const LoginScreen(startWithSignup: true),
    'shell' => const Shell(),
    'more' => const MoreScreen(),
    'explore' => const DestinationsScreen(),
    'community' => const CommunityScreen(),
    _ => null,
  };
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.ready) {
      return Scaffold(
        body: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset('assets/icon.png', width: 96, height: 96),
          ),
        ),
      );
    }
    if (auth.signedIn || auth.guest) return const Shell();
    return const LoginScreen();
  }
}
