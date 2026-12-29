import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'responses_repository.dart';
import 'sync_queue_repository.dart';

/// Reads and writes the couple's profiles, mirroring `public.profiles`.
///
/// Until authentication lands the only row is the local demo profile
/// ([localProfileId]). On first sign-in [adopt] moves its content to the real
/// user id in one transaction, so the offline queue never sees a half-moved
/// row.
class ProfilesRepository {
  ProfilesRepository(this._db, {SyncQueueRepository? sync})
    : _sync = sync ?? SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncQueueRepository _sync;

  static const entityType = 'profile';
  static const entryEntityType = 'memory_entry';
  static const perspectiveEntityType = 'perspective';
  static const mediaEntityType = 'media_attachment';

  /// Every profile, oldest first.
  Future<List<Profile>> all() async {
    final rows = await (_db.select(
      _db.profiles,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();
    return rows.map(_toModel).toList();
  }

  /// Inserts or updates [profile] and queues the sync operation.
  Future<void> save(Profile profile, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.profiles,
      )..where((t) => t.id.equals(profile.id))).getSingleOrNull();
      final revision = (existing?.revision ?? 0) + 1;
      await _db
          .into(_db.profiles)
          .insertOnConflictUpdate(
            ProfilesCompanion.insert(
              id: profile.id,
              createdAt: existing?.createdAt ?? stamp,
              updatedAt: stamp,
              revision: Value(revision),
              syncState: const Value(SyncStates.pending),
              displayName: Value(profile.displayName),
              avatarMediaId: Value(profile.avatar),
              locale: Value(profile.locale),
            ),
          );
      await _sync.enqueue(
        entityType: entityType,
        entityId: profile.id,
        operation: 'upsert',
        payload: jsonEncode({'revision': revision}),
        now: stamp,
      );
    });
  }

  Future<void> retirePartners(String? userId) =>
      (_db.update(_db.profiles)
            ..where((t) => t.id.isNotIn([localProfileId, ?userId])))
          .write(ProfilesCompanion(deletedAt: Value(DateTime.now().toUtc())));

  /// Makes sure the single local demo profile exists, creating it when absent.
  Future<Profile> ensureLocalProfile({DateTime? now}) async {
    final existing = await (_db.select(
      _db.profiles,
    )..where((t) => t.id.equals(localProfileId))).getSingleOrNull();
    if (existing != null) return _toModel(existing);
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db
        .into(_db.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: localProfileId,
            createdAt: stamp,
            updatedAt: stamp,
          ),
        );
    return const Profile(id: localProfileId);
  }

  /// Re-owns the local demo content to the signed-in [userId].
  ///
  /// Inserts the real profile, rewrites the author/owner ids of entries,
  /// perspectives and photos, bumps their revision, marks them pending and
  /// queues their upsert, then removes the local profile row.
  Future<void> adopt(
    String userId, {
    String? displayName,
    DateTime? now,
  }) async {
    if (userId == localProfileId) return;
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final local = await (_db.select(
        _db.profiles,
      )..where((t) => t.id.equals(localProfileId))).getSingleOrNull();
      final existing = await (_db.select(
        _db.profiles,
      )..where((t) => t.id.equals(userId))).getSingleOrNull();
      final revision = (existing?.revision ?? 0) + 1;
      await _db
          .into(_db.profiles)
          .insertOnConflictUpdate(
            ProfilesCompanion.insert(
              id: userId,
              createdAt: existing?.createdAt ?? local?.createdAt ?? stamp,
              updatedAt: stamp,
              revision: Value(revision),
              syncState: const Value(SyncStates.pending),
              displayName: Value(
                displayName ??
                    existing?.displayName ??
                    local?.displayName ??
                    '',
              ),
              avatarMediaId: Value(
                existing?.avatarMediaId ?? local?.avatarMediaId,
              ),
              locale: Value(existing?.locale ?? local?.locale ?? 'en'),
            ),
          );
      await _sync.enqueue(
        entityType: entityType,
        entityId: userId,
        operation: 'upsert',
        payload: jsonEncode({'revision': revision}),
        now: stamp,
      );

      final entries = await (_db.select(
        _db.memoryEntries,
      )..where((t) => t.authorId.equals(localProfileId))).get();
      for (final row in entries) {
        final next = row.revision + 1;
        await (_db.update(
          _db.memoryEntries,
        )..where((t) => t.id.equals(row.id))).write(
          MemoryEntriesCompanion(
            authorId: Value(userId),
            revision: Value(next),
            updatedAt: Value(stamp),
            syncState: const Value(SyncStates.pending),
          ),
        );
        await _sync.enqueue(
          entityType: entryEntityType,
          entityId: row.id,
          operation: 'upsert',
          payload: jsonEncode({'revision': next}),
          now: stamp,
        );
      }

      final perspectives = await (_db.select(
        _db.perspectives,
      )..where((t) => t.authorId.equals(localProfileId))).get();
      for (final row in perspectives) {
        final next = row.revision + 1;
        await (_db.update(
          _db.perspectives,
        )..where((t) => t.id.equals(row.id))).write(
          PerspectivesCompanion(
            authorId: Value(userId),
            revision: Value(next),
            updatedAt: Value(stamp),
            syncState: const Value(SyncStates.pending),
          ),
        );
        await _sync.enqueue(
          entityType: perspectiveEntityType,
          entityId: row.id,
          operation: 'upsert',
          payload: jsonEncode({'revision': next}),
          now: stamp,
        );
      }

      final media = await (_db.select(
        _db.mediaAttachments,
      )..where((t) => t.ownerId.equals(localProfileId))).get();
      for (final row in media) {
        final next = row.revision + 1;
        await (_db.update(
          _db.mediaAttachments,
        )..where((t) => t.id.equals(row.id))).write(
          MediaAttachmentsCompanion(
            ownerId: Value(userId),
            revision: Value(next),
            updatedAt: Value(stamp),
            syncState: const Value(SyncStates.pending),
          ),
        );
        await _sync.enqueue(
          entityType: mediaEntityType,
          entityId: row.id,
          operation: 'upsert',
          payload: jsonEncode({'revision': next}),
          now: stamp,
        );
      }

      final comments = await (_db.select(
        _db.comments,
      )..where((t) => t.authorId.equals(localProfileId))).get();
      for (final row in comments) {
        await (_db.update(
          _db.comments,
        )..where((t) => t.id.equals(row.id))).write(
          CommentsCompanion(
            authorId: Value(userId),
            updatedAt: Value(stamp),
            syncState: const Value(SyncStates.pending),
          ),
        );
        await _sync.enqueue(
          entityType: ResponsesRepository.commentEntityType,
          entityId: row.id,
          operation: 'upsert',
          now: stamp,
        );
      }

      final reactions = await (_db.select(
        _db.reactions,
      )..where((t) => t.authorId.equals(localProfileId))).get();
      for (final row in reactions) {
        await (_db.update(_db.reactions)..where(
              (t) =>
                  t.entryId.equals(row.entryId) &
                  t.authorId.equals(localProfileId),
            ))
            .write(
              ReactionsCompanion(
                authorId: Value(userId),
                syncState: const Value(SyncStates.pending),
              ),
            );
        await _sync.enqueue(
          entityType: ResponsesRepository.reactionEntityType,
          entityId: row.entryId,
          operation: 'upsert',
          now: stamp,
        );
      }

      await (_db.delete(
        _db.profiles,
      )..where((t) => t.id.equals(localProfileId))).go();
    });
  }

  Profile _toModel(ProfileRow row) => Profile(
    id: row.id,
    displayName: row.displayName,
    avatar: row.avatarMediaId,
    former: row.deletedAt != null,
    locale: row.locale,
  );
}
