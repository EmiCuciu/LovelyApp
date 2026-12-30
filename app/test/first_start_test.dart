import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_env.dart';
import 'package:lovely_app/ui/widgets.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';
import 'package:lovely_app/l10n/app_localizations_ro.dart';

import 'test_support.dart';

final _today = DateTime(2027, 3, 4);

AppEnvironment _environment(String appEnv) => AppEnvironment.fromDefines(
  url: 'https://project.supabase.co',
  anonKey: 'anon-key',
  appEnv: appEnv,
);

AppData _firstStart({required bool production}) =>
    AppData.firstStart(production: production, now: _today);

void _expectNoContent(AppData data) {
  expect(data.entries, isEmpty);
  expect(data.perspectives, isEmpty);
  expect(data.openedCapsules, isEmpty);
  expect(data.comments, isEmpty);
  expect(data.reactions, isEmpty);
  expect(data.dateIdeas, isEmpty);
  expect(data.covers, isEmpty);
  expect(data.moods, isEmpty);
  expect(data.locations, isEmpty);
  expect(data.anniversaryDate, isNull);
  expect(data.anniversaryMilestone, isNull);
  expect(data.profiles.map((profile) => profile.displayName), ['']);
}

ProviderContainer _container(AppDatabase db, String appEnv, AppData? initial) {
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(initial),
      appEnvironmentProvider.overrideWithValue(_environment(appEnv)),
      clockProvider.overrideWithValue(() => _today),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required String appEnv,
  required String locale,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = _firstStart(
    production: appEnv == 'production',
  ).copyWith(welcomeSeen: true, locale: locale);
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        appEnvironmentProvider.overrideWithValue(_environment(appEnv)),
        clockProvider.overrideWithValue(() => _today),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _go(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await tester.pumpAndSettle();
}

void main() {
  test('a production first start is empty and opens on today', () async {
    final db = await openMemoryDatabase();

    await ensureAppData(db, _firstStart(production: true));
    final stored = (await loadAppData(db))!;

    _expectNoContent(stored);
    expect(
      (stored.viewYear, stored.viewMonth, stored.selectedDay),
      (2027, 3, 4),
    );
  });

  test('other builds still start with the demo memories', () {
    final data = _firstStart(production: false);

    expect(data.entries, isNotEmpty);
    expect(data.perspectives, isNotEmpty);
  });

  test('production never seeds without preloaded data or on reset', () async {
    final db = await openMemoryDatabase();
    final container = _container(db, 'production', null);
    final notifier = container.read(appDataProvider.notifier);
    _expectNoContent(container.read(appDataProvider));

    notifier.addEntry(
      MemoryEntry(id: 'mine', day: '2027-03-04', createdAt: _today),
    );
    notifier.reset();
    await notifier.pendingWrites;

    _expectNoContent(container.read(appDataProvider));
    _expectNoContent((await loadAppData(db))!);
  });

  test('a test build resets back to the demo memories', () async {
    final db = await openMemoryDatabase();
    final container = _container(db, 'test', const AppData());
    final notifier = container.read(appDataProvider.notifier);

    notifier.reset();
    await notifier.pendingWrites;

    expect((await loadAppData(db))!.entries, isNotEmpty);
  });

  test('an empty start can be exported', () {
    final data = _firstStart(production: true);

    final archive = ZipDecoder().decodeBytes(
      buildExportArchive(data.encode(), data),
    );

    expect(archive.findFile('data.json'), isNotNull);
    expect(archive.findFile('journal.md'), isNotNull);
  });

  for (final locale in ['en', 'ro']) {
    testWidgets('every screen renders with no data ($locale)', (tester) async {
      await _pumpApp(tester, appEnv: 'production', locale: locale);

      for (final route in [
        '/',
        '/day/${dayKey(_today)}',
        '/memories',
        '/dates',
        '/journal',
        '/trash',
        '/versions',
        '/us',
      ]) {
        await _go(tester, route);
        expect(tester.takeException(), isNull, reason: route);
      }
    });

    testWidgets('production keeps backup without demo wording ($locale)', (
      tester,
    ) async {
      final AppLocalizations l10n = locale == 'en'
          ? AppLocalizationsEn()
          : AppLocalizationsRo();
      await _pumpApp(tester, appEnv: 'production', locale: locale);
      await _go(tester, '/us');

      expect(find.text(l10n.yourData), findsOneWidget);
      expect(find.text(l10n.exportDemo), findsOneWidget);
      expect(find.text(l10n.restoreImport), findsOneWidget);
      expect(find.text(l10n.demoData), findsNothing);
      expect(find.text(l10n.resetDemo), findsNothing);
      expect(find.textContaining('demo'), findsNothing);
      expect(find.textContaining('Demo'), findsNothing);
    });
  }

  testWidgets('a test build still offers the demo reset', (tester) async {
    final l10n = AppLocalizationsEn();
    await _pumpApp(tester, appEnv: 'test', locale: 'en');
    await _go(tester, '/us');

    expect(find.text(l10n.demoData), findsOneWidget);
    expect(find.text(l10n.resetDemo), findsOneWidget);
  });
}
