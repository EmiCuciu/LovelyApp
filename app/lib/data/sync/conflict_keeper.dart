import '../local/database.dart';
import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/text_versions_repository.dart';

/// Settles a push the server refused because the text changed there first: the
/// local text becomes a conflict copy and the queued operations are dropped, so
/// the next pull can bring in the server version.
class ConflictKeeper {
  ConflictKeeper(this._db)
    : _entries = EntriesRepository(_db),
      _queue = SyncQueueRepository(_db),
      _versions = TextVersionsRepository(_db);

  final AppDatabase _db;
  final EntriesRepository _entries;
  final SyncQueueRepository _queue;
  final TextVersionsRepository _versions;

  Future<void> keep(List<SyncOperation> operations, {DateTime? now}) =>
      _db.transaction(() async {
        final latest = operations.last;
        final type = latest.entityType;
        final id = latest.entityId;
        var title = '';
        var body = '';
        var deleted = latest.operation == 'delete';
        if (type == EntriesRepository.perspectiveEntityType) {
          final row = await (_db.select(
            _db.perspectives,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
          body = row?.body ?? '';
        } else {
          final entry = (await _entries.byIds([id])).firstOrNull;
          title = entry?.title ?? '';
          body = entry?.body ?? '';
          deleted = deleted || (entry?.isDeleted ?? false);
        }
        await _versions.add(
          TextVersionKind.conflict,
          entityType: type,
          entityId: id,
          title: title,
          body: body,
          now: now,
        );
        if (deleted) {
          await _versions.add(
            TextVersionKind.notice,
            entityType: type,
            entityId: id,
            title: title,
            body: body,
            now: now,
          );
        }
        for (final operation in operations) {
          await _queue.acknowledge(operation.id);
        }
        if (latest.operation != 'delete') return;
        for (final operation in await _queue.pending()) {
          if (operation.entityType == EntriesRepository.mediaEntityType &&
              (operation.payload == id ||
                  operation.payload ==
                      '${EntriesRepository.deletedWithPrefix}$id')) {
            await _queue.acknowledge(operation.id);
          }
        }
      });
}
