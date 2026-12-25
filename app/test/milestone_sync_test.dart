import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/couple_profile_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/milestones_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/settings_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _id = 'eeeeeeee-0000-4000-8000-000000000001';
const _partner = '22222222-2222-4222-8222-222222222222';

MemoryEntry _milestone({
  String authorId = _partner,
  String title = 'First date',
  Visibility visibility = Visibility.shared,
}) => MemoryEntry(
  id: _id,
  day: '2024-02-29',
  authorId: authorId,
  kind: EntryKind.milestone,
  visibility: visibility,
  title: title,
  recurrence: 'yearly',
  createdAt: DateTime.utc(2024, 2, 29),
);

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late EntriesRepository entries;
  late MilestonesRepository milestones;
  late SyncQueueRepository outbox;

  setUp(() async {
    db = await openMemoryDatabase();
    await confirmPairing(db);
    remote = FakeRemote();
    entries = EntriesRepository(db);
    milestones = MilestonesRepository(db);
    outbox = SyncQueueRepository(db);
  });

  Future<void> push() async {
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: FakeConnectivity(),
    );
    addTearDown(engine.dispose);
    await engine.push();
  }

  Future<void> receive({String title = 'First date', DateTime? deletedAt}) => db
      .into(db.milestones)
      .insertOnConflictUpdate(
        MilestonesCompanion.insert(
          id: _id,
          createdAt: DateTime.utc(2024, 2, 29),
          updatedAt: DateTime.utc(2026),
          deletedAt: Value(deletedAt),
          coupleId: localCoupleId,
          title: title,
          localDate: '2024-02-29',
          recurrence: const Value('yearly'),
        ),
      );

  Future<void> settle() async {
    for (final operation in await outbox.pending()) {
      await outbox.acknowledge(operation.id);
    }
  }

  test('a milestone row alone is shown as a milestone', () async {
    await receive();

    final shown = (await milestones.all()).single;

    expect(shown.kind, EntryKind.milestone);
    expect(shown.title, 'First date');
    expect(shown.recurrence, 'yearly');
    expect((await entries.byIds([_id])).single.day, '2024-02-29');
  });

  test('a received change wins over the stored entry', () async {
    await entries.save(_milestone());
    await receive(title: 'Renamed');

    expect((await entries.all()).single.title, 'Renamed');
  });

  test('editing a row without an entry pushes only the milestone', () async {
    await receive();
    final shown = (await milestones.all()).single;

    await milestones.save(shown.copyWith(title: 'Edited'));
    await push();

    expect(await db.select(db.memoryEntries).get(), isEmpty);
    final sent = remote.attempts.single as MilestoneUpsert;
    expect(sent.title, 'Edited');
    expect(sent.localDate, '2024-02-29');
    expect(await outbox.pending(), isEmpty);
  });

  test('a partner edit is sent instead of being rejected', () async {
    await entries.save(_milestone());
    await settle();

    await milestones.save(_milestone(title: 'Edited by me'));
    await push();

    expect((remote.attempts.single as MilestoneUpsert).title, 'Edited by me');
    expect(await outbox.pending(), isEmpty);
    expect(
      (await loadSyncOverview(db, const {})).entries[_id],
      SyncItemState.synced,
    );
  });

  test('a pending partner edit is not labelled synced', () async {
    await entries.save(_milestone());
    await push();
    await milestones.save(_milestone(title: 'Again'));

    expect(
      (await loadSyncOverview(db, const {})).entries[_id],
      SyncItemState.savedOnDevice,
    );
  });

  test('an own milestone is sent once, with its entry', () async {
    await entries.save(_milestone(authorId: testUserId));
    await push();

    expect(remote.attempts.single, isA<EntryUpsert>());
    expect(await outbox.pending(), isEmpty);
  });

  for (final visibility in [
    Visibility.private,
    Visibility.sealed,
    Visibility.secretCapsule,
  ]) {
    test(
      'a ${visibility.name} milestone never takes the shared path',
      () async {
        await entries.save(
          _milestone(authorId: testUserId, visibility: visibility),
        );
        await push();

        expect(remote.attempts.single, isA<EntryUpsert>());
      },
    );
  }

  test('a reset keeps the queued anniversary', () async {
    await CoupleProfileRepository(db).saveAnniversaryDate('2024-02-29');

    await replaceAll(db, AppData.seed());

    expect(
      (await outbox.pending()).map((op) => op.entityType),
      contains(CoupleProfileRepository.entityType),
    );
  });

  test('the anniversary replaces the demo one instead of doubling it', () {
    final data = AppData.seed().copyWith(anniversaryDate: '2024-02-29');
    final listed = data.withAnniversary(
      data.entries.where((entry) => entry.kind == EntryKind.milestone),
    );

    expect(
      listed.where((entry) => entry.titleKey == 'milestoneAnniversary'),
      hasLength(1),
    );
    expect(listed.last.id, anniversaryMilestoneId);
  });

  test('a partner trash sends a blank title', () async {
    await receive();
    final shown = (await milestones.all()).single;

    await milestones.save(shown.copyWith(deletedAt: DateTime.utc(2026, 12)));
    await push();

    final sent = remote.attempts.single as MilestoneUpsert;
    expect(sent.title, isEmpty);
    expect(sent.deletedAt, DateTime.utc(2026, 12));
  });

  test('deleting a partner milestone forever purges it', () async {
    await receive();

    await milestones.delete(_id);
    await push();

    expect(remote.attempts.whereType<MilestonePurge>().single.id, _id);
    expect(await milestones.all(), isEmpty);
  });

  test('expired trash follows the milestone row', () async {
    final old = DateTime.utc(2026);
    await entries.save(_milestone().copyWith(deletedAt: old));
    await receive();

    await entries.purgeTrash(DateTime.utc(2026, 12));
    expect(await milestones.all(), hasLength(1));

    await receive(deletedAt: old);
    await entries.purgeTrash(DateTime.utc(2026, 12));
    expect(await milestones.all(), isEmpty);
  });

  test('an edit on one device reaches the other', () async {
    await entries.save(_milestone(authorId: testUserId, title: 'From A'));
    await push();
    final sent = remote.attempts.single as EntryUpsert;

    db = await openMemoryDatabase();
    await confirmPairing(db);
    await receive(title: sent.title);

    expect((await MilestonesRepository(db).all()).single.title, 'From A');
  });

  test('the anniversary is stored, loaded and pushed', () async {
    final profile = CoupleProfileRepository(db);

    await profile.saveAnniversaryDate('2024-02-29');
    await SettingsRepository(db).save(const AppSettings());
    await push();

    final sent = remote.attempts.single as CoupleUpsert;
    expect(sent.id, testCoupleId);
    expect(sent.anniversaryDate, '2024-02-29');
    expect((await loadAppData(db))!.anniversaryDate, '2024-02-29');

    await profile.saveAnniversaryDate(null);
    expect(await profile.anniversaryDate(), isNull);
  });
}
