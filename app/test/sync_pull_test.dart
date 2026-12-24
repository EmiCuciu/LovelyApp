import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/outbox_reader.dart';
import 'package:lovely_app/data/sync/sync_config.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _partnerId = '22222222-2222-4222-8222-222222222222';
const _first = 'eeeeeeee-0000-4000-8000-000000000001';
const _second = 'eeeeeeee-0000-4000-8000-000000000002';
const _view = 'eeeeeeee-0000-4000-8000-000000000003';

final _now = DateTime.utc(2026, 12, 24, 12);

RemoteEntry _row(
  String id, {
  String authorId = _partnerId,
  String? body = 'from server',
  String title = '',
  String kind = 'memory',
  Visibility visibility = Visibility.shared,
  String? sealedState,
  DateTime? revealedAt,
  DateTime? deletedAt,
  DateTime? purgedAt,
  DateTime? updatedAt,
  bool isMilestone = false,
}) => RemoteEntry(
  id: id,
  authorId: authorId,
  localDate: '2026-12-12',
  createdAt: DateTime.utc(2026, 12, 12),
  updatedAt: updatedAt ?? DateTime.utc(2026, 12, 20),
  kind: kind,
  visibility: visibility,
  sealedState: sealedState,
  revealedAt: revealedAt,
  deletedAt: deletedAt,
  purgedAt: purgedAt,
  body: body,
  title: title,
  isMilestone: isMilestone,
);

RemoteMilestone _milestone(
  String id, {
  String title = 'Renamed',
  DateTime? deletedAt,
  DateTime? purgedAt,
}) => RemoteMilestone(
  id: id,
  title: deletedAt == null ? title : '',
  localDate: '2026-12-12',
  createdAt: DateTime.utc(2026, 12, 12),
  updatedAt: DateTime.utc(2026, 12, 22),
  recurrence: 'yearly',
  deletedAt: deletedAt,
  purgedAt: purgedAt,
);

