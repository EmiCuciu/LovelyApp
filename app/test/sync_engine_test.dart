import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/converters.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/couple_profile_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/profiles_repository.dart';
import 'package:lovely_app/data/repositories/settings_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/outbox_reader.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/data/sync/sync_config.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

final _pixel = base64Encode(img.encodePng(img.Image(width: 4, height: 4)));
const _first = 'eeeeeeee-0000-4000-8000-000000000001';
const _second = 'eeeeeeee-0000-4000-8000-000000000002';

MemoryEntry _entry(
  String id, {
  String body = 'hello',
  String authorId = localProfileId,
  String? bodyKey,
  List<String> photos = const [],
}) => MemoryEntry(
  id: id,
  day: '2026-12-12',
  authorId: authorId,
  body: body,
  bodyKey: bodyKey,
  photos: photos,
  createdAt: DateTime.utc(2026, 12, 12),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late FakeRemote remote;
  late FakeConnectivity connectivity;
  late EntriesRepository entries;
  late SyncQueueRepository outbox;
  late DateTime now;

  SyncEngine engineFor(
    AppDatabase database, {
    SyncConfig config = const SyncConfig(),
    DateTime Function()? clock,
  }) {
    final engine = SyncEngine(
      database: database,
      remote: remote,
      connectivity: connectivity,
      config: config,
      clock: clock ?? () => now,
      random: Random(1),
    );
    addTearDown(engine.dispose);
    return engine;
  }

  Future<String> syncStateOf(String id) async =>
      (await db.select(db.memoryEntries).get())
          .singleWhere((row) => row.id == id)
          .syncState;

  Future<SyncItemState?> stateOf(String id) async =>
      (await loadSyncOverview(db, const {})).entries[id];

  setUp(() async {
    db = await openMemoryDatabase();
    await confirmPairing(db);
    remote = FakeRemote();
    connectivity = FakeConnectivity();
    entries = EntriesRepository(db);
    outbox = SyncQueueRepository(db);
    now = DateTime.utc(2026, 12, 24, 12);
  });

  test('a local write is rolled back when it cannot be queued', () async {
    await db.customStatement(
      'CREATE TRIGGER reject_outbox BEFORE INSERT ON sync_operations '
      "BEGIN SELECT RAISE(ABORT, 'no'); END",
    );

    await expectLater(entries.save(_entry(_first)), throwsA(anything));

    expect(await entries.all(), isEmpty);
    expect(await db.select(db.entryBodies).get(), isEmpty);
  });

  test('pushes entry and body as one mutation and only then synced', () async {
    await entries.save(_entry(_first));
    expect(await stateOf(_first), SyncItemState.savedOnDevice);

    await engineFor(db).push();

    final sent = remote.attempts.single as EntryUpsert;
    expect(sent.id, _first);
    expect(sent.body, 'hello');
    expect(await outbox.pending(), isEmpty);
    expect(await syncStateOf(_first), SyncStates.synced);
    expect(await stateOf(_first), SyncItemState.synced);
  });

  test('is syncing, not synced, until the server acknowledges', () async {
    await entries.save(_entry(_first));
    final gate = Completer<void>();
    remote.before = (_) => gate.future;
    final engine = engineFor(db);

    final push = engine.push();
    await eventually(() => remote.attempts.isNotEmpty);

    final overview = await loadSyncOverview(db, engine.inFlight.value);
    expect(overview.entries[_first], SyncItemState.syncing);
    expect(await syncStateOf(_first), SyncStates.pending);

    gate.complete();
    await push;
    expect(engine.inFlight.value, isEmpty);
  });

  test('a photo waiting for upload keeps the entry from synced', () async {
    await SettingsRepository(db).setWifiOnlyUploads(true, const AppSettings());
    connectivity.unmetered = false;
    await entries.save(_entry(_first, photos: [_pixel]));

    await engineFor(db).push();

    expect(remote.server, contains(_first));
    expect(await stateOf(_first), SyncItemState.savedOnDevice);
  });

  group('retry', () {
    test('backs off, persists the schedule and succeeds later', () async {
      await entries.save(_entry(_first));
      remote.before = (_) async => throw StateError('network');
      final engine = engineFor(db);

      await engine.push();
      final failed = (await outbox.pending()).single;
      expect(failed.attemptCount, 1);
      expect(failed.failure, isNull);
      expect(failed.nextAttemptAt!.isAfter(now), isTrue);

      await engine.push();
      expect(remote.attempts, hasLength(1));

      remote.before = null;
      now = now.add(const Duration(minutes: 10));
      await engine.push();
      expect(remote.attempts, hasLength(2));
      expect(await outbox.pending(), isEmpty);
    });

    test('retries on its own timer', () async {
      await entries.save(_entry(_first));
      remote.before = (_) async {
        if (remote.attempts.length == 1) throw StateError('network');
      };

      await engineFor(
        db,
        config: const SyncConfig(baseDelay: Duration(milliseconds: 20)),
        clock: DateTime.now,
      ).push();

      await eventually(() async => (await outbox.pending()).isEmpty);
      expect(remote.attempts, hasLength(2));
    });

    test('a request that never answers times out and is retried', () async {
      await entries.save(_entry(_first));
      remote.before = (_) => Completer<void>().future;

      await engineFor(
        db,
        config: const SyncConfig(requestTimeout: Duration(milliseconds: 20)),
      ).push();

      expect((await outbox.pending()).single.attemptCount, 1);
    });

    test('the delay doubles, jitters and is capped', () {
      const config = SyncConfig(
        baseDelay: Duration(seconds: 2),
        maxDelay: Duration(seconds: 20),
      );
      final random = Random(7);

      for (final (attempt, seconds) in [(1, 2), (2, 4), (3, 8), (9, 20)]) {
        final delays = [
          for (var i = 0; i < 50; i++) config.retryDelay(attempt, random),
        ];
        for (final delay in delays) {
          expect(delay.inMilliseconds, greaterThanOrEqualTo(seconds * 500));
          expect(delay.inMilliseconds, lessThanOrEqualTo(seconds * 1000));
        }
        expect(delays.toSet().length, greaterThan(1));
      }
    });
  });

  group('idempotency', () {
    test('a lost acknowledgement resends the same id', () async {
      await entries.save(_entry(_first));
      remote.after = (_) async => throw StateError('connection dropped');
      final engine = engineFor(db);
      await engine.push();

      remote.after = null;
      await engine.resume();

      expect(remote.attempts.map((m) => m.id), [_first, _first]);
      expect(remote.server, hasLength(1));
      expect(await outbox.pending(), isEmpty);
    });

    test('local ids that are not UUIDs map to one stable server id', () async {
      await entries.save(_entry('note-1'));
      final engine = engineFor(db);
      await engine.push();
      await entries.save(_entry('note-1', body: 'again'));
      await engine.push();

      const session = SyncSession(userId: testUserId, coupleId: testCoupleId);
      final expected = serverEntityId('note-1', session);
      expect(remote.attempts.map((m) => m.id), [expected, expected]);
      expect(expected, isNot('note-1'));
    });

    test('partners editing the same seed row get different ids', () {
      const mine = SyncSession(userId: testUserId, coupleId: testCoupleId);
      const theirs = SyncSession(userId: _second, coupleId: testCoupleId);

      expect(
        serverEntityId('seed-note', mine),
        isNot(serverEntityId('seed-note', theirs)),
      );
    });
  });

  group('ordering', () {
    test('sends the oldest entity first, one request at a time', () async {
      await entries.save(_entry(_second), now: now);
      await entries.save(
        _entry(_first),
        now: now.add(const Duration(seconds: 1)),
      );
      final engine = engineFor(db);

      await Future.wait([engine.push(), engine.push()]);

      expect(remote.attempts.map((m) => m.id), [_second, _first]);
      expect(remote.maxActive, 1);
    });

    test('several edits of one entity are sent once with the newest', () async {
      await entries.save(_entry(_first, body: 'one'));
      await entries.save(_entry(_first, body: 'two'));

      await engineFor(db).push();

      expect((remote.attempts.single as EntryUpsert).body, 'two');
      expect(await outbox.pending(), isEmpty);
    });

    test('a delete after an edit sends only the delete', () async {
      await entries.save(_entry(_first));
      await entries.deleteForever(_first);

      await engineFor(db).push();

      expect(remote.attempts.single, isA<EntryPurge>());
      expect(await outbox.pending(), isEmpty);
    });

    test('a delete stamped before the upsert is still sent last', () async {
      await entries.save(_entry(_first), now: now);
      await entries.deleteForever(
        _first,
        now: now.subtract(const Duration(hours: 1)),
      );

      await engineFor(db).push();

      expect(remote.attempts.single, isA<EntryPurge>());
      expect(await outbox.pending(), isEmpty);
    });

    test('an edit made during a push is sent afterwards', () async {
      await entries.save(_entry(_first, body: 'old'));
      final gate = Completer<void>();
      remote.before = (_) => gate.future;
      final engine = engineFor(db);
      final push = engine.push();
      await eventually(() => remote.attempts.isNotEmpty);

      await entries.save(_entry(_first, body: 'new'));
      unawaited(engine.push());
      remote.before = null;
      gate.complete();
      await push;
      await eventually(() async => (await outbox.pending()).isEmpty);

      expect(remote.attempts.map((m) => (m as EntryUpsert).body), [
        'old',
        'new',
      ]);
      expect(await syncStateOf(_first), SyncStates.synced);
    });

    test('one failing entity does not hold back the others', () async {
      await entries.save(_entry(_first));
      await entries.save(_entry(_second));
      remote.before = (mutation) async {
        if (mutation.id == _first) throw StateError('network');
      };

      await engineFor(db).push();

      expect(remote.server.keys, [_second]);
      expect((await outbox.pending()).single.entityId, _first);
    });
  });

  group('permanent failure', () {
    setUp(() async {
      await entries.save(_entry(_first));
      remote.before = (_) async =>
          throw const AppException(AppErrorCode.permissionDenied);
    });

    test('is parked and surfaced instead of retried', () async {
      final engine = engineFor(db);
      await engine.push();
      now = now.add(const Duration(days: 1));
      await engine.resume();

      expect(remote.attempts, hasLength(1));
      expect(await syncStateOf(_first), SyncStates.failed);
      final overview = await loadSyncOverview(db, const {});
      expect(overview.entries[_first], SyncItemState.needsAttention);
      expect(overview.failure, AppErrorCode.permissionDenied);
    });

    test('is sent again when the user asks', () async {
      final engine = engineFor(db);
      await engine.push();
      remote.before = null;

      await engine.retryFailed();

      expect(await stateOf(_first), SyncItemState.synced);
    });

    test('is sent again after the user edits the entry', () async {
      final engine = engineFor(db);
      await engine.push();
      remote.before = null;

      await entries.save(_entry(_first, body: 'fixed'));
      await engine.push();

      expect(await outbox.pending(), isEmpty);
      expect(await stateOf(_first), SyncItemState.synced);
    });

    test('a change to the partner entry is refused locally', () async {
      await db.delete(db.syncOperations).go();
      await entries.save(_entry(_second, authorId: localPartnerProfileId));

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
      expect(await stateOf(_second), SyncItemState.needsAttention);
    });
  });

  group('pausing', () {
    test('sends nothing offline and resumes on reconnect', () async {
      connectivity.online = false;
      final engine = engineFor(db);
      await engine.start();
      await entries.save(_entry(_first));
      await engine.push();
      expect(remote.attempts, isEmpty);
      expect((await outbox.pending()).single.attemptCount, 0);

      connectivity.set(true);

      await eventually(() async => (await outbox.pending()).isEmpty);
      expect(remote.server, contains(_first));
    });

    test('a new write is pushed without being asked', () async {
      await engineFor(db).start();

      await entries.save(_entry(_first));

      await eventually(() => remote.server.containsKey(_first));
    });

    test('waits for a signed-in couple member', () async {
      final session = remote.currentSession;
      remote.currentSession = null;
      await entries.save(_entry(_first));
      await engineFor(db).start();
      expect(remote.attempts, isEmpty);

      remote.currentSession = session;
      remote.sessions.add(null);

      await eventually(() => remote.server.containsKey(_first));
    });

    test('parks changes made under another couple', () async {
      await SyncAccount(
        db,
      ).claim(const SyncSession(userId: testUserId, coupleId: 'old-couple'));
      await entries.save(_entry(_first));

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
      expect(await syncStateOf(_first), SyncStates.failed);
      expect((await outbox.pending()).single.coupleId, 'old-couple');
    });

    test('keeps the queue of another account untouched', () async {
      await SyncAccount(db).claimUser('someone-else');
      await entries.save(_entry(_first));

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
      final operation = (await outbox.pending()).single;
      expect(operation.accountId, 'someone-else');
      expect(operation.failure, isNull);
    });

    test('sends changes made before the first sign-in', () async {
      await entries.save(_entry(_first));

      await engineFor(db).push();

      expect(remote.server, contains(_first));
    });

    test('a failing membership lookup is tried again', () async {
      await entries.save(_entry(_first));
      var lookups = 0;
      remote.onSession = () {
        if (lookups++ == 0) throw StateError('network');
      };

      await engineFor(
        db,
        config: const SyncConfig(baseDelay: Duration(milliseconds: 20)),
      ).push();

      await eventually(() => remote.server.containsKey(_first));
    });

    test('an expired session costs no attempt', () async {
      await entries.save(_entry(_first));
      await entries.save(_entry(_second));
      remote.before = (_) async =>
          throw const AppException(AppErrorCode.notAuthenticated);

      await engineFor(db).push();

      expect(remote.attempts, hasLength(1));
      expect((await outbox.pending()).map((op) => op.attemptCount), [0, 0]);
    });
  });

  group('seeded rows', () {
    MemoryEntry seeded(String id) =>
        AppData.seed().entries.singleWhere((entry) => entry.id == id);

    const plainNote = 'seed-2026-12-22-EntryKind.note-';
    const dateNight = 'seed-2026-12-08-EntryKind.milestone-milestoneDateNight';

    test('untouched demo content is never sent', () async {
      await replaceAll(db, AppData.seed());

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
      expect(await outbox.pending(), isEmpty);
    });

    test('a demo note with only a new visibility is not sent', () async {
      await entries.save(
        seeded(plainNote).copyWith(visibility: Visibility.private),
      );

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
    });

    test('a body written over a demo milestone is sent', () async {
      await entries.save(seeded(dateNight).copyWith(body: 'our table'));

      await engineFor(db).push();

      final sent = remote.attempts.single as EntryUpsert;
      expect(sent.body, 'our table');
      expect(sent.recurrence, 'monthly');
      expect(sent.id, isNot(dateNight));
    });

    test('clearing a pushed demo milestone reaches the server', () async {
      final engine = engineFor(db);
      await entries.save(seeded(dateNight).copyWith(body: 'our table'));
      await engine.push();

      await entries.save(
        seeded(dateNight).copyWith(body: '', visibility: Visibility.private),
      );
      await engine.push();

      final sent = remote.attempts.cast<EntryUpsert>();
      expect(sent, hasLength(2));
      expect(sent.last.body, '');
      expect(sent.last.visibility, Visibility.private);
    });

    test('a pushed demo note reverted to demo text is cleared', () async {
      final engine = engineFor(db);
      await entries.save(seeded(plainNote).copyWith(body: 'mine'));
      await engine.push();

      await entries.save(seeded(plainNote));
      await engine.push();

      expect(remote.attempts, hasLength(2));
      expect((remote.attempts.last as EntryUpsert).body, '');
    });

    test('a photo on a demo note does not carry its demo text', () async {
      await entries.save(
        seeded(plainNote).copyWith(photos: const ['cGhvdG8=']),
      );

      await engineFor(db).push();

      expect((remote.attempts.single as EntryUpsert).body, '');
    });
  });

  group('reset', () {
    test('keeps a pending purge and sends it before the reseed', () async {
      const id = 'seed-2026-12-22-EntryKind.note-';
      await entries.deleteForever(id);

      await replaceAll(db, AppData.seed());
      await engineFor(db).push();

      expect(remote.attempts.single, isA<EntryPurge>());
      expect(await outbox.pending(), isEmpty);
    });
  });

  group('what is sent', () {
    test('demo content stays on the device', () async {
      await entries.save(_entry(_first, bodyKey: 'demoSharedNote'));
      await entries.savePerspective(
        const Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'demo',
        ),
      );

      await engineFor(db).push();

      expect(remote.attempts, isEmpty);
      expect(await outbox.pending(), isEmpty);
      expect(await stateOf(_first), SyncItemState.savedOnDevice);
    });

    test('a ready perspective', () async {
      await entries.savePerspective(
        const Perspective(
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'mine',
          ready: true,
        ),
      );

      await engineFor(db).push();

      final sent = remote.attempts.single as PerspectiveUpsert;
      expect(sent.ready, isTrue);
      expect(sent.body, 'mine');
      final overview = await loadSyncOverview(db, const {});
      expect(
        overview.perspectives[('2026-12-12', localProfileId)],
        SyncItemState.synced,
      );
    });

    test('only the signed-in profile', () async {
      final profiles = ProfilesRepository(db);
      await profiles.save(const Profile(id: localProfileId));
      await profiles.save(const Profile(id: testUserId, displayName: 'Emi'));

      await engineFor(db).push();

      expect((remote.attempts.single as ProfileUpsert).displayName, 'Emi');
      expect(await outbox.pending(), isEmpty);
    });
  });

  group('profile and couple details', () {
    test('the edited device profile is sent as the signed-in one', () async {
      await ProfilesRepository(db).save(
        const Profile(id: localProfileId, displayName: 'Emi', avatar: 'a'),
      );

      await engineFor(db).push();

      final sent = remote.attempts.single as ProfileUpsert;
      expect((sent.id, sent.avatar), (testUserId, 'a'));
    });

    test('name and timezone are sent once set', () async {
      final couple = CoupleProfileRepository(db);
      await couple.saveDetails(name: 'Us', timezone: 'Europe/Bucharest');
      await couple.saveAnniversaryDate('2020-01-02');

      await engineFor(db).push();

      final sent = remote.attempts.single as CoupleUpsert;
      expect((sent.name, sent.timezone), ('Us', 'Europe/Bucharest'));
    });
  });

  test('killed mid-push, a restart loses and duplicates nothing', () async {
    final directory = Directory.systemTemp.createTempSync('lovely_outbox');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/lovely.sqlite');
    final before = AppDatabase(NativeDatabase(file));
    await confirmPairing(before);
    final writes = EntriesRepository(before);
    await writes.save(_entry(_first), now: now);
    await writes.save(
      _entry(_second),
      now: now.add(const Duration(seconds: 1)),
    );
    remote.after = (_) => Completer<void>().future;
    final killed = engineFor(before);
    unawaited(killed.push());
    await eventually(() => remote.server.isNotEmpty);
    killed.dispose();
    await before.close();

    remote.after = null;
    final reopened = AppDatabase(NativeDatabase(file));
    await confirmPairing(reopened);
    addTearDown(reopened.close);
    final queue = SyncQueueRepository(reopened);
    expect(await queue.pending(), hasLength(2));

    await engineFor(reopened).push();

    expect(remote.server.keys, unorderedEquals([_first, _second]));
    expect(await queue.pending(), isEmpty);
    expect(await EntriesRepository(reopened).all(), hasLength(2));
  });
}
