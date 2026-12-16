import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_io.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Lovely renders calendar with seeded demo data', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Calendar'), findsWidgets);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsWidgets);

    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    expect(find.text('Start exploring'), findsNothing);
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
    SharedPreferences.setMockInitialValues({storageKey: data.encode()});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final initial = container.read(appDataProvider);
    expect(initial.entries.map((entry) => entry.id), ['recent']);

    container.read(appDataProvider.notifier).restoreEntry('recent');
    expect(container.read(appDataProvider).entries.single.isDeleted, isFalse);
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
      SharedPreferences.setMockInitialValues({storageKey: data.encode()});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(appDataProvider).entries, hasLength(1));
      expect(container.read(todayProvider).day, 15);

      now = now.add(const Duration(minutes: 3));
      container.read(todayProvider.notifier).refresh();

      expect(container.read(todayProvider).day, 16);
      expect(container.read(appDataProvider).entries, isEmpty);
      expect(AppData.decode(prefs.getString(storageKey)!).entries, isEmpty);
    },
  );

  test('Export ZIP contains data, journal and photos', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-export-test');
    final originalProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _ExportPathProvider(temp.path);
    addTearDown(() {
      PathProviderPlatform.instance = originalProvider;
      temp.deleteSync(recursive: true);
    });

    final data = AppData(
      entries: [
        MemoryEntry(
          id: 'memory',
          day: '2026-12-12',
          body: 'A day to remember.',
          photos: [
            base64Encode(const [1, 2, 3]),
          ],
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      ],
      perspectives: const [
        Perspective(day: '2026-12-12', author: 'Alex', body: 'My perspective.'),
      ],
    );

    final path = await saveExportFile(data.encode(), data);
    final archive = ZipDecoder().decodeBytes(File(path).readAsBytesSync());
    final files = {for (final file in archive.files) file.name: file};

    expect(
      files.keys,
      containsAll(['data.json', 'journal.md', 'media/2026-12-12-memory-0.jpg']),
    );
    expect(utf8.decode(files['data.json']!.content), data.encode());
    expect(
      utf8.decode(files['journal.md']!.content),
      contains('A day to remember.'),
    );
    expect(
      utf8.decode(files['journal.md']!.content),
      contains('My perspective.'),
    );
    expect(files['media/2026-12-12-memory-0.jpg']!.content, [1, 2, 3]);
  });
}

class _ExportPathProvider extends PathProviderPlatform {
  _ExportPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}
