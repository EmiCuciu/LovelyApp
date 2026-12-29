import 'package:drift/drift.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'sync_queue_repository.dart';

/// Reads and writes the couple's date ideas.
///
/// Every queued write lands in `sync_operations` in the same transaction.
class DateIdeasRepository {
  DateIdeasRepository(this._db, {SyncQueueRepository? sync})
    : _sync = sync ?? SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncQueueRepository _sync;

  static const entityType = 'date_idea';

  Future<List<DateIdea>> all() async {
    final rows =
        await (_db.select(_db.dateIdeas)..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
            .get();
    return [
      for (final row in rows)
        DateIdea(
          id: row.id,
          title: row.title,
          details: row.details,
          status: DateIdeaStatus.values.byName(row.status),
          plannedDate: row.plannedDate,
          createdAt: row.createdAt,
        ),
    ];
  }

  Future<void> save(DateIdea idea, {DateTime? now, bool queue = true}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final send = queue && !await _neverUploads(await _row(idea.id), idea.id);
      await _db
          .into(_db.dateIdeas)
          .insertOnConflictUpdate(
            DateIdeasCompanion.insert(
              id: idea.id,
              createdAt: idea.createdAt.toUtc(),
              updatedAt: stamp,
              syncState: Value(send ? SyncStates.pending : SyncStates.local),
              title: idea.title,
              details: idea.details,
              status: idea.status.name,
              plannedDate: Value(idea.plannedDate),
            ),
          );
      if (send) await _enqueue(idea.id, 'upsert', stamp);
    });
  }

  Future<void> delete(String id, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final row = await _row(id);
      if (row == null) return;
      final send = row.wasPushed || !await _neverUploads(row, id);
      await (_db.delete(_db.dateIdeas)..where((t) => t.id.equals(id))).go();
      await _sync.discardKept(entityType, id);
      if (send) await _enqueue(id, 'delete', stamp);
    });
  }

  Future<DateIdeaRow?> _row(String id) => (_db.select(
    _db.dateIdeas,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<bool> _neverUploads(DateIdeaRow? row, String id) async {
    if (await _sync.isKept(entityType, id)) return true;
    return row != null &&
        !row.wasPushed &&
        row.syncState == SyncStates.local &&
        !await _sync.hasPending(entityType, id);
  }

  Future<void> _enqueue(String id, String operation, DateTime stamp) =>
      _sync.enqueue(
        entityType: entityType,
        entityId: id,
        operation: operation,
        now: stamp,
      );
}
