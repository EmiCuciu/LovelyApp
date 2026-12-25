import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

Future<void> _export(WidgetTester tester, String? saved) async {
  SharedPreferences.setMockInitialValues({});
  final data = AppData.seed();
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        exportSaverProvider.overrideWithValue(
          (content, data, run) async => saved,
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: SettingsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final button = find.byIcon(Icons.download_outlined);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a running export shows progress and can be cancelled', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final data = AppData.seed();
    final db = await openMemoryDatabase(seed: data);
    final finish = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          exportSaverProvider.overrideWithValue((content, data, run) async {
            run.onProgress(1, 2);
            await finish.future;
            if (run.isCancelled()) throw const ExportCancelled();
            return 'lovely.zip';
          }),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byIcon(Icons.download_outlined);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(find.text('Photos packed: 1 of 2'), findsOneWidget);

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    finish.complete();
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Not exported yet'), findsOneWidget);
  });

  testWidgets('a cancelled export shows no snackbar', (tester) async {
    await _export(tester, null);

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Not exported yet'), findsOneWidget);
  });

  testWidgets('a saved export names the file', (tester) async {
    await _export(tester, 'lovely.zip');

    expect(find.textContaining('lovely.zip'), findsOneWidget);
    expect(find.textContaining('Last export:'), findsOneWidget);
  });
}