MemoryEntry _local(String id, {String body = 'mine', String? authorId}) =>
    MemoryEntry(
      id: id,
      day: '2026-12-12',
      authorId: authorId ?? testUserId,
      body: body,
      createdAt: DateTime.utc(2026, 12, 12),
    );

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late FakeConnectivity connectivity;
  late EntriesRepository entries;
  var pulled = 0;

  SyncEngine engineFor(
    AppDatabase database, {
    SyncConfig config = const SyncConfig(),
  }) {
    final engine = SyncEngine(
      database: database,
      remote: remote,
      connectivity: connectivity,
      config: config,
      clock: () => _now,
      random: Random(1),
      onPulled: () async => pulled++,
    );
    addTearDown(engine.dispose);
    return engine;
  }

  Future<MemoryEntry?> entry(String id, [EntriesRepository? from]) async =>
      (await (from ?? entries).all()).where((e) => e.id == id).firstOrNull;

  Future<void> park(String entityType, String entityId) async {
    final outbox = SyncQueueRepository(db);
    final operation = await outbox.enqueue(
      entityType: entityType,
      entityId: entityId,
      operation: 'upsert',
    );
    await outbox.recordFailure(operation.id, failure: 'permission_denied');
  }

  setUp(() async {
    db = await openMemoryDatabase();
    remote = FakeRemote();
    connectivity = FakeConnectivity();
    entries = EntriesRepository(db);
    pulled = 0;
  });

  test('a change on one device reaches the other through realtime', () async {
    final other = await openMemoryDatabase();
    final otherEntries = EntriesRepository(other);
    final listener = engineFor(other);
    await listener.start();
    remote.after = (mutation) async {
      final upsert = mutation as EntryUpsert;
      remote.rows[upsert.id] = _row(
        upsert.id,
        authorId: testUserId,
        body: upsert.body,
      );
      remote.realtime.add(null);
    };
    await entries.save(_local(_first, body: 'hello'));

    await engineFor(db).push();

    await eventually(
      () async => (await entry(_first, otherEntries))?.body == 'hello',
    );
    expect(await SyncQueueRepository(other).pending(), isEmpty);
  });

  test('a fresh install restores everything across pages', () async {
    remote.rows.addAll({
      _first: _row(
        _first,
        authorId: testUserId,
        visibility: Visibility.private,
        title: 'Day one',
        isMilestone: true,
      ),
      _second: _row(_second, kind: 'capsule'),
      _view: _row(
        _view,
        authorId: testUserId,
        kind: 'perspective',
        visibility: Visibility.sealed,
        sealedState: 'ready',
        body: 'my view',
      ),
    });
    remote.remoteProfiles = const [
      Profile(id: testUserId, displayName: 'Emi', locale: 'ro'),
      Profile(id: _partnerId, displayName: 'Vee'),
    ];
    remote.remoteCouple = const RemoteCouple(name: 'Us', timezone: 'UTC');

    await engineFor(db, config: const SyncConfig(pullPageSize: 1)).resume();

    final restored = await entry(_first);
    expect(restored!.kind, EntryKind.milestone);
    expect(restored.visibility, Visibility.private);
    expect(restored.body, 'from server');
    expect((await entry(_second))!.kind, EntryKind.capsule);
    final view = (await entries.perspectives()).single;
    expect(
      (view.body, view.ready, view.revealedEarly),
      ('my view', true, false),
    );
    expect(
      (await db.select(db.profiles).get()).map((row) => row.displayName),
      containsAll(['Emi', 'Vee']),
    );
    expect((await db.select(db.couples).getSingle()).name, 'Us');
    expect(await SyncQueueRepository(db).pending(), isEmpty);
    expect(pulled, 1);
  });

  test('the next pull starts from the cursor and changes nothing', () async {
    remote.rows[_first] = _row(_first);
    final engine = engineFor(db);
    await engine.pull();
    remote.cursors.clear();

    await engine.pull();

    expect(
      remote.cursors.first!.updatedAt,
      DateTime.utc(2026, 12, 20).subtract(const SyncConfig().pullOverlap),
    );
    expect(pulled, 1);
  });

  test('unsent local text survives and is pulled again later', () async {
    await entries.save(_local(_first, body: 'unsent'));
    remote.rows[_first] = _row(_first, authorId: testUserId);
    remote.rows[_second] = _row(_second, updatedAt: DateTime.utc(2026, 12, 21));
    remote.before = (_) async => throw const AppException(AppErrorCode.unknown);
    final engine = engineFor(db);

    await engine.pull();

    expect((await entry(_first))!.body, 'unsent');
    expect(await entry(_second), isNotNull);
    remote.cursors.clear();
    await engine.pull();
    expect(
      remote.cursors.first!.updatedAt.isBefore(DateTime.utc(2026, 12, 20)),
      isTrue,
    );
  });

  test('a purge removes the local copy for good', () async {
    remote.rows[_first] = _row(_first);
    final engine = engineFor(db);
    await engine.pull();

    remote.rows[_first] = _row(
      _first,
      body: null,
      deletedAt: _now,
      purgedAt: _now,
      updatedAt: _now,
    );
    await engine.pull();
    await engine.pull();

    expect(await entry(_first), isNull);
    expect(await db.select(db.entryBodies).get(), isEmpty);
    expect(await SyncQueueRepository(db).pending(), isEmpty);
  });

  test('an edit of a purged entry is parked with its text', () async {
    await entries.save(_local(_first, body: 'late edit'));
    remote.rows[_first] = _row(
      _first,
      authorId: testUserId,
      body: null,
      purgedAt: _now,
    );
    remote.before = (_) async =>
        throw const AppException(AppErrorCode.entryPurged);

    await engineFor(db).resume();

    expect((await entry(_first))!.body, 'late edit');
    final overview = await loadSyncOverview(db, const {});
    expect(overview.failure, AppErrorCode.entryPurged);
    expect(overview.entries[_first], SyncItemState.needsAttention);
  });

  test('a local permanent delete is not undone by a pull', () async {
    await entries.save(_local(_first));
    await entries.deleteForever(_first);
    remote.rows[_first] = _row(_first, authorId: testUserId);
    remote.before = (_) async => throw const AppException(AppErrorCode.unknown);

    await engineFor(db).pull();

    expect(await entry(_first), isNull);
  });

  test('partner entries that become hidden are removed', () async {
    remote.rows[_first] = _row(_first);
    remote.rows[_view] = _row(
      _view,
      kind: 'perspective',
      visibility: Visibility.sealed,
      sealedState: 'ready',
      body: null,
    );
    final engine = engineFor(db);
    await engine.pull();
    expect((await entries.perspectives()).single.body, '');

    remote.hidden.addAll([_first, _view]);
    await engine.pull();

    expect(await entry(_first), isNull);
    expect(await db.select(db.entryBodies).get(), isEmpty);
    expect(await entries.perspectives(), isEmpty);
  });

  test('a body revealed later arrives with the reveal', () async {
    remote.rows[_first] = _row(
      _first,
      visibility: Visibility.sealed,
      body: null,
    );
    final engine = engineFor(db);
    await engine.pull();
    expect((await entry(_first))!.body, '');

    remote.rows[_first] = _row(
      _first,
      visibility: Visibility.sealed,
      revealedAt: _now,
      updatedAt: _now,
      body: 'open now',
    );
    await engine.pull();

    expect((await entry(_first))!.body, 'open now');
  });

  test('an entry that becomes visible without a newer stamp arrives', () async {
    remote.rows[_first] = _row(_first, updatedAt: DateTime.utc(2026, 12, 1));
    remote.rows[_second] = _row(_second);
    remote.hidden.add(_first);
    final engine = engineFor(db);
    await engine.pull();

    remote.hidden.clear();
    await engine.pull();

    expect((await entry(_first))!.body, 'from server');
  });

  test('old partner trash is not brought back', () async {
    remote.rows[_first] = _row(
      _first,
      deletedAt: _now.subtract(const Duration(days: 31)),
    );

    await engineFor(db).pull();

    expect(await entry(_first), isNull);
  });

  test('a pushed demo entry is updated in place', () async {
    const demo = 'demo';
    final id = serverEntityId(
      demo,
      const SyncSession(userId: testUserId, coupleId: testCoupleId),
    );
    await entries.save(_local(demo, body: 'demo text'));
    remote.rows[id] = _row(id, authorId: testUserId, body: 'edited');

    await engineFor(db).resume();

    expect((await entries.all()).map((e) => (e.id, e.body)), [
      (demo, 'edited'),
    ]);
  });

  test('a real partner perspective replaces the demo one', () async {
    await entries.savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localPartnerProfileId,
        bodyKey: 'demoPerspectiveReply',
      ),
    );
    await db.delete(db.syncOperations).go();
    remote.rows[_view] = _row(
      _view,
      kind: 'perspective',
      sealedState: 'revealed',
      revealedAt: _now,
    );

    await engineFor(db).pull();

    final view = (await entries.perspectives()).single;
    expect(
      (view.authorId, view.body, view.revealedEarly),
      (_partnerId, 'from server', true),
    );
  });

  test('a failed pull is retried and then applied', () async {
    remote.rows[_first] = _row(_first);
    remote.pullFailure = const AppException(AppErrorCode.unknown);
    final engine = engineFor(
      db,
      config: const SyncConfig(baseDelay: Duration(milliseconds: 20)),
    );
    await engine.pull();
    expect(await entry(_first), isNull);

    remote.pullFailure = null;

    await eventually(() async => await entry(_first) != null);
  });

  test('there is no pull or subscription without a session', () async {
    remote.currentSession = null;
    final engine = engineFor(db);
    await engine.resume();
    expect(remote.cursors, isEmpty);
    expect(remote.realtime.hasListener, isFalse);

    remote.currentSession = const SyncSession(
      userId: testUserId,
      coupleId: testCoupleId,
    );
    await engine.resume();
    expect(remote.realtime.hasListener, isTrue);

    remote.currentSession = null;
    await engine.resume();
    expect(remote.realtime.hasListener, isFalse);
  });

  group('milestones', () {
    Future<void> ownMilestone() async {
      await entries.save(
        MemoryEntry(
          id: _first,
          day: '2026-12-12',
          authorId: testUserId,
          kind: EntryKind.milestone,
          title: 'First date',
          body: 'my note',
          photos: const ['cGhvdG8='],
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      );
      await db.delete(db.syncOperations).go();
      remote.rows[_first] = _row(
        _first,
        authorId: testUserId,
        title: 'First date',
        body: 'my note',
        isMilestone: true,
      );
    }

    Future<MilestoneRow?> stored() async =>
        (await db.select(db.milestones).get()).firstOrNull;

    test('a blank tombstone never trashes your own entry', () async {
      await ownMilestone();
      remote.remoteMilestones[_first] = _milestone(_first, deletedAt: _now);

      await engineFor(db).pull();

      final kept = (await entry(_first))!;
      expect(
        (kept.deletedAt, kept.title, kept.body, kept.photos.length),
        (null, 'First date', 'my note', 1),
      );
    });

    test('a purged one is dropped but your note and photos stay', () async {
      await ownMilestone();
      remote.remoteMilestones[_first] = _milestone(
        _first,
        deletedAt: _now,
        purgedAt: _now,
      );

      await engineFor(db).pull();

      expect(await stored(), isNull);
      final kept = (await entry(_first))!;
      expect(
        (kept.deletedAt, kept.body, kept.photos.length),
        (null, 'my note', 1),
      );
    });

    test('a partner trash keeps the real title', () async {
      remote.remoteMilestones[_first] = _milestone(_first);
      final engine = engineFor(db);
      await engine.pull();
      expect((await stored())!.title, 'Renamed');

      remote.remoteMilestones[_first] = _milestone(_first, deletedAt: _now);
      await engine.pull();

      final row = (await stored())!;
      expect((row.title, row.deletedAt), ('Renamed', _now));

      remote.remoteMilestones[_first] = _milestone(
        _first,
        deletedAt: _now,
        purgedAt: _now,
      );
      await engine.pull();
      expect(await stored(), isNull);
    });

    test('a queued milestone change is not overwritten', () async {
      await ownMilestone();
      await park('milestone', _first);
      remote.remoteMilestones[_first] = _milestone(_first);

      await engineFor(db).pull();

      expect((await stored())!.title, 'First date');
    });
  });

  test('the anniversary is pulled unless a change is still queued', () async {
    remote.remoteCouple = const RemoteCouple(
      anniversaryDate: '2024-05-01',
      timezone: 'UTC',
    );
    final engine = engineFor(db);
    await engine.pull();
    expect(
      (await db.select(db.couples).getSingle()).anniversaryDate,
      '2024-05-01',
    );

    await park('couple', localCoupleId);
    remote.remoteCouple = const RemoteCouple(timezone: 'UTC');
    await engine.pull();

    expect(
      (await db.select(db.couples).getSingle()).anniversaryDate,
      '2024-05-01',
    );
  });

  test('pulled entries show up in the app state', () async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(const AppData(entries: [])),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(appDataProvider.notifier);
    notifier.addEntry(_local(_second));
    remote.rows[_first] = _row(_first);
    await engineFor(db).pull();

    await notifier.reload();

    expect(
      container.read(appDataProvider).entries.map((e) => e.id),
      containsAll([_first, _second]),
    );
  });
}
