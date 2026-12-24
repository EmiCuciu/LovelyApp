import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/database.dart';
import '../models.dart';

/// Reads and writes the offline mutation queue (APP_DESIGN.md §12).
///
/// Repositories enqueue a row inside the same transaction as the write it
/// describes, so the queue can never disagree with the data.
class SyncQueueRepository {
  SyncQueueRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  /// Queues one local mutation and returns it.
  Future<SyncOperation> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    String? payload,
    DateTime? now,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    final row = SyncOperationRow(
      id: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      attemptCount: 0,
      createdAt: stamp,
      updatedAt: stamp,
    );
    await _db.into(_db.syncOperations).insert(row);
    return _toModel(row);
  }

  /// Every queued mutation, oldest first.
  Future<List<SyncOperation>> pending() async {
    final rows =
        await (_db.select(_db.syncOperations)..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.rowId),
            ]))
            .get();
    return rows.map(_toModel).toList();
  }

  /// Whether a local change of this entity still has to reach the server.
  Future<bool> hasPending(String entityType, String entityId) async {
    final rows =
        await (_db.select(_db.syncOperations)
              ..where(
                (t) =>
                    t.entityType.equals(entityType) &
                    t.entityId.equals(entityId),
              )
              ..limit(1))
            .get();
    return rows.isNotEmpty;
  }

  /// Removes a mutation once the server acknowledged it.
  Future<void> acknowledge(String id) async {
    await (_db.delete(_db.syncOperations)..where((t) => t.id.equals(id))).go();
  }

  /// Bumps the attempt count after a failed push; the row stays queued.
  ///
  /// A non-null [failure] parks the row until the user retries or edits again.
  Future<void> recordFailure(
    String id, {
    DateTime? now,
    DateTime? nextAttemptAt,
    String? failure,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final row = await (_db.select(
        _db.syncOperations,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return;
      await (_db.update(
        _db.syncOperations,
      )..where((t) => t.id.equals(id))).write(
        SyncOperationsCompanion(
          attemptCount: Value(row.attemptCount + 1),
          updatedAt: Value(stamp),
          nextAttemptAt: Value(nextAttemptAt?.toUtc()),
          failure: Value(failure),
        ),
      );
    });
  }

  /// Makes parked and delayed rows due again.
  Future<void> resetRetries({bool includeFailed = false}) async {
    final update = _db.update(_db.syncOperations);
    if (!includeFailed) update.where((t) => t.failure.isNull());
    await update.write(
      SyncOperationsCompanion(
        nextAttemptAt: const Value(null),
        failure: includeFailed ? const Value(null) : const Value.absent(),
      ),
    );
  }

  SyncOperation _toModel(SyncOperationRow row) => SyncOperation(
    id: row.id,
    entityType: row.entityType,
    entityId: row.entityId,
    operation: row.operation,
    payload: row.payload,
    attemptCount: row.attemptCount,
    nextAttemptAt: row.nextAttemptAt,
    failure: row.failure,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
