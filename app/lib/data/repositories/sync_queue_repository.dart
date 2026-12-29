import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/database.dart';
import '../models.dart';
import '../sync/sync_account.dart';
import 'day_pages_repository.dart';
import 'responses_repository.dart';

const keptOnDeviceFailure = 'kept_on_device';

Set<String> keptOnDeviceIds(Iterable<SyncOperation> operations) => {
  for (final operation in operations)
    if (operation.failure == keptOnDeviceFailure &&
        operation.entityType != ResponsesRepository.reactionEntityType)
      operation.entityId,
};

bool _isKeptAlone(String entityType) =>
    entityType == ResponsesRepository.reactionEntityType ||
    DayPagesRepository.entityTypes.contains(entityType);

List<SyncOperation> sendableOperations(List<SyncOperation> operations) {
  final keptOnDevice = keptOnDeviceIds(operations);
  return [
    for (final operation in operations)
      if (_isKeptAlone(operation.entityType)
          ? operation.failure != keptOnDeviceFailure
          : !keptOnDevice.contains(operation.entityId))
        operation,
  ];
}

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
    final owner = await (_db.select(
      _db.syncAccounts,
    )..where((t) => t.id.equals(accountBindingId))).getSingleOrNull();
    final row = SyncOperationRow(
      id: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      attemptCount: 0,
      createdAt: stamp,
      updatedAt: stamp,
      accountId: owner?.userId,
      coupleId: owner?.coupleId,
    );
    await _db.into(_db.syncOperations).insert(row);
    return _toModel(row);
  }

  /// Every queued mutation, oldest first.
  Future<List<SyncOperation>> pending() async {
    final rows = await (_db.select(
      _db.syncOperations,
    )..orderBy([(t) => OrderingTerm.asc(t.rowId)])).get();
    return rows.map(_toModel).toList();
  }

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

  Future<void> resetRetries({bool includeFailed = false}) async {
    final update = _db.update(_db.syncOperations);
    update.where(
      (t) => includeFailed
          ? t.failure.isNull() | t.failure.equals(keptOnDeviceFailure).not()
          : t.failure.isNull(),
    );
    await update.write(
      SyncOperationsCompanion(
        nextAttemptAt: const Value(null),
        failure: includeFailed ? const Value(null) : const Value.absent(),
      ),
    );
  }

  Future<void> discardKept(String entityType, String entityId) =>
      (_db.delete(_db.syncOperations)..where(
            (t) =>
                t.entityType.equals(entityType) &
                t.entityId.equals(entityId) &
                t.failure.equals(keptOnDeviceFailure),
          ))
          .go();

  Future<bool> isKept(String entityType, String entityId) async =>
      (await pending()).any(
        (operation) =>
            operation.entityType == entityType &&
            operation.entityId == entityId &&
            operation.failure == keptOnDeviceFailure,
      );

  Future<void> discard(String entityType) => (_db.delete(
    _db.syncOperations,
  )..where((t) => t.entityType.equals(entityType))).go();

  Future<void> detachContent(Set<String> entityTypes) =>
      _db.transaction(() async {
        const sources = {
          'memory_entry': 'SELECT id FROM memory_entries',
          'milestone': 'SELECT id FROM milestones',
          'perspective': 'SELECT id FROM perspectives',
          'media_attachment': 'SELECT id FROM media_attachments',
          'comment': 'SELECT id FROM comments',
          'reaction': 'SELECT entry_id AS id FROM reactions',
          'date_idea': 'SELECT id FROM date_ideas',
          'day_cover':
              'SELECT local_date AS id FROM day_pages '
              'WHERE cover_media_id IS NOT NULL',
          'day_mood':
              'SELECT local_date AS id FROM day_pages WHERE mood IS NOT NULL',
          'day_location':
              'SELECT local_date AS id FROM day_pages '
              'WHERE location_label IS NOT NULL',
        };
        for (final MapEntry(key: type, value: query) in sources.entries) {
          for (final row in await _db.customSelect(query).get()) {
            await enqueue(
              entityType: type,
              entityId: row.read<String>('id'),
              operation: 'upsert',
            );
          }
        }
        await keepOnDevice(entityTypes);
      });

  Future<void> keepOnDevice(Set<String> entityTypes) =>
      (_db.update(
        _db.syncOperations,
      )..where((t) => t.entityType.isIn(entityTypes))).write(
        const SyncOperationsCompanion(
          failure: Value(keptOnDeviceFailure),
          nextAttemptAt: Value(null),
        ),
      );

  SyncOperation _toModel(SyncOperationRow row) => SyncOperation(
    id: row.id,
    entityType: row.entityType,
    entityId: row.entityId,
    operation: row.operation,
    payload: row.payload,
    attemptCount: row.attemptCount,
    nextAttemptAt: row.nextAttemptAt,
    failure: row.failure,
    accountId: row.accountId,
    coupleId: row.coupleId,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
