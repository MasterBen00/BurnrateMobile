import 'package:burnrate_mobile_app/main.dart';
import 'package:burnrate_mobile_app/src/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  testWidgets('Burnrate starts with mobile sign in', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    databaseFactory = databaseFactorySqflitePlugin;
    const sqlite = MethodChannel('com.tekartik.sqflite');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(sqlite, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return 'memory';
        case 'openDatabase':
          return {'id': 1};
        case 'query':
          return call.arguments['sql'] == 'PRAGMA user_version'
              ? [
                  {'user_version': 2},
                ]
              : [];
        case 'execute':
          return null;
      }
      throw MissingPluginException(call.method);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(sqlite, null));
    await tester.pumpWidget(const BurnrateApp());
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Email me a code'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Backend URL'), findsNothing);
    await tester.tap(find.text('Server settings'));
    await tester.pumpAndSettle();
    final server = find.widgetWithText(TextField, 'Backend URL');
    await tester.enterText(server, 'https://sample.example');
    await tester.ensureVisible(find.text('Use default server'));
    await tester.tap(find.text('Use default server'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(server).controller?.text,
      defaultBackendUrl,
    );
  });

  testWidgets('Burnrate mobile shell renders the dashboard', (tester) async {
    await tester.pumpWidget(_shell());

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('RUNWAY'), findsOneWidget);
    expect(find.text('Daily burn'), findsOneWidget);
    expect(find.text('Monthly burn'), findsOneWidget);
  });

  testWidgets('Quick add creates a transaction and returns home', (
    tester,
  ) async {
    await tester.pumpWidget(_shell());

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '42');
    await tester.enterText(find.byType(TextField).last, 'Tea stall');
    final submit = find.text('Add transaction');
    await tester.drag(find.byType(ListView), const Offset(0, -430));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tea stall'), findsOneWidget);
  });
}

Widget _shell() {
  final store = BurnrateStore.seeded()..hasInitialized = true;
  return AppScope(
    notifier: store,
    child: const MaterialApp(home: BurnrateShell()),
  );
}
