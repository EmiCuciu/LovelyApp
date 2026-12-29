@Tags(['benchmark'])
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/memory_search.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/calendar_screen.dart';

import 'performance_seed.dart';

const _runs = 5;

void _report(String name, List<int> micros) {
  micros.sort();
  debugPrint(
    '${name.padRight(34)} ${(micros[micros.length ~/ 2] / 1000).toStringAsFixed(1)} ms',
  );
}

Future<void> _time(String name, Future<void> Function() body) async {
  final micros = <int>[];
  for (var i = 0; i < _runs; i++) {
    final watch = Stopwatch()..start();
    await body();
    micros.add(watch.elapsedMicroseconds);
  }
  _report(name, micros);
}

void main() {
  test('data layer with three years of memories', () async {
    final directory = Directory.systemTemp.createTempSync('lovely-perf');
    addTearDown(() => directory.deleteSync(recursive: true));
    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/lovely.sqlite')),
    );
    addTearDown(db.close);
    await seedYears(db);
    final entries = EntriesRepository(db);
    final today = DateTime(2026, 12, 29);
    late AppData data;

    await _time('load app data (cold start)', () async {
      data = (await loadAppData(db))!;
    });
    await _time('prune media (cold start)', MediaLibrary(db).prune);
    await _time('sync overview (every write)', () async {
      await loadSyncOverview(db, const {});
    });
    await _time('read one entry', () => entries.byIds(['entry-7']));
    var edit = 0;
    await _time('save one edited entry', () {
      final entry = data.entries.firstWhere((e) => e.id == 'entry-7');
      return entries.save(entry.copyWith(body: 'edit ${edit++}'));
    });
    await _time('empty trash purge (after pull)', () {
      return entries.purgeTrash(today);
    });
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _time('schedule notifications', () async {
      buildScheduledNotifications(data, now: today, l10n: l10n);
    });
    late List<MemoryDocument> index;
    await _time('build memory search index', () async {
      index = buildMemoryIndex(
        entries: data.entries,
        perspectives: data.perspectives,
        openedCapsuleIds: data.openedCapsules,
        today: today,
        currentUserId: 'local',
        localizeText: (text, _) => text,
        localizeTitle: (text, _) => text,
      );
    });
    await _time('search keystroke', () async {
      searchMemories(index, const MemoryFilters(query: 'river'), 'local');
    });
    expect(data.entries, hasLength(seedEntryCount));
  });

  testWidgets('calendar month changes with three years of memories', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    late AppData data;
    await tester.runAsync(() async {
      await seedYears(db);
      data = (await loadAppData(db))!.copyWith(viewYear: 2024, viewMonth: 1);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CalendarScreen()),
        ),
      ),
    );
    final micros = <int>[];
    for (var month = 0; month < 36; month++) {
      await tester.tap(find.byIcon(Icons.chevron_right));
      final watch = Stopwatch()..start();
      await tester.pump();
      micros.add(watch.elapsedMicroseconds);
    }
    _report('calendar month change frame', micros);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(db.close);
  });
}
