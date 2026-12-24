import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/sync/sync_config.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_providers.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _paused = AppException(AppErrorCode.backendUnreachable);

final _entry = MemoryEntry(
  id: 'eeeeeeee-0000-4000-8000-000000000001',
  day: '2026-12-12',
  authorId: localProfileId,
  body: 'written while paused',
  createdAt: DateTime.utc(2026, 12, 12),
);

void main() {
  late AppDatabase db;
  late FakeRemote remote;

  SyncEngine engineFor({SyncConfig config = const SyncConfig()}) {
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: FakeConnectivity(),
      config: config,
      random: Random(1),
    );
    addTearDown(engine.dispose);
    return engine;
  }

  group('engine', () {
    setUp(() async {
      db = await openMemoryDatabase();
      remote = FakeRemote();
    });

    test('keeps the outbox while paused and syncs after restore', () async {
      final outbox = SyncQueueRepository(db);
      await EntriesRepository(db).save(_entry);
      remote
        ..before = ((_) async => throw _paused)
        ..pullFailure = _paused;
      final engine = engineFor();

      await engine.pull();

      expect(engine.unreachable.value, isTrue);
      expect(await outbox.pending(), isNotEmpty);
      expect(remote.server, isEmpty);

      remote
        ..before = null
        ..pullFailure = null;
      await engine.resume();

      expect(engine.unreachable.value, isFalse);
      expect(await outbox.pending(), isEmpty);
      expect(remote.server, contains(_entry.id));
    });

    test('a request that times out counts as unreachable', () async {
      await EntriesRepository(db).save(_entry);
      remote.before = (_) => Completer<void>().future;
      final engine = engineFor(
        config: const SyncConfig(requestTimeout: Duration(milliseconds: 10)),
      );

      await engine.push();

      expect(engine.unreachable.value, isTrue);
    });

    test('a refused push is not reported as unreachable', () async {
      await EntriesRepository(db).save(_entry);
      remote.before = (_) async =>
          throw const AppException(AppErrorCode.permissionDenied);
      final engine = engineFor();

      await engine.push();

      expect(engine.unreachable.value, isFalse);
    });

    test('signing out clears the unreachable state', () async {
      remote.pullFailure = _paused;
      final engine = engineFor();
      await engine.pull();

      remote.currentSession = null;
      await engine.pull();

      expect(engine.unreachable.value, isFalse);
    });
  });

  for (final (locale, banner, dismiss, add) in [
    (
      'en',
      'Cloud sync paused; your memories are safe on this device.',
      'Dismiss',
      '+ Add memory',
    ),
    (
      'ro',
      'Sincronizarea în cloud este în pauză; amintirile tale sunt în siguranță pe acest dispozitiv.',
      'Închide',
      '+ Adaugă amintire',
    ),
  ]) {
    testWidgets('shows a calm banner until restored in $locale', (
      tester,
    ) async {
      final data = AppData(locale: locale, welcomeSeen: true);
      db = await openMemoryDatabase(seed: data);
      remote = FakeRemote()..pullFailure = _paused;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            syncRemoteProvider.overrideWithValue(remote),
            connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(banner), findsOneWidget);
      expect(find.text(add), findsOneWidget);

      remote.pullFailure = null;
      remote.sessions.add(null);
      await tester.pumpAndSettle();
      expect(find.text(banner), findsNothing);

      remote.pullFailure = _paused;
      remote.sessions.add(null);
      await tester.pumpAndSettle();
      await tester.tap(find.text(dismiss));
      await tester.pumpAndSettle();
      expect(find.text(banner), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
