import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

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

  late FakeConnectivity connectivity;

  SyncEngine engineFor({SyncConfig config = const SyncConfig()}) {
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: connectivity,
      config: config,
      random: Random(1),
    );
    addTearDown(engine.dispose);
    return engine;
  }

  group('engine', () {
    setUp(() async {
      db = await openMemoryDatabase();
      await confirmPairing(db);
      remote = FakeRemote();
      connectivity = FakeConnectivity();
    });

    test('one failure is not enough to report a pause', () async {
      remote.pullFailure = _paused;
      final engine = engineFor();

      await engine.pull();
      expect(engine.unreachable.value, isFalse);
      await engine.pull();

      expect(engine.unreachable.value, isTrue);
    });

    test('going offline clears the pause and offline failures', () async {
      remote.pullFailure = _paused;
      final engine = engineFor();
      await engine.pull();
      await engine.pull();

      connectivity.online = false;
      await engine.pull();

      expect(engine.unreachable.value, isFalse);
    });

    test('a failure that lands while offline is not counted', () async {
      remote.pullFailure = _paused;
      remote.onSession = () => connectivity.online = false;
      final engine = engineFor();
      await engine.pull();
      connectivity.online = true;
      await engine.pull();

      expect(engine.unreachable.value, isFalse);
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

      remote.pullFailure = TimeoutException('slow');
      await engine.resume();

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
      await engine.pull();
      expect(engine.unreachable.value, isTrue);

      remote.currentSession = null;
      await engine.pull();

      expect(engine.unreachable.value, isFalse);
    });
  });

  for (final (locale, banner, dismiss) in [
    (
      'en',
      'Cloud sync paused; your memories are safe on this device.',
      'Dismiss',
    ),
    (
      'ro',
      'Sincronizarea în cloud este în pauză; amintirile tale sunt în siguranță pe acest dispozitiv.',
      'Închide',
    ),
  ]) {
    for (final size in const [
      Size(360, 740),
      Size(412, 915),
      Size(1280, 800),
    ]) {
      testWidgets('banner leaves adding usable in $locale at $size', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final data = AppData(locale: locale, welcomeSeen: true);
        db = await openMemoryDatabase(seed: data);
        await confirmPairing(db);
        remote = FakeRemote()..pullFailure = _paused;
        final connectivity = FakeConnectivity();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              initialAppDataProvider.overrideWithValue(data),
              syncRemoteProvider.overrideWithValue(remote),
              connectivityMonitorProvider.overrideWithValue(connectivity),
            ],
            child: const LovelyApp(),
          ),
        );
        Future<void> fail() async {
          remote.sessions.add(null);
          await tester.pumpAndSettle();
        }

        await tester.pumpAndSettle();
        expect(find.text(banner), findsNothing);
        await fail();
        expect(find.text(banner), findsOneWidget);
        expect(find.byType(FloatingActionButton).hitTestable(), findsOneWidget);
        expect(find.text(dismiss).hitTestable(), findsOneWidget);

        connectivity.set(false);
        await tester.pumpAndSettle();
        expect(find.text(banner), findsNothing);

        remote.pullFailure = null;
        connectivity.set(true);
        await tester.pumpAndSettle();
        remote.pullFailure = _paused;
        await fail();
        await fail();
        await tester.tap(find.text(dismiss));
        await tester.pumpAndSettle();
        expect(find.text(banner), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }
  }
}
