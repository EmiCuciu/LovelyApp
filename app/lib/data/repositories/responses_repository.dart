import 'package:drift/drift.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'entries_repository.dart';
import 'sync_queue_repository.dart';

/// Reads and writes the comments and hearts on memory entries.
///
/// Every queued write lands in `sync_operations` in the same transaction. A
/// heart is queued under its entry id, so only its latest state is sent.
class ResponsesRepository {
  ResponsesRepository(this._db, {SyncQueueRepository? sync})
    : _sync = sync ?? SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncQueueRepository _sync;

  static const commentEntityType = 'comment';
  static const reactionEntityType = 'reaction';

  Future<List<Comment>> comments() async {
    final rows =
        await (_db.select(_db.comments)..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
            .get();
    return [
      for (final row in rows)
        Comment(
          id: row.id,
          entryId: row.entryId,
          authorId: row.authorId,
          body: row.body,
          createdAt: row.createdAt,
        ),
    ];
  }

  Future<List<Reaction>> reactions() async {
    final rows =
        await (_db.select(_db.reactions)..orderBy([
              (t) => OrderingTerm.asc(t.entryId),
              (t) => OrderingTerm.asc(t.authorId),
            ]))
            .get();
    return [
      for (final row in rows)
        Reaction(entryId: row.entryId, authorId: row.authorId),
    ];
  }

  Future<void> saveComment(
    Comment comment, {
    DateTime? now,
    bool queue = true,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final send = queue && !await neverUploads(comment.entryId);
      await _db
          .into(_db.comments)
          .insertOnConflictUpdate(
            CommentsCompanion.insert(
              id: comment.id,
              createdAt: comment.createdAt.toUtc(),
              updatedAt: stamp,
              syncState: Value(send ? SyncStates.pending : SyncStates.local),
              entryId: comment.entryId,
              authorId: comment.authorId,
              body: comment.body,
            ),
          );
      if (send) {
        await _enqueue(commentEntityType, comment.id, 'upsert', stamp);
      }
    });
  }

  Future<void> deleteComment(String id, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.comments,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return;
      await (_db.delete(_db.comments)..where((t) => t.id.equals(id))).go();
      if (row.wasPushed || !await neverUploads(row.entryId)) {
        await _sync.discardKept(commentEntityType, id);
        await _enqueue(commentEntityType, id, 'delete', stamp);
      }
    });
  }

  Future<void> setReaction(
    String entryId,
    String authorId, {
    required bool reacted,
    DateTime? now,
    bool queue = true,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final send =
          queue &&
          (!await neverUploads(entryId) || !reacted && await _wasSent(entryId));
      if (reacted) {
        await _db
            .into(_db.reactions)
            .insert(
              ReactionsCompanion.insert(
                entryId: entryId,
                authorId: authorId,
                createdAt: stamp,
                syncState: Value(send ? SyncStates.pending : SyncStates.local),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      } else {
        await (_db.delete(_db.reactions)..where(
              (t) => t.entryId.equals(entryId) & t.authorId.equals(authorId),
            ))
            .go();
      }
      if (send) {
        await _enqueue(reactionEntityType, entryId, 'upsert', stamp);
      }
    });
  }

  Future<bool> _wasSent(String entryId) async {
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entryId))).getSingleOrNull();
    return entry?.wasPushed ?? false;
  }

  /// Whether the memory stays on this device: kept there, or never sent and
  /// with nothing left in the queue that would send it.
  Future<bool> neverUploads(String entryId) async {
    const types = [
      EntriesRepository.entityType,
      EntriesRepository.milestoneEntityType,
    ];
    for (final type in types) {
      if (await _sync.isKept(type, entryId)) return true;
    }
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entryId))).getSingleOrNull();
    if (entry == null || entry.wasPushed) return false;
    for (final type in types) {
      if (await _sync.hasPending(type, entryId)) return false;
    }
    return true;
  }

  Future<bool> hasResponses(String entryId) async =>
      (await comments()).any((comment) => comment.entryId == entryId) ||
      (await reactions()).any((reaction) => reaction.entryId == entryId);

  Future<void> removeForEntry(String entryId) async {
    await (_db.delete(
      _db.comments,
    )..where((t) => t.entryId.equals(entryId))).go();
    await (_db.delete(
      _db.reactions,
    )..where((t) => t.entryId.equals(entryId))).go();
  }

  Future<void> _enqueue(
    String entityType,
    String entityId,
    String operation,
    DateTime stamp,
  ) => _sync.enqueue(
    entityType: entityType,
    entityId: entityId,
    operation: operation,
    now: stamp,
  );
}
