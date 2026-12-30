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
import 'package:lovely_app/data/repositories/text_versions_repository.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:sqlite3/sqlite3.dart';

import 'test_support.dart';

const _pixel = 'cGhvdG8=';

AppData _fixture() => AppData(
  entries: [
    MemoryEntry(
      id: 'note-1',
      day: '2026-12-12',
      authorId: localPartnerProfileId,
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
      authorId: localProfileId,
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
      authorId: localProfileId,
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
      authorId: localProfileId,
      body: 'My view',
      bodyKey: 'demoPerspectiveNote',
      ready: true,
      revealedEarly: true,
    ),
    Perspective(
      day: '2026-12-12',
      authorId: localPartnerProfileId,
      body: 'Her view',
    ),
  ],
  profiles: const [
    Profile(
      id: localProfileId,
      displayName: 'Alexandru',
      avatar: 'avatar-1',
      locale: 'ro',
    ),
    Profile(
      id: localPartnerProfileId,
      displayName: 'Ioana',
      avatar: 'avatar-2',
      locale: 'en',
    ),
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
    expect(entry.authorId, expectedEntry.authorId);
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
  expect(actual.profiles, hasLength(expected.profiles.length));
  final profiles = {for (final profile in actual.profiles) profile.id: profile};
  for (final expectedProfile in expected.profiles) {
    final profile = profiles[expectedProfile.id]!;
    expect(profile.displayName, expectedProfile.displayName);
    expect(profile.avatar, expectedProfile.avatar);
    expect(profile.locale, expectedProfile.locale);
  }
  final perspectives = {
    for (final perspective in actual.perspectives)
      '${perspective.day}/${perspective.authorId}': perspective,
  };
  for (final expectedPerspective in expected.perspectives) {
    final perspective =
        perspectives['${expectedPerspective.day}/${expectedPerspective.authorId}']!;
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

AppDatabase _openVersion3({File? file, String? extra}) {
  final schema =
      jsonDecode(File('drift_schemas/drift_schema_v3.json').readAsStringSync())
          as Map<String, dynamic>;
  final statements = [
    for (final entity in schema['entities'] as List<dynamic>)
      _createTable(
        (entity as Map<String, dynamic>)['data'] as Map<String, dynamic>,
      ),
    ?extra,
    'PRAGMA user_version = 3;',
    "INSERT INTO sync_operations (id, entity_type, entity_id, operation, "
        "attempt_count, created_at, updated_at) VALUES "
        "('op-1', 'memory_entry', 'entry-1', 'upsert', 2, 0, 0);",
  ];
  void setup(Database raw) {
    if (raw.userVersion != 0) return;
    for (final statement in statements) {
      raw.execute(statement);
    }
  }

  final db = AppDatabase(
    file == null
        ? NativeDatabase.memory(setup: setup)
        : NativeDatabase(file, setup: setup),
  );
  if (file == null) addTearDown(db.close);
  return db;
}

String _createTable(Map<String, dynamic> table) {
  final columns = [
    for (final column in table['columns'] as List<dynamic>)
      '"${(column as Map<String, dynamic>)['name']}" '
          '${column['moor_type'] == 'string' ? 'TEXT' : 'INTEGER'}'
          '${column['nullable'] == true ? '' : ' NOT NULL'}',
  ];
  return 'CREATE TABLE "${table['name']}" (${columns.join(', ')});';
}

Future<void> _dropVersion7(AppDatabase db) async {
  await db.customStatement(
    'ALTER TABLE sync_operations DROP COLUMN account_id',
  );
  await db.customStatement('ALTER TABLE sync_operations DROP COLUMN couple_id');
}

Future<void> _dropVersion6(AppDatabase db) async {
  await _dropVersion7(db);
  await db.customStatement('DROP TABLE media_blobs');
  await db.customStatement(
    'ALTER TABLE media_attachments DROP COLUMN description',
  );
  await db.customStatement(
    'ALTER TABLE media_attachments DROP COLUMN byte_size',
  );
  await db.customStatement(
    'ALTER TABLE local_settings DROP COLUMN wifi_only_uploads',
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

    final loaded = await openAppData(db, prefs, AppData.seed());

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
    final again = await openAppData(db, prefs, AppData.seed());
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
      final loaded = await openAppData(db, prefs, AppData.seed());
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

    final seeded = await openAppData(db, prefs, AppData.seed());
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
      authorId: localProfileId,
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
        authorId: localProfileId,
        body: 'My view',
        bodyKey: 'demoPerspectiveNote',
        ready: true,
        revealedEarly: true,
      ),
      now: DateTime.utc(2026, 1, 1),
    );
    await entries.savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localPartnerProfileId,
        body: 'Her view',
      ),
      now: DateTime.utc(2026, 1, 2),
    );
    var perspectives = await entries.perspectives();
    expect(perspectives.map((perspective) => perspective.authorId), [
      localProfileId,
      localPartnerProfileId,
    ]);
    expect(perspectives.first.bodyKey, 'demoPerspectiveNote');
    expect(perspectives.first.ready, isTrue);
    expect(perspectives.first.revealedEarly, isTrue);

    await entries.savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localPartnerProfileId,
        body: 'Updated',
      ),
      now: DateTime.utc(2026, 1, 3),
    );
    perspectives = await entries.perspectives();
    expect(perspectives, hasLength(2));
    expect(
      perspectives
          .firstWhere(
            (perspective) => perspective.authorId == localPartnerProfileId,
          )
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

  test('reading by id returns only that entry with its own photos', () async {
    final db = await openMemoryDatabase();
    final entries = EntriesRepository(db);
    for (final id in ['first', 'second']) {
      await entries.save(
        MemoryEntry(
          id: id,
          day: '2026-12-12',
          authorId: localProfileId,
          kind: EntryKind.note,
          photos: ['$id-a', '$id-b'],
          createdAt: DateTime(2026, 12, 12),
        ),
      );
    }

    final found = await entries.byIds(['second']);

    expect(found.single.photos, ['second-a', 'second-b']);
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
      const Perspective(
        day: '2026-12-12',
        authorId: localProfileId,
        body: 'one',
      ),
      now: first,
    );
    await entries.savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localProfileId,
        body: 'two',
      ),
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

  test('v1 database migrates author names to profile ids', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-migration');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final schema =
        jsonDecode(
              File('drift_schemas/drift_schema_v1.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final statements = [
      for (final entity in schema['fixed_sql'] as List<dynamic>)
        for (final sql
            in (entity as Map<String, dynamic>)['sql'] as List<dynamic>)
          (sql as Map<String, dynamic>)['sql'] as String,
    ];

    final db = AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          for (final statement in statements) {
            raw.execute(statement);
          }
          raw.execute('PRAGMA user_version = 1;');
          raw.execute(
            "INSERT INTO day_pages (id, created_at, updated_at, couple_id, "
            "local_date) VALUES ('day-1', 0, 0, '$localCoupleId', "
            "'2026-12-12'), ('day-2', 0, 0, '$localCoupleId', '2026-12-13');",
          );
          raw.execute(
            "INSERT INTO memory_entries (id, created_at, updated_at, day_id, "
            "couple_id, author_id, author, kind, visibility) VALUES "
            "('entry-1', 0, 0, 'day-1', '$localCoupleId', NULL, 'Alex', "
            "'memory', 'shared');",
          );
          raw.execute(
            "INSERT INTO perspectives (id, created_at, updated_at, day_id, "
            "couple_id, author, body, body_key) VALUES "
            "('p-1', 1, 1, 'day-1', '$localCoupleId', 'Alex', 'Mine', "
            "'alexNote'), "
            "('p-2', 1, 1, 'day-1', '$localCoupleId', 'Mia', 'Theirs', "
            "'miaNote'), "
            "('p-3', 1, 1, 'day-2', '$localCoupleId', 'Mia', 'Second day', "
            "NULL), "
            "('p-4', 1, 1, 'day-1', '$localCoupleId', 'Zoe', 'Extra', NULL);",
          );
        },
      ),
    );
    addTearDown(db.close);

    final entry = await db.select(db.memoryEntries).getSingle();
    expect(entry.id, 'entry-1');
    expect(entry.authorId, localProfileId);

    final perspectiveRows = await db.select(db.perspectives).get();
    final perspectives = {
      for (final row in perspectiveRows) row.id: row.authorId,
    };
    expect(perspectives, {
      'p-1': localProfileId,
      'p-2': localPartnerProfileId,
      'p-3': localPartnerProfileId,
      'p-4': 'Zoe',
    });
    final bodyKeys = {for (final row in perspectiveRows) row.id: row.bodyKey};
    expect(bodyKeys['p-1'], 'demoPerspectiveNote');
    expect(bodyKeys['p-2'], 'demoPerspectiveReply');

    final profiles = await db.select(db.profiles).get();
    expect(profiles.map((profile) => profile.id), [localProfileId]);

    final columns = await db
        .customSelect('PRAGMA table_info(memory_entries);')
        .get();
    expect(
      columns.map((column) => column.read<String>('name')),
      isNot(contains('author')),
    );
    expect(
      await db
          .customSelect('PRAGMA user_version;')
          .getSingle()
          .then((row) => row.read<int>('user_version')),
      10,
    );
  });

  test('a version 2 database gains the notification settings', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v2');
    addTearDown(() => temp.deleteSync(recursive: true));
    final schema =
        jsonDecode(
              File('drift_schemas/drift_schema_v2.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final db = AppDatabase(
      NativeDatabase(
        File('${temp.path}${Platform.pathSeparator}lovely.sqlite'),
        setup: (raw) {
          for (final entity in schema['fixed_sql'] as List<dynamic>) {
            for (final sql
                in (entity as Map<String, dynamic>)['sql'] as List<dynamic>) {
              raw.execute((sql as Map<String, dynamic>)['sql'] as String);
            }
          }
          raw.execute('PRAGMA user_version = 2;');
          raw.execute(
            "INSERT INTO local_settings (id, updated_at, view_year, "
            "view_month, selected_day) VALUES ('$localSettingsId', 0, 2026, "
            "12, 12);",
          );
        },
      ),
    );
    addTearDown(db.close);

    final settings = await db.select(db.localSettings).getSingle();
    expect(settings.viewYear, 2026);
    expect(settings.notificationSettings, '{}');
    expect(settings.notificationTimezone, isNull);
    final loaded = await SettingsRepository(db).load();
    expect(loaded!.notifications.quietHoursStart, 22 * 60);
  });

  test('a version 3 outbox keeps its rows and gains retry columns', () async {
    final db = _openVersion3();

    final operation = (await SyncQueueRepository(db).pending()).single;

    expect(operation.attemptCount, 2);
    expect(operation.nextAttemptAt, isNull);
    expect(operation.failure, isNull);
    final columns = await db
        .customSelect('PRAGMA table_info(memory_entries);')
        .get();
    expect(
      columns.map((column) => column.read<String>('name')),
      contains('was_pushed'),
    );
  });

  test('an interrupted recovery row does not hide the owner', () async {
    final db = await openMemoryDatabase();
    final entries = EntriesRepository(db);
    await SyncAccount(db).claimUser('owner');
    await SyncAccount(db).startRecovery('owner');
    await entries.save(
      MemoryEntry(
        id: 'note-1',
        day: '2026-12-12',
        authorId: 'owner',
        createdAt: DateTime.utc(2026, 12, 12),
      ),
    );

    await entries.deleteForever('note-1');

    expect(await entries.all(), isEmpty);
  });

  test('a version 9 database gains date ideas', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v9');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await current.customStatement('DROP TABLE date_ideas');
    await current.customStatement('PRAGMA user_version = 9');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect(await db.select(db.dateIdeas).get(), isEmpty);
  });

  test('a version 8 database gains comments and hearts', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v8');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await current.customStatement('DROP TABLE comments');
    await current.customStatement('DROP TABLE reactions');
    await current.customStatement('DROP TABLE date_ideas');
    await current.customStatement('PRAGMA user_version = 8');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect(await db.select(db.comments).get(), isEmpty);
    expect(await db.select(db.reactions).get(), isEmpty);
  });

  test('a version 7 database gains revisions and pulls again', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v7');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await SyncQueueRepository(
      current,
    ).enqueue(entityType: 'memory_entry', entityId: 'a', operation: 'delete');
    await current.customStatement(
      "INSERT INTO sync_cursors (scope, updated_at) VALUES ('a/b', 'x')",
    );
    await current.customStatement('DROP TABLE sync_revisions');
    await current.customStatement('DROP TABLE text_versions');
    await current.customStatement('PRAGMA user_version = 7');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect(await db.select(db.syncCursors).get(), isEmpty);
    final versions = TextVersionsRepository(db);
    expect(await versions.revision('memory_entry', 'a'), isNull);
    expect(await versions.revision('memory_entry', 'new'), 0);
    expect(await db.select(db.textVersions).get(), isEmpty);
  });

  test('a version 6 outbox keeps its rows and gains its account', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v6');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await SyncQueueRepository(
      current,
    ).enqueue(entityType: 'memory_entry', entityId: 'a', operation: 'upsert');
    await _dropVersion7(current);
    await current.customStatement(
      'ALTER TABLE sync_accounts DROP COLUMN couple_id',
    );
    await current.customStatement('PRAGMA user_version = 6');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final operation = (await SyncQueueRepository(db).pending()).single;

    expect(operation.entityId, 'a');
    expect(operation.accountId, isNull);
    expect(operation.coupleId, isNull);
    expect(await db.select(db.syncAccounts).get(), isEmpty);
  });

  test('a version 4 database gains the pull cursors', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v4');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await current.customStatement('DROP TABLE sync_cursors');
    await current.customStatement('DROP TABLE sync_accounts');
    await _dropVersion6(current);
    await current.customStatement('PRAGMA user_version = 4');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    expect(await db.select(db.syncCursors).get(), isEmpty);
    expect(await db.select(db.syncAccounts).get(), isEmpty);
  });

  test('a version 5 database queues the photos it never uploaded', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-v5');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final current = AppDatabase(NativeDatabase(file));
    await EntriesRepository(current).save(
      MemoryEntry(
        id: 'note-1',
        day: '2026-12-12',
        photos: const [_pixel],
        createdAt: DateTime.utc(2026, 12, 12),
      ),
    );
    await current.customStatement('DELETE FROM sync_operations');
    await _dropVersion6(current);
    await current.customStatement(
      'ALTER TABLE sync_accounts DROP COLUMN couple_id',
    );
    await current.customStatement('PRAGMA user_version = 5');
    await current.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final operation = (await SyncQueueRepository(db).pending()).single;
    final photo = await db.select(db.mediaAttachments).getSingle();
    expect(operation.entityType, EntriesRepository.mediaEntityType);
    expect(operation.entityId, photo.id);
    expect(photo.localBase64, _pixel);
    expect(photo.description, isEmpty);
    expect(await db.select(db.mediaBlobs).get(), isEmpty);
    expect(await SettingsRepository(db).wifiOnlyUploads(), isFalse);
  });

  test('a failed upgrade leaves the database at its old version', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-drift-rollback');
    addTearDown(() => temp.deleteSync(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}lovely.sqlite');
    final broken = _openVersion3(
      file: file,
      extra: 'ALTER TABLE sync_operations ADD COLUMN failure TEXT;',
    );
    await expectLater(
      broken.select(broken.syncOperations).get(),
      throwsA(anything),
    );
    await broken.close();

    final raw = sqlite3.open(file.path);
    addTearDown(raw.dispose);
    final columns = raw.select('PRAGMA table_info(sync_operations);');

    expect(
      columns.map((column) => column['name']),
      isNot(contains('next_attempt_at')),
    );
    expect(raw.userVersion, 3);
  });

  test('legacy JSON author names map to local profile ids per day', () async {
    final legacy = {
      'entries': [
        {
          'id': 'entry-1',
          'day': '2026-12-12',
          'author': 'Alex',
          'createdAt': '2026-12-12T08:00:00.000Z',
        },
      ],
      'perspectives': [
        {'day': '2026-12-12', 'author': 'Alex', 'body': 'Mine'},
        {'day': '2026-12-12', 'author': 'Mia', 'body': 'Theirs'},
      ],
    };
    final parsed = AppData.fromJson(legacy);
    expect(parsed.entries.single.authorId, isEmpty);
    expect(parsed.perspectives.map((p) => p.authorId), ['', '']);

    final prefs = await mockPreferences({storageKey: jsonEncode(legacy)});
    final db = await openMemoryDatabase();
    final loaded = await openAppData(db, prefs, AppData.seed());

    expect(loaded.entries.single.authorId, localProfileId);
    expect(loaded.perspectives.map((p) => p.authorId), [
      localProfileId,
      localPartnerProfileId,
    ]);
    expect(loaded.encode(), isNot(contains('Alex')));
    expect(loaded.encode(), isNot(contains('Mia')));
  });

  test('perspectives are unique per day and author', () async {
    final db = await openMemoryDatabase();
    await EntriesRepository(db).savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localProfileId,
        body: 'one',
      ),
    );
    await EntriesRepository(db).savePerspective(
      const Perspective(
        day: '2026-12-12',
        authorId: localPartnerProfileId,
        body: 'two',
      ),
    );
    expect(
      (await EntriesRepository(db).perspectives()).map((p) => p.authorId),
      [localProfileId, localPartnerProfileId],
    );
    expect(await db.select(db.perspectives).get(), hasLength(2));
  });
}
