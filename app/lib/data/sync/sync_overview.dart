import 'package:drift/drift.dart';

import '../../core/app_error.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../repositories/date_ideas_repository.dart';
import '../repositories/entries_repository.dart';
import '../repositories/responses_repository.dart';
import '../repositories/sync_queue_repository.dart';
import 'sync_engine.dart';

enum SyncItemState { savedOnDevice, syncing, synced, needsAttention }

class SyncOverview {
  const SyncOverview({
    this.entries = const {},
    this.perspectives = const {},
    this.dateIdeas = const {},
    this.failure,
  });

  final Map<String, SyncItemState> entries;
  final Map<(String, String), SyncItemState> perspectives;
  final Map<String, SyncItemState> dateIdeas;
  final AppErrorCode? failure;
}

Future<SyncOverview> loadSyncOverview(
  AppDatabase db,
  Set<String> inFlight,
) async {
  final operations = sendableOperations(
    await SyncQueueRepository(db).pending(),
  );
  final latest = {
    for (final operation in operations)
      syncKey(operation.entityType, operation.entityId): operation,
  };

  final mediaKeys = <String, List<String>>{};
  final media = await db
      .customSelect(
        'SELECT id, entry_id FROM media_attachments '
        'WHERE entry_id IS NOT NULL',
      )
      .get();
  for (final row in media) {
    mediaKeys
        .putIfAbsent(row.read<String>('entry_id'), () => [])
        .add(
          syncKey(EntriesRepository.mediaEntityType, row.read<String>('id')),
        );
  }

  for (final row in await db.select(db.comments).get()) {
    mediaKeys
        .putIfAbsent(row.entryId, () => [])
        .add(syncKey(ResponsesRepository.commentEntityType, row.id));
  }
  for (final operation in operations) {
    if (operation.entityType != ResponsesRepository.reactionEntityType) {
      continue;
    }
    mediaKeys
        .putIfAbsent(operation.entityId, () => [])
        .add(syncKey(operation.entityType, operation.entityId));
  }

  SyncItemState stateOf(String entityType, String id, String syncState) {
    var key = syncKey(entityType, id);
    final milestoneKey = syncKey(EntriesRepository.milestoneEntityType, id);
    if (entityType == EntriesRepository.entityType &&
        latest.containsKey(milestoneKey)) {
      key = milestoneKey;
    }
    final operation = latest[key];
    final keys = [key, ...?mediaKeys[id]];
    if (keys.any(inFlight.contains)) return SyncItemState.syncing;
    if (keys.any((key) => latest[key]?.failure != null)) {
      return SyncItemState.needsAttention;
    }
    return operation == null && syncState == SyncStates.synced
        ? SyncItemState.synced
        : SyncItemState.savedOnDevice;
  }

  final entries = await db.select(db.memoryEntries).get();
  final milestones = await db.select(db.milestones).get();
  final perspectives = await db.select(db.perspectives).join([
    innerJoin(db.dayPages, db.dayPages.id.equalsExp(db.perspectives.dayId)),
  ]).get();
  final failures = operations
      .where(
        (op) =>
            op.operation == 'delete' ||
            op == latest[syncKey(op.entityType, op.entityId)],
      )
      .map((op) => op.failure)
      .nonNulls;

  return SyncOverview(
    entries: {
      for (final row in milestones)
        row.id: stateOf(EntriesRepository.entityType, row.id, row.syncState),
      for (final row in entries)
        row.id: stateOf(EntriesRepository.entityType, row.id, row.syncState),
    },
    perspectives: {
      for (final row in perspectives)
        (
          row.readTable(db.dayPages).localDate,
          row.readTable(db.perspectives).authorId,
        ): stateOf(
          EntriesRepository.perspectiveEntityType,
          row.readTable(db.perspectives).id,
          row.readTable(db.perspectives).syncState,
        ),
    },
    dateIdeas: {
      for (final row in await db.select(db.dateIdeas).get())
        row.id: stateOf(DateIdeasRepository.entityType, row.id, row.syncState),
    },
    failure: failures.isEmpty
        ? null
        : AppErrorCode.fromBackendCode(failures.first),
  );
}
