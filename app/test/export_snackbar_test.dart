import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';

import 'test_support.dart';

Future<void> _export(WidgetTester tester, String? saved) async {
  final data = AppData.seed();
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        exportSaverProvider.overrideWithValue(
          (content, data, onMissing) async => saved,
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
  testWidgets('a cancelled export shows no snackbar', (tester) async {
    await _export(tester, null);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a saved export names the file', (tester) async {
    await _export(tester, 'lovely.zip');

    expect(find.textContaining('lovely.zip'), findsOneWidget);
  });
}
