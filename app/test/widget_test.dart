import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/export_io.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Lovely renders calendar with seeded demo data', (tester) async {
    final data = AppData.seed();
    final db = await openMemoryDatabase(seed: data);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
        ],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsWidgets);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsWidgets);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LovelyApp)),
    );
    await container.read(appDataProvider.notifier).pendingWrites;
    expect(find.text('Start exploring'), findsNothing);
    final loaded = await loadAppData(db);
    expect(loaded!.welcomeSeen, isTrue);
  });

  for (final size in const [Size(400, 800), Size(950, 420)]) {
    testWidgets('content stays clear of system bars at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 48, left: 30);
      addTearDown(tester.view.reset);
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final title = tester.getTopLeft(find.text('December 2026'));
      expect(title.dy, greaterThanOrEqualTo(48));
      expect(title.dx, greaterThanOrEqualTo(30));
    });
  }

  for (final (size, path) in const [
    (Size(1400, 900), '/'),
    (Size(1400, 900), '/day/2026-12-12'),
    (Size(1400, 900), '/memories'),
    (Size(400, 800), '/'),
    (Size(400, 800), '/day/2026-12-12'),
  ]) {
    testWidgets('$path offers one add memory button at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
          ],
          child: const LovelyApp(),
        ),
      );
      ProviderScope.containerOf(
        tester.element(find.byType(LovelyApp)),
      ).read(routerProvider).go(path);
      await tester.pumpAndSettle();

      expect(find.text('Add memory', skipOffstage: false), findsOneWidget);
    });
  }

  for (final size in const [Size(1400, 900), Size(400, 800)]) {
    testWidgets('the add button adds to the selected day at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(of: find.byType(GridView), matching: find.text('15')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add memory'));
      await tester.pumpAndSettle();

      expect(tester.widget<AddSheet>(find.byType(AddSheet)).day, '2026-12-15');
    });
  }

  testWidgets('system back follows the arrows and exits on a double press', (
    tester,
  ) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    var now = DateTime(2026, 12, 22, 12);
    final data = AppData.seed();
    final db = await openMemoryDatabase(seed: data);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    final router = ProviderScope.containerOf(
      tester.element(find.byType(LovelyApp)),
    ).read(routerProvider);
    String path() => router.routerDelegate.currentConfiguration.uri.path;
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    for (final (from, to) in const [
      ('/day/2026-12-22', '/'),
      ('/memories', '/'),
      ('/trash', '/us'),
      ('/journal', '/us'),
    ]) {
      router.go(from);
      await tester.pumpAndSettle();
      await back();
      expect(path(), to);
    }

    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();
    await back();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Press back again to exit'), findsNothing);

    await back();
    expect(find.text('Press back again to exit'), findsOneWidget);
    now = now.add(const Duration(seconds: 3));
    await back();
    expect(exits, 0);
    await back();
    expect(exits, 1);
  });

  test('AppData round trip keeps entries, visibility and capsules', () {
    final data = AppData.seed();
    final restored = AppData.decode(data.encode());
    expect(restored.entries.length, data.entries.length);
    expect(restored.entries.any((e) => e.kind == EntryKind.capsule), isTrue);
    expect(
      restored.entries.any((e) => e.visibility == Visibility.shared),
      isTrue,
    );
    expect(restored.perspectives.length, 2);
  });

  test('Trash restores recent items and purges expired items', () async {
    final now = DateTime.now();
    MemoryEntry deleted(String id, int days) => MemoryEntry(
      id: id,
      day: '2026-12-12',
      createdAt: now,
      deletedAt: now.subtract(Duration(days: days)),
    );
    final data = AppData(
      entries: [
        deleted('recent', 1),
        deleted('boundary', 30),
        deleted('expired', 31),
      ],
    );
    final db = await openMemoryDatabase(seed: data);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
      ],
    );
    addTearDown(container.dispose);

    final initial = container.read(appDataProvider);
    expect(initial.entries.map((entry) => entry.id), ['recent']);
    await container.read(appDataProvider.notifier).pendingWrites;
    final stored = await EntriesRepository(db).all();
    expect(stored.map((entry) => entry.id), ['recent']);

    container.read(appDataProvider.notifier).restoreEntry('recent');
    expect(container.read(appDataProvider).entries.single.isDeleted, isFalse);
    await container.read(appDataProvider.notifier).pendingWrites;
    final restored = (await EntriesRepository(db).all()).single;
    expect(restored.isDeleted, isFalse);
  });

  test(
    'Date refresh advances the day and expires trash without restart',
    () async {
      var now = DateTime(2026, 12, 15, 23, 59);
      final data = AppData(
        entries: [
          MemoryEntry(
            id: 'expiring',
            day: '2026-12-12',
            createdAt: now,
            deletedAt: now
                .subtract(trashRetention)
                .add(const Duration(minutes: 2)),
          ),
        ],
      );
      final db = await openMemoryDatabase(seed: data);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      try {
        expect(container.read(appDataProvider).entries, hasLength(1));
        expect(container.read(todayProvider).day, 15);

        now = now.add(const Duration(minutes: 3));
        container.read(todayProvider.notifier).refresh();
        await container.read(appDataProvider.notifier).pendingWrites;

        expect(container.read(todayProvider).day, 16);
        expect(container.read(appDataProvider).entries, isEmpty);
        expect(await EntriesRepository(db).all(), isEmpty);
      } finally {
        container.dispose();
      }
    },
  );

  test(
    'Startup trash purge keeps the cutoff captured when state was built',
    () async {
      var now = DateTime.utc(2026, 12, 15, 12);
      final data = AppData(
        entries: [
          MemoryEntry(
            id: 'boundary',
            day: '2026-12-12',
            createdAt: DateTime.utc(2026, 1, 1),
            deletedAt: now.subtract(trashRetention),
          ),
          MemoryEntry(
            id: 'kept',
            day: '2026-12-12',
            createdAt: DateTime.utc(2026, 1, 1),
            deletedAt: now
                .subtract(trashRetention)
                .add(const Duration(minutes: 30)),
          ),
        ],
      );
      final db = await openMemoryDatabase(seed: data);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(appDataProvider).entries.map((entry) => entry.id), [
        'kept',
      ]);
      now = now.add(const Duration(hours: 1));
      await container.read(appDataProvider.notifier).pendingWrites;

      expect(container.read(appDataProvider).entries.map((entry) => entry.id), [
        'kept',
      ]);
      final stored = await EntriesRepository(db).all();
      expect(stored.map((entry) => entry.id), ['kept']);
    },
  );

  test('Journal export falls back to readable labels, not profile ids', () {
    final journal = buildJournal(AppData.seed());
    expect(journal, isNot(contains(localProfileId)));
    expect(journal, isNot(contains(localPartnerProfileId)));
    expect(journal, contains('- Author: You'));
    expect(journal, contains('Partner'));
  });

  test('Export ZIP contains data, journal and photos', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-export-test');
    final originalProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _ExportPathProvider(temp.path);
    addTearDown(() {
      PathProviderPlatform.instance = originalProvider;
      temp.deleteSync(recursive: true);
    });

    final data = AppData(
      profiles: const [
        Profile(id: localProfileId, displayName: 'Alexandru'),
        Profile(id: localPartnerProfileId, displayName: 'Ioana'),
      ],
      entries: [
        MemoryEntry(
          id: 'memory',
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'A day to remember.',
          photos: [
            base64Encode(const [1, 2, 3]),
          ],
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      ],
      perspectives: const [
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'My perspective.',
        ),
      ],
    );

    final path = await saveExportFile(data.encode(), data, false);
    final archive = ZipDecoder().decodeBytes(File(path!).readAsBytesSync());
    final files = {for (final file in archive.files) file.name: file};

    expect(
      files.keys,
      containsAll(['data.json', 'journal.md', 'media/2026-12-12/memory-0.jpg']),
    );
    expect(utf8.decode(files['data.json']!.content), data.encode());
    final journal = utf8.decode(files['journal.md']!.content);
    expect(journal, contains('A day to remember.'));
    expect(journal, contains('My perspective.'));
    expect(journal, contains('- Author: Alexandru'));
    expect(journal, contains('Ioana'));
    expect(journal, isNot(contains(localProfileId)));
    expect(journal, isNot(contains(localPartnerProfileId)));
    expect(files['media/2026-12-12/memory-0.jpg']!.content, [1, 2, 3]);
  });
}

class _ExportPathProvider extends PathProviderPlatform {
  _ExportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}
