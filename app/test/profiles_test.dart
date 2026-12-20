import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/converters.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/media_repository.dart';
import 'package:lovely_app/data/repositories/profiles_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';

import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ensureLocalProfile keeps a single local profile row', () async {
    final db = await openMemoryDatabase();
    final profiles = ProfilesRepository(db);

    final first = await profiles.ensureLocalProfile(
      now: DateTime.utc(2026, 1, 1),
    );
    final second = await profiles.ensureLocalProfile(
      now: DateTime.utc(2026, 1, 2),
    );

    expect(first.id, localProfileId);
    expect(second.id, localProfileId);
    final stored = await profiles.all();
    expect(stored, hasLength(1));
    expect(stored.single.id, localProfileId);
    expect(stored.single.locale, 'en');
    final row = await db.select(db.profiles).getSingle();
    expect(row.createdAt, DateTime.utc(2026, 1, 1));
  });

  test(
    'save inserts and updates profiles with revision and sync queue',
    () async {
      final db = await openMemoryDatabase();
      final profiles = ProfilesRepository(db);
      final sync = SyncQueueRepository(db);

      await profiles.save(
        const Profile(
          id: 'user-1',
          displayName: 'Alexandru',
          avatarMediaId: 'media-avatar',
          locale: 'ro',
        ),
        now: DateTime.utc(2026, 1, 1),
      );
      var row = await (db.select(
        db.profiles,
      )..where((t) => t.id.equals('user-1'))).getSingle();
      expect(row.displayName, 'Alexandru');
      expect(row.avatarMediaId, 'media-avatar');
      expect(row.locale, 'ro');
      expect(row.revision, 1);
      expect(row.syncState, SyncStates.pending);
      expect(row.createdAt, DateTime.utc(2026, 1, 1));
      var operations = await sync.pending();
      expect(operations, hasLength(1));
      expect(operations.single.entityType, ProfilesRepository.entityType);
      expect(operations.single.entityId, 'user-1');
      expect(operations.single.operation, 'upsert');
      expect(jsonDecode(operations.single.payload!), {'revision': 1});

      await profiles.save(
        const Profile(id: 'user-1', displayName: 'Alex', locale: 'en'),
        now: DateTime.utc(2026, 1, 2),
      );
      row = await (db.select(
        db.profiles,
      )..where((t) => t.id.equals('user-1'))).getSingle();
      expect(row.displayName, 'Alex');
      expect(row.avatarMediaId, isNull);
      expect(row.locale, 'en');
      expect(row.revision, 2);
      expect(row.createdAt, DateTime.utc(2026, 1, 1));
      expect(row.updatedAt, DateTime.utc(2026, 1, 2));
      operations = await sync.pending();
      expect(operations, hasLength(2));
      expect(jsonDecode(operations.last.payload!), {'revision': 2});

      final stored = await profiles.all();
      expect(stored.single.displayName, 'Alex');
    },
  );

  test('adopt re-owns local content in one transaction', () async {
    final db = await openMemoryDatabase(
      seed: AppData(
        profiles: const [Profile(id: localProfileId)],
        entries: [
          MemoryEntry(
            id: 'mine',
            day: '2026-12-12',
            authorId: localProfileId,
            body: 'My note',
            createdAt: DateTime.utc(2026, 1, 1),
            photos: const ['cGhvdG8='],
          ),
          MemoryEntry(
            id: 'theirs',
            day: '2026-12-12',
            authorId: localPartnerProfileId,
            body: 'Their note',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        ],
        perspectives: const [
          Perspective(
            day: '2026-12-12',
            authorId: localProfileId,
            body: 'Mine',
          ),
          Perspective(
            day: '2026-12-12',
            authorId: localPartnerProfileId,
            body: 'Theirs',
          ),
        ],
      ),
    );
    final media = MediaRepository(db);
    await media.add(
      const MediaAttachment(id: 'photo-1', storagePath: 'couples/c/photo.jpg'),
      now: DateTime.utc(2026, 1, 1),
    );
    await (db.update(db.mediaAttachments)..where((t) => t.id.equals('photo-1')))
        .write(const MediaAttachmentsCompanion(ownerId: Value(localProfileId)));
    final profiles = ProfilesRepository(db);
    final entries = EntriesRepository(db);
    final sync = SyncQueueRepository(db);

    await profiles.adopt(
      'user-1',
      displayName: 'Alexandru',
      now: DateTime.utc(2026, 1, 3),
    );

    final storedProfiles = await profiles.all();
    expect(storedProfiles.map((p) => p.id), ['user-1']);
    expect(storedProfiles.single.displayName, 'Alexandru');
    expect(storedProfiles.single.locale, 'en');

    final entriesById = {
      for (final entry in await entries.all()) entry.id: entry,
    };
    expect(entriesById['mine']!.authorId, 'user-1');
    expect(entriesById['theirs']!.authorId, localPartnerProfileId);
    final entryRows = {
      for (final row in await db.select(db.memoryEntries).get()) row.id: row,
    };
    expect(entryRows['mine']!.revision, 2);
    expect(entryRows['mine']!.syncState, SyncStates.pending);
    expect(entryRows['theirs']!.revision, 1);

    final perspectives = {
      for (final perspective in await entries.perspectives())
        perspective.authorId: perspective,
    };
    expect(perspectives.keys, containsAll(['user-1', localPartnerProfileId]));
    expect(perspectives['user-1']!.body, 'Mine');
    final perspectiveRows = {
      for (final row in await db.select(db.perspectives).get())
        row.authorId: row,
    };
    expect(perspectiveRows['user-1']!.revision, 2);
    expect(perspectiveRows['user-1']!.syncState, SyncStates.pending);
    expect(perspectiveRows[localPartnerProfileId]!.revision, 1);

    final photo = await (db.select(
      db.mediaAttachments,
    )..where((t) => t.id.equals('photo-1'))).getSingle();
    expect(photo.ownerId, 'user-1');
    expect(photo.revision, 2);
    expect(photo.syncState, SyncStates.pending);

    final operations = await sync.pending();
    expect(
      operations.where(
        (operation) =>
            operation.entityType == ProfilesRepository.entityType &&
            operation.entityId == 'user-1',
      ),
      hasLength(1),
    );
    expect(
      operations.where(
        (operation) =>
            operation.entityType == EntriesRepository.entityType &&
            operation.entityId == 'mine',
      ),
      hasLength(2),
    );
    expect(
      operations.where(
        (operation) =>
            operation.entityType == EntriesRepository.perspectiveEntityType &&
            operation.entityId == perspectiveRows['user-1']!.id,
      ),
      hasLength(2),
    );
    expect(
      operations.where(
        (operation) =>
            operation.entityType == MediaRepository.entityType &&
            operation.entityId == 'photo-1',
      ),
      hasLength(2),
    );
  });

  test('adopt is a no-op for the local profile id', () async {
    final db = await openMemoryDatabase(
      seed: AppData(profiles: const [Profile(id: localProfileId)]),
    );
    final profiles = ProfilesRepository(db);

    await profiles.adopt(localProfileId, displayName: 'Ignored');

    final stored = await profiles.all();
    expect(stored.map((p) => p.id), [localProfileId]);
    expect(stored.single.displayName, isEmpty);
  });

  test('adoptProfile updates state and database', () async {
    final initial = AppData(
      profiles: const [
        Profile(id: localProfileId, displayName: 'Local'),
        Profile(id: localPartnerProfileId, displayName: 'Ioana'),
      ],
      entries: [
        MemoryEntry(
          id: 'mine',
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'My note',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ],
      perspectives: const [
        Perspective(day: '2026-12-12', authorId: localProfileId, body: 'Mine'),
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'Theirs',
        ),
      ],
    );
    final db = await openMemoryDatabase(seed: initial);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(initial),
        currentUserIdProvider.overrideWithValue('user-1'),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(currentProfileProvider), isNull);
    expect(container.read(partnerProfileProvider)!.id, localProfileId);
    final notifier = container.read(appDataProvider.notifier);
    notifier.adoptProfile('user-1', displayName: 'Alexandru');
    await notifier.pendingWrites;

    final data = container.read(appDataProvider);
    expect(data.entries.single.authorId, 'user-1');
    expect(
      data.perspectives.firstWhere((p) => p.body == 'Mine').authorId,
      'user-1',
    );
    expect(
      data.perspectives.firstWhere((p) => p.body == 'Theirs').authorId,
      localPartnerProfileId,
    );
    expect(
      data.profiles.map((p) => p.id),
      containsAll(['user-1', localPartnerProfileId]),
    );
    expect(
      data.profiles.firstWhere((p) => p.id == 'user-1').displayName,
      'Alexandru',
    );
    expect(container.read(currentProfileProvider)!.displayName, 'Alexandru');
    expect(container.read(partnerProfileProvider)!.displayName, 'Ioana');

    final stored = await ProfilesRepository(db).all();
    expect(
      stored.map((p) => p.id),
      containsAll([localPartnerProfileId, 'user-1']),
    );
    expect(stored.map((p) => p.id), isNot(contains(localProfileId)));
    expect(stored.firstWhere((p) => p.id == 'user-1').displayName, 'Alexandru');

    final storedEntry = (await EntriesRepository(db).all()).single;
    expect(storedEntry.authorId, 'user-1');
  });
}
