import 'package:flutter/material.dart';

import '../features/auth/auth_gate.dart';
import '../state/burnrate_store.dart';
import '../theme/app_theme.dart';

class BurnrateApp extends StatelessWidget {
  const BurnrateApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = BurnrateStore.seeded()..initialize();
    return AppScope(
      notifier: store,
      child: MaterialApp(
        title: 'Burnrate',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: paper,
          colorScheme: ColorScheme.fromSeed(
            seedColor: emerald,
            brightness: Brightness.light,
            surface: paperElevated,
          ),
          fontFamily: 'Roboto',
          textTheme: const TextTheme(
            headlineLarge: TextStyle(
              color: ink,
              fontSize: 34,
              height: 1.02,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
            headlineMedium: TextStyle(
              color: ink,
              fontSize: 24,
              height: 1.08,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
            titleLarge: TextStyle(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
            titleMedium: TextStyle(
              color: ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
            bodyMedium: TextStyle(color: ink, fontSize: 14, height: 1.35),
            bodySmall: TextStyle(color: mutedInk, fontSize: 12, height: 1.3),
            labelSmall: TextStyle(
              color: mutedInk,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          cardTheme: const CardThemeData(
            elevation: 0,
            color: paperElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              side: BorderSide(color: border),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: paperElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: ink, width: 1.3),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
        ),
        home: const AuthGate(),
      ),
    );
  }
}

class AppScope extends InheritedNotifier<BurnrateStore> {
  const AppScope({super.key, required super.notifier, required super.child});

  static BurnrateStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing from widget tree');
    return scope!.notifier!;
  }
}
