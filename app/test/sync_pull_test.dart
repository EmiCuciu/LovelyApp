import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/memory_access.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/outbox_reader.dart';
import 'package:lovely_app/data/sync/sync_config.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/data/repositories/profiles_repository.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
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
  bool? isMilestone = false,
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
      onPulled: (changed) async {
        if (changed) pulled++;
      },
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
    await confirmPairing(db);
    remote = FakeRemote();
    connectivity = FakeConnectivity();
    entries = EntriesRepository(db);
    pulled = 0;
  });

  test('a change on one device reaches the other through realtime', () async {
    final other = await openMemoryDatabase();
    await confirmPairing(other);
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

  test(
    'a sealed capsule gets its text after the reveal date without a new change',
    () async {
      remote.rows[_first] = _row(
        _first,
        kind: 'capsule',
        visibility: Visibility.sealed,
        body: null,
      );
      final engine = engineFor(db);
      await engine.resume();
      expect((await entry(_first))!.body, isEmpty);
      await engine.resume();

      remote.rows[_first] = _row(
        _first,
        kind: 'capsule',
        visibility: Visibility.sealed,
        body: 'open now',
      );
      await engine.resume();

      expect((await entry(_first))!.body, 'open now');
      expect(await db.select(db.textVersions).get(), isEmpty);
    },
  );

  test('a capsule that becomes sealed leaves no earlier text behind', () async {
    final engine = engineFor(db);
    for (final (day, body) in [(20, 'first words'), (21, 'second words')]) {
      remote.rows[_first] = _row(
        _first,
        kind: 'capsule',
        title: 'Surprise',
        body: body,
        updatedAt: DateTime.utc(2026, 12, day),
      );
      await engine.resume();
    }
    expect(await db.select(db.textVersions).get(), isNotEmpty);

    remote.rows[_first] = _row(
      _first,
      kind: 'capsule',
      visibility: Visibility.sealed,
      body: null,
      updatedAt: DateTime.utc(2026, 12, 22),
    );
    await engine.resume();

    expect(await db.select(db.textVersions).get(), isEmpty);
    final sealed = (await entry(_first))!;
    expect((sealed.title, sealed.body), ('', ''));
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
      DateTime.parse(remote.cursors.first!.updatedAt),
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
      DateTime.parse(
        remote.cursors.first!.updatedAt,
      ).isBefore(DateTime.utc(2026, 12, 20)),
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

    test('a partner trash or hide leaves no title behind', () async {
      remote.remoteMilestones[_first] = _milestone(_first);
      final engine = engineFor(db);
      await engine.pull();
      expect((await stored())!.title, 'Renamed');

      remote.remoteMilestones[_first] = _milestone(_first, deletedAt: _now);
      await engine.pull();

      final row = (await stored())!;
      expect((row.title, row.deletedAt), ('', _now));
      expect(
        (await db.select(db.textVersions).get()).map((v) => v.title),
        isNot(contains('Renamed')),
      );

      remote.remoteMilestones[_first] = _milestone(_first);
      await engine.pull();
      expect((await stored())!.title, 'Renamed');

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

  group('review blockers', () {
    ProviderContainer containerFor(AppData data) {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          clockProvider.overrideWithValue(() => _now),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> ownMilestone({DateTime? deletedAt}) async {
      await entries.save(
        MemoryEntry(
          id: _first,
          day: '2026-12-12',
          authorId: localProfileId,
          kind: EntryKind.milestone,
          visibility: Visibility.private,
          title: 'Mine',
          body: 'note',
          createdAt: DateTime.utc(2026, 12, 12),
          deletedAt: deletedAt,
        ),
      );
      await db.delete(db.syncOperations).go();
    }

    test(
      'an unknown milestone flag leaves the local milestone alone',
      () async {
        await ownMilestone(deletedAt: _now);
        remote.rows[_first] = _row(
          _first,
          authorId: testUserId,
          visibility: Visibility.private,
          deletedAt: _now,
          isMilestone: null,
        );

        await engineFor(db).pull();

        expect((await entry(_first))!.kind, EntryKind.milestone);
      },
    );

    test('a queued milestone edit survives the entry pull', () async {
      await ownMilestone();
      await park('milestone', _first);
      remote.rows[_first] = _row(
        _first,
        authorId: testUserId,
        title: 'Old',
        isMilestone: true,
      );

      await engineFor(db).pull();

      expect((await entry(_first))!.title, 'Mine');
    });

    test('restored own content stays readable and exportable', () async {
      remote.rows[_first] = _row(
        _first,
        authorId: testUserId,
        visibility: Visibility.private,
      );
      remote.rows[_view] = _row(
        _view,
        authorId: testUserId,
        kind: 'perspective',
        sealedState: 'draft',
      );
      remote.remoteProfiles = const [
        Profile(id: testUserId, displayName: 'Emi'),
      ];

      await engineFor(db).pull();

      final data = (await loadAppData(db))!;
      final restored = data.entries.single;
      expect(
        entryAccess(
          restored,
          currentUserId: localProfileId,
          openedCapsuleIds: const [],
          today: _now,
        ),
        MemoryAccess.readable,
      );
      final visible = visibleAppData(
        data,
        currentUserId: localProfileId,
        today: _now,
      );
      expect(visible.entries, hasLength(1));
      expect(visible.perspectives.single.authorId, localProfileId);
      expect(data.profiles.map((p) => p.id), [localProfileId]);
    });

    test('partner trash stays out of the export', () async {
      remote.rows[_first] = _row(_first, deletedAt: _now);
      await engineFor(db).pull();
      final data = (await loadAppData(db))!;

      expect(data.entries, hasLength(1));
      expect(
        visibleAppData(
          data,
          currentUserId: localProfileId,
          today: _now,
        ).entries,
        isEmpty,
      );
    });

    Future<void> staleTrash() async {
      await entries.save(
        _local(
          _first,
          authorId: localProfileId,
        ).copyWith(deletedAt: _now.subtract(const Duration(days: 31))),
      );
      await db.delete(db.syncOperations).go();
      await db
          .update(db.memoryEntries)
          .write(const MemoryEntriesCompanion(wasPushed: Value(true)));
    }

    test('a restored memory is not expired from a stale copy', () async {
      await staleTrash();
      remote.rows[_first] = _row(_first, authorId: testUserId);
      final data = (await loadAppData(db))!;
      final container = containerFor(data);
      final notifier = container.read(appDataProvider.notifier);
      await notifier.pendingWrites;
      expect(await entry(_first), isNotNull);

      await engineFor(db).pull();
      await notifier.afterPull(changed: true);

      expect((await entry(_first))!.deletedAt, isNull);
      expect(await SyncQueueRepository(db).pending(), isEmpty);
    });

    test('an expiry purge is conditional on the server', () async {
      await staleTrash();

      await entries.purgeTrash(_now.subtract(trashRetention));
      await engineFor(db).push();

      expect((remote.attempts.single as EntryPurge).onlyExpired, isTrue);
    });

    test('a permanent delete by hand is not conditional', () async {
      await entries.save(_local(_first));
      await entries.deleteForever(_first);

      await engineFor(db).push();

      expect((remote.attempts.single as EntryPurge).onlyExpired, isFalse);
    });

    test('another account neither pushes nor pulls', () async {
      remote.rows[_first] = _row(_first);
      await engineFor(db).pull();
      await entries.save(_local(_second, authorId: localProfileId));
      remote.currentSession = const SyncSession(
        userId: _partnerId,
        coupleId: testCoupleId,
      );
      remote.hidden.add(_first);

      await engineFor(db).resume();

      expect(await entry(_first), isNotNull);
      expect(remote.attempts, isEmpty);
      expect(await SyncQueueRepository(db).pending(), hasLength(1));
    });

    test('rows with photos that never uploaded are not removed', () async {
      await entries.save(
        _local(_first, authorId: _partnerId).copyWith(photos: ['cGhvdG8=']),
      );
      await db.delete(db.syncOperations).go();
      remote.rows[_first] = _row(_first, purgedAt: _now, updatedAt: _now);

      await engineFor(db).pull();

      final kept = (await entry(_first))!;
      expect(kept.photos, hasLength(1));
      expect(kept.visibility, Visibility.private);
    });

    test('a cursor that does not move ends the pull', () async {
      final stuck = _row(_first);
      remote.stuckPage = [stuck];

      await engineFor(db).pull();

      expect(remote.cursors.length, 2);
    });

    test('the server timestamp text is the cursor', () async {
      remote.rows[_first] = RemoteEntry(
        id: _first,
        authorId: _partnerId,
        localDate: '2026-12-12',
        createdAt: DateTime.utc(2026, 12, 12),
        updatedAt: DateTime.utc(2026, 12, 20),
        serverStamp: '2026-12-20T00:00:00.000000+00:00',
      );

      await engineFor(db).pull();

      expect(
        (await db.select(db.syncCursors).getSingle()).updatedAt,
        '2026-12-20T00:00:00.000000+00:00',
      );
    });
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
  test('a partner profile photo arrives', () async {
    remote.remoteProfiles = const [
      Profile(id: 'partner-id', displayName: 'V', avatar: 'photo'),
    ];

    await engineFor(db).pull();

    final profiles = (await loadAppData(db))!.profiles;
    expect(profiles.where((p) => p.avatar == 'photo'), hasLength(1));
  });
  test('a partner profile photo arrives', () async {
    remote.remoteProfiles = const [
      Profile(id: _partnerId, displayName: 'Vee', avatar: 'photo'),
    ];

    await engineFor(db).pull();

    final profiles = (await loadAppData(db))!.profiles;
    expect(profiles.singleWhere((p) => p.id == _partnerId).avatar, 'photo');
  });

  test('a new space leaves the old space content on the device', () async {
    const photo = 'eeeeeeee-0000-4000-8000-000000000009';
    remote.rows.addAll({
      _first: _row(_first, isMilestone: true),
      _view: _row(_view, kind: 'perspective', sealedState: 'revealed'),
    });
    remote.remoteMedia[photo] = RemoteMedia(
      id: photo,
      entryId: _first,
      ownerId: _partnerId,
      storagePath: 'old/display.jpg',
      thumbPath: 'old/thumb.jpg',
      createdAt: DateTime.utc(2026, 12, 12),
    );
    remote.remoteProfiles = const [Profile(id: _partnerId, displayName: 'Vee')];
    await engineFor(db).pull();
    await db
        .into(db.mediaBlobs)
        .insert(
          MediaBlobsCompanion.insert(
            mediaId: photo,
            variant: MediaVariant.display.name,
            bytes: Uint8List(1),
            byteSize: 1,
            lastUsedAt: _now,
          ),
        );

    await ProfilesRepository(
      db,
    ).save(const Profile(id: localProfileId, displayName: 'Emi'));
    await SyncQueueRepository(db).detachContent(contentEntityTypes);
    await ProfilesRepository(db).retirePartners(testUserId);
    await SyncAccount(db).forgetCouple();
    const next = SyncSession(
      userId: testUserId,
      coupleId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    );
    await SyncAccount(db).confirm(next);
    remote
      ..currentSession = next
      ..rows.clear()
      ..remoteMedia.clear()
      ..remoteProfiles = const [];

    await engineFor(db).pull();
    await MediaLibrary(db).clearCache();

    expect((await entry(_first))!.body, 'from server');
    expect(await entries.perspectives(), hasLength(1));
    final media = await db.select(db.mediaAttachments).getSingle();
    expect((media.entryId, media.storagePath), (_first, 'old/display.jpg'));
    expect(await db.select(db.mediaBlobs).get(), hasLength(1));
    expect(remote.attempts.single, isA<ProfileUpsert>());
    final partner = (await ProfilesRepository(
      db,
    ).all()).singleWhere((profile) => profile.id == _partnerId);
    expect((partner.displayName, partner.former), ('Vee', true));
  });

  test('a removal during a pull deletes nothing on the device', () async {
    remote.rows[_first] = _row(_first);
    final engine = engineFor(db);
    await engine.pull();
    var calls = 0;
    remote
      ..rows.clear()
      ..onSession = () {
        if (++calls == 2) {
          remote
            ..currentSession = null
            ..signedInWithoutSpace = true;
        }
      };

    await engine.pull();
    await engine.settled();

    expect((await entry(_first))!.body, 'from server');
  });

  test('a deleted partner loses name and photo on this device', () async {
    final db = await openMemoryDatabase();
    await SyncAccount(db).confirm(remote.currentSession!);
    Future<Profile> partner() async => (await ProfilesRepository(
      db,
    ).all()).singleWhere((profile) => profile.id == _partnerId);

    remote.remoteProfiles = const [
      Profile(id: _partnerId, displayName: 'Vee', avatar: 'photo'),
    ];
    await engineFor(db).pull();
    remote.remoteProfiles = const [Profile(id: _partnerId, former: true)];
    await engineFor(db).pull();

    final deleted = await partner();
    expect(
      (deleted.displayName, deleted.avatar, deleted.former),
      ('', null, true),
    );
  });
}
