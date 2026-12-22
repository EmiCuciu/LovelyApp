import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/converters.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/local/legacy_import.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/day_pages_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/media_repository.dart';
import 'package:lovely_app/data/repositories/milestones_repository.dart';
import 'package:lovely_app/data/repositories/settings_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';

import 'test_support.dart';

const _pixel = 'cGhvdG8=';

AppData _fixture() => AppData(
  entries: [
    MemoryEntry(
      id: 'note-1',
      day: '2026-12-12',
      author: 'Mia',
      kind: EntryKind.note,
      visibility: Visibility.shared,
      body: 'A shared note',
      bodyKey: 'demoSharedNote',
      photos: const [_pixel],
      photoUrls: const [
        'https://example.com/one.jpg',
        'https://example.com/two.jpg',
      ],
      createdAt: DateTime.utc(2026, 12, 12, 8, 30),
    ),
    MemoryEntry(
      id: 'capsule-1',
      day: '2026-12-24',
      author: 'Alex',
      kind: EntryKind.capsule,
      visibility: Visibility.secretCapsule,
      body: 'Open later',
      bodyKey: 'capsuleKey',
      revealDate: '2026-12-30',
      capsuleVisibleToPartner: false,
      recurrence: 'yearly',
      createdAt: DateTime.utc(2026, 12, 24, 9),
    ),
    MemoryEntry(
      id: 'milestone-1',
      day: '2024-04-08',
      kind: EntryKind.milestone,
      title: 'Anniversary',
      titleKey: 'milestoneAnniversary',
      recurrence: 'yearly',
      createdAt: DateTime.utc(2024, 4, 8),
      deletedAt: DateTime.utc(2026, 11, 1),
    ),
  ],
  perspectives: const [
    Perspective(
      day: '2026-12-12',
      author: 'Alex',
      body: 'My view',
      bodyKey: 'alexNote',
      ready: true,
      revealedEarly: true,
    ),
    Perspective(day: '2026-12-12', author: 'Mia', body: 'Her view'),
  ],
  openedCapsules: const ['capsule-opened-1', 'capsule-opened-2'],
  locale: 'ro',
  themeMode: 'dark',
  discreet: true,
  welcomeSeen: true,
  viewYear: 2027,
  viewMonth: 2,
  selectedDay: 14,
);

void _expectDataMatches(AppData actual, AppData expected) {
  expect(actual.locale, expected.locale);
  expect(actual.themeMode, expected.themeMode);
  expect(actual.discreet, expected.discreet);
  expect(actual.welcomeSeen, expected.welcomeSeen);
  expect(actual.viewYear, expected.viewYear);
  expect(actual.viewMonth, expected.viewMonth);
  expect(actual.selectedDay, expected.selectedDay);
  expect(actual.openedCapsules.toSet(), expected.openedCapsules.toSet());

  expect(actual.entries, hasLength(expected.entries.length));
  final entries = {for (final entry in actual.entries) entry.id: entry};
  for (final expectedEntry in expected.entries) {
    final entry = entries[expectedEntry.id]!;
    expect(entry.day, expectedEntry.day);
    expect(entry.author, expectedEntry.author);
    expect(entry.kind, expectedEntry.kind);
    expect(entry.visibility, expectedEntry.visibility);
    expect(entry.body, expectedEntry.body);
    expect(entry.bodyKey, expectedEntry.bodyKey);
    expect(entry.title, expectedEntry.title);
    expect(entry.titleKey, expectedEntry.titleKey);
    expect(entry.revealDate, expectedEntry.revealDate);
    expect(
      entry.capsuleVisibleToPartner,
      expectedEntry.capsuleVisibleToPartner,
    );
    expect(entry.recurrence, expectedEntry.recurrence);
    expect(entry.photos, expectedEntry.photos);
    expect(entry.photoUrls, expectedEntry.photoUrls);
    expect(entry.createdAt, expectedEntry.createdAt);
    expect(entry.deletedAt, expectedEntry.deletedAt);
  }

  expect(actual.perspectives, hasLength(expected.perspectives.length));
  final perspectives = {
    for (final perspective in actual.perspectives)
      '${perspective.day}/${perspective.author}': perspective,
  };
  for (final expectedPerspective in expected.perspectives) {
    final perspective =
        perspectives['${expectedPerspective.day}/${expectedPerspective.author}']!;
    expect(perspective.body, expectedPerspective.body);
    expect(perspective.bodyKey, expectedPerspective.bodyKey);
    expect(perspective.ready, expectedPerspective.ready);
    expect(perspective.revealedEarly, expectedPerspective.revealedEarly);
  }
}

