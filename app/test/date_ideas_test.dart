import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/date_ideas_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/outbox_reader.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _ideaId = 'dddddddd-0000-4000-8000-000000000055';
const _otherId = 'dddddddd-0000-4000-8000-000000000056';

final _now = DateTime.utc(2026, 12, 12, 12);

DateIdea _idea({String id = _ideaId, String title = 'Picnic'}) =>
    DateIdea(id: id, title: title, createdAt: _now);

void main() {
  group('sync', () {
    late AppDatabase db;
    late FakeRemote remote;
    late DateIdeasRepository ideas;
    late SyncQueueRepository queue;
    late SyncEngine engine;

    setUp(() async {
      db = await openMemoryDatabase();
      await confirmPairing(db);
      remote = FakeRemote();
      ideas = DateIdeasRepository(db);
      queue = SyncQueueRepository(db);
      engine = SyncEngine(
        database: db,
        remote: remote,
        connectivity: FakeConnectivity(),
        clock: () => _now,
        random: Random(1),
      );
      addTearDown(engine.dispose);
      await engine.pull();
    });

    Future<void> keep() =>
        queue.detachContent({DateIdeasRepository.entityType});

    test('an idea is sent, then edited', () async {
      await ideas.save(_idea());
      await engine.pull();
      expect((remote.attempts.single as DateIdeaUpsert).isEdit, isFalse);

      await ideas.save(_idea().copyWith(plannedDate: '2026-12-31'));
      await engine.pull();

      expect((remote.attempts.last as DateIdeaUpsert).isEdit, isTrue);
      expect(remote.remoteDateIdeas[_ideaId]!.plannedDate, '2026-12-31');
      expect(await queue.pending(), isEmpty);
      expect(
        (await loadSyncOverview(db, const {})).dateIdeas[_ideaId],
        SyncItemState.synced,
      );
    });

    test('the partner’s ideas arrive, change and leave', () async {
      remote.remoteDateIdeas[_ideaId] = _idea();
      await engine.pull();
      expect((await ideas.all()).single.title, 'Picnic');

      remote.remoteDateIdeas[_ideaId] = _idea().copyWith(
        status: DateIdeaStatus.done,
      );
      await engine.pull();
      expect((await ideas.all()).single.isDone, isTrue);

      remote.remoteDateIdeas.clear();
      await engine.pull();
      expect(await ideas.all(), isEmpty);
    });

    test('a deletion made offline is sent', () async {
      await ideas.save(_idea());
      await engine.pull();

      await ideas.delete(_ideaId);
      await engine.pull();

      expect(remote.remoteDateIdeas, isEmpty);
      expect(await ideas.all(), isEmpty);
      expect(await queue.pending(), isEmpty);
    });

    test('an idea deleted before it was sent never appears', () async {
      await ideas.save(_idea());
      await ideas.delete(_ideaId);

      await engine.pull();

      expect(remote.remoteDateIdeas, isEmpty);
      expect(await queue.pending(), isEmpty);
    });

    test('a stale edit does not bring back a deleted idea', () async {
      await ideas.save(_idea());
      await engine.pull();
      remote.remoteDateIdeas.clear();
      await ideas.save(_idea(title: 'edited offline'));

      await engine.pull();
      await engine.pull();

      expect(remote.remoteDateIdeas, isEmpty);
      expect(await ideas.all(), isEmpty);
    });

    test('a kept idea survives a pull and keeps its edits here', () async {
      await ideas.save(_idea());
      await engine.pull();
      await keep();
      remote.remoteDateIdeas.clear();

      await ideas.save(_idea(title: 'only here'));
      await ideas.save(_idea(id: _otherId, title: 'shared'));
      await engine.pull();

      expect((await ideas.all()).map((idea) => idea.title), [
        'only here',
        'shared',
      ]);
      expect(remote.remoteDateIdeas.keys, [_otherId]);
    });

    test('a kept idea the server holds is still deleted there', () async {
      await ideas.save(_idea());
      await engine.pull();
      await keep();

      await ideas.delete(_ideaId);
      await engine.pull();

      expect(remote.remoteDateIdeas, isEmpty);
      expect(await queue.pending(), isEmpty);
    });

    test('a kept idea that was never sent is removed quietly', () async {
      await ideas.save(_idea());
      await queue.keepOnDevice(contentEntityTypes);

      await ideas.delete(_ideaId);
      await engine.pull();

      expect(remote.attempts, isEmpty);
      expect(await queue.pending(), isEmpty);
    });

    test('a device-only idea stays on this device', () async {
      await ideas.save(_idea(), queue: false);

      await ideas.save(_idea(title: 'edited'));
      await engine.pull();
      await ideas.delete(_ideaId);
      await engine.pull();

      expect(remote.attempts, isEmpty);
      expect(await queue.pending(), isEmpty);
    });

    test('a re-sent idea is kept after the upload is confirmed', () async {
      await ideas.save(_idea());
      await db
          .update(db.dateIdeas)
          .write(const DateIdeasCompanion(wasPushed: Value(false)));

      await engine.pull();

      expect((await db.select(db.dateIdeas).getSingle()).wasPushed, isTrue);
    });
  });

  test('export lists ideas and the journal describes them', () {
    final data = AppData(
      dateIdeas: [_idea().copyWith(plannedDate: '2026-12-31')],
    );

    expect(buildExportData(data), contains('"title":"Picnic"'));
    expect(buildJournal(data), contains('- Planned: 2026-12-31'));
  });

  testWidgets('an idea is added, picked at random and planned', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const seed = AppData(welcomeSeen: true, viewYear: 2026, viewMonth: 12);
    late AppDatabase db;
    await tester.runAsync(() async {
      db = await openMemoryDatabase(seed: seed);
    });
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(seed),
        clockProvider.overrideWithValue(() => _now),
      ],
    );
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => container.read(appDataProvider.notifier).pendingWrites,
      );
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const LovelyApp()),
    );
    await settle();
    container.read(routerProvider).go('/dates');
    await settle();

    await tester.tap(find.text('Add an idea'));
    await settle();
    await tester.enterText(find.byType(TextField).first, '\u{1F600}' * 200);
    expect(
      tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!
          .text
          .runes,
      hasLength(maxDateIdeaTitleLength),
    );
    await tester.enterText(find.byType(TextField).first, '  Picnic ');
    await settle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(find.text('Picnic'), findsOneWidget);

    await tester.tap(find.text('Pick at random'));
    await settle();
    expect(find.text('How about this?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Plan it'));
    await settle();
    await tester.tap(find.text('OK'));
    await settle();
    expect(find.textContaining('Planned for'), findsOneWidget);

    container.read(routerProvider).go('/day/2026-12-12');
    await settle();
    expect(find.text('Planned date ideas'), findsOneWidget);
    expect(find.text('Picnic'), findsOneWidget);

    container.read(routerProvider).go('/');
    await settle();
    expect(find.bySemanticsLabel(RegExp('Date idea')), findsOneWidget);

    container.read(routerProvider).go('/dates');
    await settle();
    await tester.tap(find.byTooltip('Mark as done'));
    await settle();
    expect(find.text('Done'), findsOneWidget);

    late AppData? stored;
    await tester.runAsync(() async => stored = await loadAppData(db));
    expect(stored!.dateIdeas.single.title, 'Picnic');
    expect(stored!.dateIdeas.single.plannedDate, '2026-12-12');
    expect(stored!.dateIdeas.single.isDone, isTrue);

    await tester.tap(find.byTooltip('Delete idea'));
    await settle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete idea'));
    await settle();
    expect(find.text('Picnic'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
