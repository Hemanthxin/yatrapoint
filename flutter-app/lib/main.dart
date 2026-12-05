import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/login.dart';
import 'screens/planner.dart';
import 'screens/shell.dart';
import 'state/auth.dart';
import 'state/cart.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthState()..init();
  final cart = CartState()..load();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: cart),
    ],
    child: const SaaferaApp(),
  ));
}

class SaaferaApp extends StatelessWidget {
  const SaaferaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Saafera',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: _previewScreen() ?? const _AuthGate(),
    );
  }
}

/// Web preview only: open a screen straight from the address bar,
/// e.g. http://localhost:8080/?preview=login (or signup). Ignored in the phone app.
Widget? _previewScreen() {
  if (!kIsWeb) return null;
  return switch (Uri.base.queryParameters['preview']) {
    'login' => const LoginScreen(),
    'planner' => const PlannerScreen(),
    'signup' => const LoginScreen(startWithSignup: true),
    'shell' => const Shell(),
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