class _FailingWriteDatabase extends AppDatabase {
  _FailingWriteDatabase() : super(NativeDatabase.memory());

  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) async {
    throw StateError('database unavailable');
  }
}

class _VersionOneDatabase extends AppDatabase {
  _VersionOneDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Strip the two columns added in v2 so this file starts as a v1 database.
      await m.dropColumn(localSettings, 'notification_settings');
      await m.dropColumn(localSettings, 'notification_timezone');
    },
    onUpgrade: (m, from, to) async {},
  );
}

class _VersionTwoDatabase extends AppDatabase {
  _VersionTwoDatabase(super.e);

  int? upgradedFrom;
  int? upgradedTo;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => super.migration.onCreate(m),
    onUpgrade: (m, from, to) async {
      upgradedFrom = from;
      upgradedTo = to;
      await super.migration.onUpgrade(m, from, to);
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy JSON blob migrates into Drift and removes the key', () async {
    final expected = _fixture();
    final prefs = await mockPreferences({
      storageKey: jsonEncode(expected.toJson()),
    });
    final db = await openMemoryDatabase();

    final loaded = await openAppData(db, prefs);

    expect(prefs.getString(storageKey), isNull);
    _expectDataMatches(loaded, expected);
    final stored = await loadAppData(db);
    expect(stored, isNotNull);
    _expectDataMatches(stored!, expected);

    final revisionsBefore = {
      for (final row in await db.select(db.memoryEntries).get())
        row.id: row.revision,
    };
    final operationsBefore = await db.select(db.syncOperations).get();

    expect(await importLegacyState(db, prefs), isFalse);
    final again = await openAppData(db, prefs);
    _expectDataMatches(again, expected);
    expect({
      for (final row in await db.select(db.memoryEntries).get())
        row.id: row.revision,
    }, revisionsBefore);
    expect(
      await db.select(db.syncOperations).get(),
      hasLength(operationsBefore.length),
    );
  });

  test(
    'legacy blob is not imported into a database that already has data',
    () async {
      final existing = AppData(
        entries: [
          MemoryEntry(
            id: 'current',
            day: '2026-12-12',
            body: 'Newer edit',
            createdAt: DateTime.utc(2026, 12, 12),
          ),
        ],
        locale: 'en',
      );
      final db = await openMemoryDatabase(seed: existing);
      final oldBlob = jsonEncode(_fixture().toJson());
      final prefs = await mockPreferences({storageKey: oldBlob});

      expect(await importLegacyState(db, prefs), isFalse);
      expect(prefs.getString(storageKey), oldBlob);
      final loaded = await openAppData(db, prefs);
      expect(loaded.entries.map((entry) => entry.id), ['current']);
      expect(loaded.entries.single.body, 'Newer edit');
      expect(loaded.locale, 'en');
      expect(prefs.getString(storageKey), oldBlob);
    },
  );

  test('unparseable legacy blob is left untouched', () async {
    const corrupt = '{not valid json';
    final prefs = await mockPreferences({storageKey: corrupt});
    final db = await openMemoryDatabase();

    expect(await importLegacyState(db, prefs), isFalse);
    expect(prefs.getString(storageKey), corrupt);
    expect(await loadAppData(db), isNull);

    final seeded = await openAppData(db, prefs);
    expect(seeded.entries, isNotEmpty);
    expect(prefs.getString(storageKey), corrupt);

    const wrongShape = '[1, 2, 3]';
    final shapePrefs = await mockPreferences({storageKey: wrongShape});
    expect(await importLegacyState(db, shapePrefs), isFalse);
    expect(shapePrefs.getString(storageKey), wrongShape);
  });

  test('legacy key is removed only after the import commits', () async {
    final blob = jsonEncode(_fixture().toJson());
    final prefs = await mockPreferences({storageKey: blob});
    final db = _FailingWriteDatabase();
    addTearDown(db.close);

    await expectLater(importLegacyState(db, prefs), throwsA(anything));
    expect(prefs.getString(storageKey), blob);
  });

  test('entries, photos, milestones and perspectives round trip', () async {
    final db = await openMemoryDatabase();
    final entries = EntriesRepository(db);
    final milestones = MilestonesRepository(db);
    final media = MediaRepository(db);

    final note = MemoryEntry(
      id: 'note-1',
      day: '2026-12-12',
      author: 'Mia',
      body: 'A shared note',
      bodyKey: 'demoSharedNote',
      photos: const [_pixel],
      photoUrls: const ['https://example.com/one.jpg'],
      createdAt: DateTime.utc(2026, 12, 12, 8, 30),
    );
    final capsule = MemoryEntry(
      id: 'capsule-1',
      day: '2026-12-24',
      kind: EntryKind.capsule,
      visibility: Visibility.secretCapsule,
      body: 'Open later',
      revealDate: '2026-12-30',
      capsuleVisibleToPartner: false,
      createdAt: DateTime.utc(2026, 12, 24, 9),
    );
    final milestone = MemoryEntry(
      id: 'milestone-1',
      day: '2024-04-08',
      kind: EntryKind.milestone,
      title: 'Anniversary',
      titleKey: 'milestoneAnniversary',
      recurrence: 'yearly',
      createdAt: DateTime.utc(2024, 4, 8),
    );

    await entries.save(note, now: DateTime.utc(2026, 1, 1));
    await entries.save(capsule, now: DateTime.utc(2026, 1, 2));
    await entries.save(milestone, now: DateTime.utc(2026, 1, 3));

    final byId = {for (final entry in await entries.all()) entry.id: entry};
    expect(byId.keys, containsAll(['note-1', 'capsule-1', 'milestone-1']));

    final storedNote = byId['note-1']!;
    expect(storedNote.body, 'A shared note');
    expect(storedNote.bodyKey, 'demoSharedNote');
    expect(storedNote.photos, [_pixel]);
    expect(storedNote.photoUrls, ['https://example.com/one.jpg']);

    final storedCapsule = byId['capsule-1']!;
    expect(storedCapsule.visibility, Visibility.secretCapsule);
    expect(storedCapsule.revealDate, '2026-12-30');
    expect(storedCapsule.capsuleVisibleToPartner, isFalse);

    final noteMedia = await media.forEntry('note-1');
    expect(noteMedia, hasLength(2));
    expect(
      noteMedia
          .where((attachment) => attachment.localBase64 != null)
          .single
          .localBase64,
      _pixel,
    );
    expect(
      noteMedia
          .where((attachment) => attachment.remoteUrl != null)
          .single
          .remoteUrl,
      'https://example.com/one.jpg',
    );

    final storedMilestones = await milestones.all();
    expect(storedMilestones.single.id, milestone.id);
    expect(storedMilestones.single.title, 'Anniversary');
    expect(storedMilestones.single.titleKey, 'milestoneAnniversary');
    expect(storedMilestones.single.recurrence, 'yearly');
    final projection = await db.select(db.milestones).getSingle();
    expect(projection.id, milestone.id);
    expect(projection.syncState, SyncStates.pending);
    expect(storedMilestones.single.kind, EntryKind.milestone);
    final rawKind = await db
        .customSelect(
          'SELECT kind FROM memory_entries WHERE id = ?',
          variables: [Variable<String>(milestone.id)],
        )
        .getSingle();
    expect(rawKind.data['kind'], 'memory');

    await milestones.delete(milestone.id);
    expect(await milestones.all(), isEmpty);
    expect(await db.select(db.milestones).get(), isEmpty);
    expect(
      (await entries.all()).map((entry) => entry.id),
      isNot(contains('milestone-1')),
    );

    await entries.savePerspective(
      const Perspective(
        day: '2026-12-12',
        author: 'Alex',
        body: 'My view',
        bodyKey: 'alexNote',
        ready: true,
        revealedEarly: true,
      ),
      now: DateTime.utc(2026, 1, 1),
    );
    await entries.savePerspective(
      const Perspective(day: '2026-12-12', author: 'Mia', body: 'Her view'),
      now: DateTime.utc(2026, 1, 2),
    );
    var perspectives = await entries.perspectives();
    expect(perspectives.map((perspective) => perspective.author), [
      'Alex',
      'Mia',
    ]);
    expect(perspectives.first.bodyKey, 'alexNote');
    expect(perspectives.first.ready, isTrue);
    expect(perspectives.first.revealedEarly, isTrue);

    await entries.savePerspective(
      const Perspective(day: '2026-12-12', author: 'Mia', body: 'Updated'),
      now: DateTime.utc(2026, 1, 3),
    );
    perspectives = await entries.perspectives();
    expect(perspectives, hasLength(2));
    expect(
      perspectives
          .firstWhere((perspective) => perspective.author == 'Mia')
          .body,
      'Updated',
    );

    await entries.markCapsuleOpened('capsule-opened-1');
    await entries.markCapsuleOpened('capsule-opened-1');
    await entries.markCapsuleOpened('capsule-opened-2');
    expect((await entries.openedCapsules()).toSet(), {
      'capsule-opened-1',
      'capsule-opened-2',
    });
  });

  test('media and day page repositories round trip', () async {
    final db = await openMemoryDatabase();
    final days = DayPagesRepository(db);
    final media = MediaRepository(db);

    final dayId = await days.ensureDay('2026-12-12T09:30:00Z');
    expect(await days.ensureDay('2026-12-12'), dayId);
    expect(await days.dayIdFor('2026-12-12'), dayId);
    expect(await days.allDates(), ['2026-12-12']);

    final attachment = MediaAttachment(
      id: 'media-1',
      dayId: dayId,
      storagePath: 'couples/c/day/photo.jpg',
      thumbPath: 'couples/c/day/photo-thumb.jpg',
      width: 800,
      height: 600,
      checksum: 'abc123',
      takenAt: DateTime.utc(2026, 1, 2),
      position: 1,
    );
    await media.add(attachment, now: DateTime.utc(2026, 1, 3));
    var stored = await media.forDay(dayId);
    expect(stored, hasLength(1));
    expect(stored.single.id, 'media-1');
    expect(stored.single.storagePath, attachment.storagePath);
    expect(stored.single.thumbPath, attachment.thumbPath);
    expect(stored.single.width, 800);
    expect(stored.single.height, 600);
    expect(stored.single.checksum, 'abc123');
    expect(stored.single.takenAt, DateTime.utc(2026, 1, 2));

    await media.remove('media-1', now: DateTime.utc(2026, 1, 4));
    stored = await media.forDay(dayId);
    expect(stored, isEmpty);
    final operations = await SyncQueueRepository(db).pending();
    expect(
      operations.where(
        (operation) =>
            operation.entityType == MediaRepository.entityType &&
            operation.operation == 'delete',
      ),
      hasLength(1),
    );
  });

  test(
    'saving an entry keeps attachment identity, metadata and sync state',
    () async {
      final db = await openMemoryDatabase();
      final entries = EntriesRepository(db);
      final sync = SyncQueueRepository(db);
      const url = 'https://cdn.example.com/photo.jpg';
      final entry = MemoryEntry(
        id: 'entry-media',
        day: '2026-12-12',
        body: 'v1',
        photoUrls: const [url],
        createdAt: DateTime.utc(2026, 1, 1),
      );

      await entries.save(entry, now: DateTime.utc(2026, 1, 2));
      final row = await (db.select(
        db.mediaAttachments,
      )..where((t) => t.entryId.equals('entry-media'))).getSingle();
      await (db.update(
        db.mediaAttachments,
      )..where((t) => t.id.equals(row.id))).write(
        MediaAttachmentsCompanion(
          storagePath: const Value('couples/c/photo.jpg'),
          thumbPath: const Value('couples/c/photo-thumb.jpg'),
          width: const Value(800),
          height: const Value(600),
          checksum: const Value('abc123'),
          takenAt: Value(DateTime.utc(2026, 1, 1, 10)),
          syncState: const Value(SyncStates.synced),
          revision: const Value(3),
        ),
      );
      final operationsBefore = (await sync.pending()).length;

      await entries.save(
        entry.copyWith(body: 'v2'),
        now: DateTime.utc(2026, 1, 3),
      );

      final kept = await (db.select(
        db.mediaAttachments,
      )..where((t) => t.entryId.equals('entry-media'))).getSingle();
      expect(kept.id, row.id);
      expect(kept.position, 0);
      expect(kept.remoteUrl, url);
      expect(kept.storagePath, 'couples/c/photo.jpg');
      expect(kept.thumbPath, 'couples/c/photo-thumb.jpg');
      expect(kept.width, 800);
      expect(kept.height, 600);
      expect(kept.checksum, 'abc123');
      expect(kept.takenAt, DateTime.utc(2026, 1, 1, 10));
      expect(kept.syncState, SyncStates.synced);
      expect(kept.revision, 3);
      final operationsAfterKeep = await sync.pending();
      expect(operationsAfterKeep, hasLength(operationsBefore + 1));
      expect(
        operationsAfterKeep.where(
          (operation) =>
              operation.entityId == row.id &&
              operation.entityType == EntriesRepository.mediaEntityType,
        ),
        isEmpty,
      );

      await entries.save(
        MemoryEntry(
          id: entry.id,
          day: entry.day,
          body: 'v2',
          createdAt: entry.createdAt,
        ),
        now: DateTime.utc(2026, 1, 4),
      );
      expect(
        await (db.select(
          db.mediaAttachments,
        )..where((t) => t.entryId.equals('entry-media'))).get(),
        isEmpty,
      );
      final mediaDeletes = (await sync.pending()).where(
        (operation) =>
            operation.entityType == EntriesRepository.mediaEntityType &&
            operation.entityId == row.id &&
            operation.operation == 'delete',
      );
      expect(mediaDeletes, hasLength(1));
    },
  );

  test('settings round trip', () async {
    final db = await openMemoryDatabase();
    final settings = SettingsRepository(db);

    expect(await settings.load(), isNull);

    const notifications = NotificationSettings(
      categories: {
        NotificationCategory.capsuleReady: false,
        NotificationCategory.perspectivesReady: true,
        NotificationCategory.milestoneUpcoming: false,
        NotificationCategory.onThisDay: true,
        NotificationCategory.syncNeedsAttention: false,
      },
      quietHoursEnabled: true,
      quietHoursStart: 23 * 60,
      quietHoursEnd: 6 * 60,
    );
    const saved = AppSettings(
      locale: 'ro',
      themeMode: 'dark',
      discreet: true,
      welcomeSeen: true,
      viewYear: 2027,
      viewMonth: 2,
      selectedDay: 14,
      notifications: notifications,
      notificationTimezone: 'Europe/Bucharest',
    );
    await settings.save(saved, now: DateTime.utc(2026, 1, 1));

    var loaded = await settings.load();
    expect(loaded, isNotNull);
    expect(loaded!.locale, 'ro');
    expect(loaded.themeMode, 'dark');
    expect(loaded.discreet, isTrue);
    expect(loaded.welcomeSeen, isTrue);
    expect(loaded.viewYear, 2027);
    expect(loaded.viewMonth, 2);
    expect(loaded.selectedDay, 14);
    expect(loaded.notifications.toJson(), notifications.toJson());
    expect(loaded.notificationTimezone, 'Europe/Bucharest');

    await settings.save(
      saved.copyWith(themeMode: 'light', selectedDay: 3),
      now: DateTime.utc(2026, 1, 2),
    );
    loaded = await settings.load();
    expect(loaded!.themeMode, 'light');
    expect(loaded.selectedDay, 3);
    expect(loaded.notifications.toJson(), notifications.toJson());
    expect(await db.select(db.localSettings).get(), hasLength(1));
  });

  test('writes bump revision and queue sync_operations', () async {
    final db = await openMemoryDatabase();
    final entries = EntriesRepository(db);
    final sync = SyncQueueRepository(db);
    final entry = MemoryEntry(
      id: 'entry-1',
      day: '2026-12-12',
      body: 'v1',
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final first = DateTime.utc(2026, 1, 2);
    final second = DateTime.utc(2026, 1, 3);

    await entries.save(entry, now: first);
    var row = await (db.select(
      db.memoryEntries,
    )..where((table) => table.id.equals('entry-1'))).getSingle();
    expect(row.revision, 1);
    expect(row.createdAt, entry.createdAt);
    expect(row.updatedAt, first);
    expect(row.syncState, SyncStates.pending);
    expect(row.deletedAt, isNull);
    var operations = await sync.pending();
    expect(operations, hasLength(1));
    expect(operations.single.entityType, EntriesRepository.entityType);
    expect(operations.single.entityId, 'entry-1');
    expect(operations.single.operation, 'upsert');
    expect(jsonDecode(operations.single.payload!), {'revision': 1});

    await entries.save(entry.copyWith(body: 'v2'), now: second);
    row = await (db.select(
      db.memoryEntries,
    )..where((table) => table.id.equals('entry-1'))).getSingle();
    expect(row.revision, 2);
    expect(row.createdAt, entry.createdAt);
    expect(row.updatedAt, second);
    expect((await entries.all()).single.body, 'v2');
    operations = await sync.pending();
    expect(operations, hasLength(2));
    expect(jsonDecode(operations.last.payload!), {'revision': 2});

    await entries.savePerspective(
      const Perspective(day: '2026-12-12', author: 'Alex', body: 'one'),
      now: first,
    );
    await entries.savePerspective(
      const Perspective(day: '2026-12-12', author: 'Alex', body: 'two'),
      now: second,
    );
    final perspectiveRows = await db.select(db.perspectives).get();
    expect(perspectiveRows, hasLength(1));
    expect(perspectiveRows.single.revision, 2);
    final perspectiveOperations = (await sync.pending())
        .where(
          (operation) =>
              operation.entityType == EntriesRepository.perspectiveEntityType,
        )
        .toList();
    expect(perspectiveOperations, hasLength(2));

    await entries.deleteForever('entry-1', now: second);
    expect(await entries.all(), isEmpty);
    final deletes = (await sync.pending())
        .where((operation) => operation.operation == 'delete')
        .toList();
    expect(deletes.single.entityId, 'entry-1');
  });

  test('sync queue records failures and acknowledges operations', () async {
    final db = await openMemoryDatabase();
    final sync = SyncQueueRepository(db);

    final operation = await sync.enqueue(
      entityType: 'memory_entry',
      entityId: 'entry-1',
      operation: 'upsert',
      payload: '{}',
      now: DateTime.utc(2026, 1, 1),
    );
    var pending = await sync.pending();
    expect(pending.single.id, operation.id);
    expect(pending.single.attemptCount, 0);

    await sync.recordFailure(operation.id, now: DateTime.utc(2026, 1, 2));
    pending = await sync.pending();
    expect(pending.single.attemptCount, 1);
    expect(pending.single.updatedAt, DateTime.utc(2026, 1, 2));

    await sync.acknowledge(operation.id);
    expect(await sync.pending(), isEmpty);
  });

  test('trash purge matches the 30 day boundary', () async {
    final db = await openMemoryDatabase();
    final entries = EntriesRepository(db);
    final cutoff = DateTime.utc(2026, 12, 15, 12);
    MemoryEntry trashed(String id, DateTime? deletedAt) => MemoryEntry(
      id: id,
      day: '2026-12-12',
      createdAt: DateTime.utc(2026, 1, 1),
      deletedAt: deletedAt,
    );
    final before = trashed(
      'before',
      cutoff.subtract(const Duration(milliseconds: 1)),
    );
    final boundary = trashed('boundary', cutoff);
    final after = trashed('after', cutoff.add(const Duration(milliseconds: 1)));
    final live = trashed('live', null);

    for (final entry in [before, boundary, after, live]) {
      await entries.save(entry, now: DateTime.utc(2026, 1, 1));
    }

    final inMemory = purgeExpiredTrashForDate(
      AppData(entries: [before, boundary, after, live]),
      cutoff.add(trashRetention),
    );
    expect(inMemory.entries.map((entry) => entry.id).toSet(), {
      'after',
      'live',
    });

    await entries.purgeTrash(cutoff);
    expect((await entries.all()).map((entry) => entry.id).toSet(), {
      'after',
      'live',
    });
  });

  test('migration strategy runs the upgrade hook on schema bump', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-migration');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');

    final first = _VersionOneDatabase(NativeDatabase(file));
    await first
        .into(first.localSettings)
        .insert(
          LocalSettingsCompanion.insert(
            id: localSettingsId,
            updatedAt: DateTime.utc(2026, 1, 1),
            viewYear: 2026,
            viewMonth: 12,
            selectedDay: 12,
          ),
        );
    await first.close();

    final second = _VersionTwoDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(second.migration.onUpgrade, isNotNull);

    final settings = await second.select(second.localSettings).getSingle();
    expect(settings.id, localSettingsId);
    expect(settings.viewYear, 2026);
    expect(settings.notificationSettings, '{}');
    expect(settings.notificationTimezone, isNull);
    expect(second.upgradedFrom, 1);
    expect(second.upgradedTo, 2);

    final loaded = await SettingsRepository(second).load();
    expect(
      loaded!.notifications.isEnabled(NotificationCategory.capsuleReady),
      isTrue,
    );
    expect(loaded.notifications.quietHoursStart, 22 * 60);
  });
}
