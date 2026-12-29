import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/responses_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _partnerId = '22222222-2222-4222-8222-222222222222';
const _entryId = 'eeeeeeee-0000-4000-8000-000000000054';
const _commentId = 'cccccccc-0000-4000-8000-000000000054';

final _now = DateTime.utc(2026, 12, 12, 12);

Comment _comment({String authorId = testUserId, String body = 'lovely'}) =>
    Comment(
      id: _commentId,
      entryId: _entryId,
      authorId: authorId,
      body: body,
      createdAt: _now,
    );

RemoteEntry _remoteEntry() => RemoteEntry(
  id: _entryId,
  authorId: _partnerId,
  localDate: '2026-12-12',
  createdAt: _now,
  updatedAt: _now,
  body: 'their day',
);

void main() {
  group('sync', () {
    late AppDatabase db;
    late FakeRemote remote;
    late ResponsesRepository responses;
    late SyncEngine engine;

    setUp(() async {
      db = await openMemoryDatabase();
      await confirmPairing(db);
      remote = FakeRemote()..rows[_entryId] = _remoteEntry();
      responses = ResponsesRepository(db);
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

    test('a comment and a heart are sent once and kept', () async {
      await responses.saveComment(_comment());
      await responses.setReaction(_entryId, testUserId, reacted: true);

      await engine.pull();

      expect(remote.remoteComments[_commentId]!.body, 'lovely');
      expect(remote.remoteReactions, hasLength(1));
      expect(await SyncQueueRepository(db).pending(), isEmpty);
      expect((await responses.comments()).single.body, 'lovely');
      expect(await responses.reactions(), hasLength(1));
    });

    test('removing them reaches the server', () async {
      await responses.saveComment(_comment());
      await responses.setReaction(_entryId, testUserId, reacted: true);
      await engine.pull();

      await responses.deleteComment(_commentId);
      await responses.setReaction(_entryId, testUserId, reacted: false);
      await engine.pull();

      expect(remote.remoteComments, isEmpty);
      expect(remote.remoteReactions, isEmpty);
      expect(await responses.comments(), isEmpty);
      expect(await responses.reactions(), isEmpty);
    });

    test('the partner’s responses arrive, change and leave', () async {
      remote.remoteComments[_commentId] = RemoteComment(
        id: _commentId,
        entryId: _entryId,
        authorId: _partnerId,
        body: 'first',
        createdAt: _now,
      );
      remote.remoteReactions['r'] = RemoteReaction(
        id: 'r',
        entryId: _entryId,
        authorId: _partnerId,
        createdAt: _now,
      );
      await engine.pull();
      expect((await responses.comments()).single.body, 'first');
      expect((await responses.reactions()).single.authorId, _partnerId);

      remote.remoteComments[_commentId] = RemoteComment(
        id: _commentId,
        entryId: _entryId,
        authorId: _partnerId,
        body: 'second',
        createdAt: _now,
      );
      await engine.pull();
      expect((await responses.comments()).single.body, 'second');

      remote.remoteComments.clear();
      remote.remoteReactions.clear();
      await engine.pull();
      expect(await responses.comments(), isEmpty);
      expect(await responses.reactions(), isEmpty);
    });

    test('responses leave with a memory that becomes hidden', () async {
      await responses.saveComment(_comment());
      await engine.pull();

      remote.hidden.add(_entryId);
      remote.remoteComments.clear();
      await engine.pull();

      expect(await responses.comments(), isEmpty);
      expect(await SyncQueueRepository(db).pending(), isEmpty);
    });

    test('a comment waits until its own memory was sent', () async {
      final entries = EntriesRepository(db);
      const ownId = 'eeeeeeee-0000-4000-8000-000000000055';
      await entries.save(
        MemoryEntry(
          id: ownId,
          day: '2026-12-12',
          authorId: testUserId,
          body: 'mine',
          createdAt: _now,
        ),
      );
      await responses.saveComment(
        Comment(
          id: _commentId,
          entryId: ownId,
          authorId: testUserId,
          body: 'note to us',
          createdAt: _now,
        ),
      );

      await engine.push();

      expect(remote.attempts.map((mutation) => mutation.runtimeType), [
        EntryUpsert,
        CommentUpsert,
      ]);
    });

    test('sending my heart leaves a device-only heart alone', () async {
      await responses.setReaction(
        _entryId,
        'restored-partner',
        reacted: true,
        queue: false,
      );
      await responses.setReaction(_entryId, testUserId, reacted: true);

      await engine.pull();
      await engine.pull();

      expect(await responses.reactions(), hasLength(2));
    });

    Future<void> keepEntry(String id) async {
      final queue = SyncQueueRepository(db);
      final operation = await queue.enqueue(
        entityType: EntriesRepository.entityType,
        entityId: id,
        operation: 'upsert',
      );
      await queue.recordFailure(operation.id, failure: keptOnDeviceFailure);
    }

    test('a kept heart does not hold back its memory', () async {
      await responses.setReaction(_entryId, testUserId, reacted: true);
      final queue = SyncQueueRepository(db);
      await queue.keepOnDevice({ResponsesRepository.reactionEntityType});
      await queue.enqueue(
        entityType: EntriesRepository.entityType,
        entityId: _entryId,
        operation: 'upsert',
      );

      expect(
        sendableOperations(await queue.pending()).single.entityType,
        EntriesRepository.entityType,
      );
    });

    test('a new heart replaces a kept one', () async {
      await responses.setReaction(_entryId, testUserId, reacted: true);
      await SyncQueueRepository(
        db,
      ).keepOnDevice({ResponsesRepository.reactionEntityType});
      await responses.setReaction(_entryId, testUserId, reacted: false);

      await engine.push();

      expect(await SyncQueueRepository(db).pending(), isEmpty);
    });

    test('a queued heart does not delay trash expiry', () async {
      await responses.setReaction(_entryId, testUserId, reacted: true);

      await (db.update(db.memoryEntries)).write(
        MemoryEntriesCompanion(deletedAt: Value(DateTime.utc(2026, 10, 1))),
      );
      await EntriesRepository(db).purgeTrash(DateTime.utc(2026, 11, 1));

      expect(await db.select(db.memoryEntries).get(), isEmpty);
    });

    test('responses on a memory kept on this device are not queued', () async {
      await keepEntry(_entryId);

      await responses.saveComment(_comment());
      await responses.setReaction(_entryId, testUserId, reacted: true);
      await responses.deleteComment(_commentId);

      expect(
        sendableOperations(await SyncQueueRepository(db).pending()),
        isEmpty,
      );
      expect(await responses.reactions(), hasLength(1));
    });

    test('responses on a memory that was never sent stay here', () async {
      await db
          .update(db.memoryEntries)
          .write(const MemoryEntriesCompanion(wasPushed: Value(false)));

      await responses.saveComment(_comment());
      await responses.setReaction(_entryId, testUserId, reacted: true);
      await engine.pull();

      expect(await SyncQueueRepository(db).pending(), isEmpty);
      expect(remote.attempts, isEmpty);
      expect(await responses.comments(), hasLength(1));
      expect(await responses.reactions(), hasLength(1));
    });

    test('responses on an unsent demo memory do not wait forever', () async {
      await db
          .update(db.memoryEntries)
          .write(const MemoryEntriesCompanion(wasPushed: Value(false)));
      final queue = SyncQueueRepository(db);
      final entryOperation = await queue.enqueue(
        entityType: EntriesRepository.entityType,
        entityId: _entryId,
        operation: 'upsert',
      );
      await responses.saveComment(_comment());
      await queue.acknowledge(entryOperation.id);

      await engine.pull();

      expect(await queue.pending(), isEmpty);
      expect(remote.attempts, isEmpty);
      expect(await responses.comments(), hasLength(1));
    });

    test('a stale edit does not bring back a deleted comment', () async {
      await responses.saveComment(_comment());
      await engine.pull();
      remote.remoteComments.clear();
      await responses.saveComment(_comment(body: 'edited offline'));

      await engine.pull();
      await engine.pull();

      expect((remote.attempts.last as CommentUpsert).isEdit, isTrue);
      expect(remote.remoteComments, isEmpty);
      expect(await responses.comments(), isEmpty);
    });

    test(
      'a sent comment and heart can be removed from a kept memory',
      () async {
        await responses.saveComment(_comment());
        await responses.setReaction(_entryId, testUserId, reacted: true);
        await engine.pull();
        final queue = SyncQueueRepository(db);
        await queue.detachContent({
          EntriesRepository.entityType,
          ResponsesRepository.commentEntityType,
          ResponsesRepository.reactionEntityType,
        });

        await queue.enqueue(
          entityType: ResponsesRepository.commentEntityType,
          entityId: _commentId,
          operation: 'upsert',
        );
        await queue.keepOnDevice({
          EntriesRepository.entityType,
          ResponsesRepository.commentEntityType,
          ResponsesRepository.reactionEntityType,
        });
        await responses.deleteComment(_commentId);
        await responses.setReaction(_entryId, testUserId, reacted: false);
        await engine.pull();
        await engine.pull();

        expect(remote.remoteComments, isEmpty);
        expect(remote.remoteReactions, isEmpty);
        expect(await responses.comments(), isEmpty);
        expect(await responses.reactions(), isEmpty);
      },
    );

    test('an edit on a kept memory stays on this device', () async {
      await responses.saveComment(_comment());
      await engine.pull();
      await keepEntry(_entryId);

      await responses.saveComment(_comment(body: 'only here'));
      await engine.pull();

      expect((await responses.comments()).single.body, 'only here');
      expect(remote.remoteComments[_commentId]!.body, 'lovely');
    });

    test('a refused edit needs attention', () async {
      await responses.saveComment(_comment());
      await engine.pull();
      remote.before = (_) async =>
          throw const AppException(AppErrorCode.permissionDenied);

      await responses.saveComment(_comment(body: 'too late'));
      await engine.push();

      final overview = await loadSyncOverview(db, const {});
      expect(overview.entries[_entryId], SyncItemState.needsAttention);
    });

    test('comments made before pairing are kept on this device', () async {
      await responses.saveComment(_comment());
      await SyncQueueRepository(
        db,
      ).keepOnDevice({ResponsesRepository.commentEntityType});

      await engine.pull();

      expect(remote.remoteComments, isEmpty);
      expect(await responses.comments(), hasLength(1));
    });
  });

  testWidgets('a partner memory can be hearted and commented on', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final seed = AppData(
      welcomeSeen: true,
      entries: [
        MemoryEntry(
          id: _entryId,
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'their day',
          createdAt: _now,
        ),
      ],
    );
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
    container.read(routerProvider).go('/day/2026-12-12');
    await settle();

    await tester.tap(find.byTooltip('Add a heart'));
    await settle();
    expect(find.byTooltip('Remove your heart'), findsOneWidget);
    expect(find.text('Hearts from You'), findsOneWidget);

    await tester.tap(find.text('Comment'));
    await settle();
    await tester.enterText(find.byType(TextField), '  so sweet ');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(find.text('so sweet'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit comment'));
    await settle();
    await tester.enterText(find.byType(TextField), '\u{1F600}' * 600);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text.runes,
      hasLength(maxCommentLength),
    );
    await tester.enterText(find.byType(TextField), 'even sweeter');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(find.text('even sweeter'), findsOneWidget);

    late AppData? stored;
    await tester.runAsync(() async => stored = await loadAppData(db));
    expect(stored!.comments.single.body, 'even sweeter');
    expect(stored!.reactions, hasLength(1));

    await tester.tap(find.byTooltip('Delete comment'));
    await settle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete comment'));
    await settle();
    expect(find.text('even sweeter'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
