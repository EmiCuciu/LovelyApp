import '../local/database.dart';
import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
import '../repositories/text_versions_repository.dart';
import 'inbox_writer.dart';

/// Settles a push the server refused because the text changed there first: the
/// local text becomes a conflict copy and the queued operations are dropped, so
/// the next pull can bring in the server version.
class ConflictKeeper {
  ConflictKeeper(this._db)
    : _entries = EntriesRepository(_db),
      _queue = SyncQueueRepository(_db),
      _versions = TextVersionsRepository(_db),
      _inbox = InboxWriter(_db);

  final InboxWriter _inbox;
  final AppDatabase _db;
  final EntriesRepository _entries;
  final SyncQueueRepository _queue;
  final TextVersionsRepository _versions;

  /// The visibility the member chose if it hides more than [server] does, so
  /// that accepting the server text cannot publish it.
  Future<({Visibility visibility, String? revealDate})?> _restriction(
    SyncOperation operation,
    RemoteEntry server,
  ) async {
    Visibility? visibility;
    String? revealDate;
    if (operation.operation == 'delete') {
      const prefix = EntriesRepository.visibilityPrefix;
      final payload = operation.payload ?? '';
      if (payload.startsWith(prefix)) {
        visibility = Visibility.values.byName(payload.substring(prefix.length));
        revealDate = server.revealDate;
      }
    } else {
      final row = await (_db.select(
        _db.memoryEntries,
      )..where((t) => t.id.equals(operation.entityId))).getSingleOrNull();
      visibility = row?.visibility;
      revealDate = row?.revealDate;
    }
    if (visibility == null ||
        visibility.restriction <= server.visibility.restriction) {
      return null;
    }
    return (visibility: visibility, revealDate: revealDate);
  }

  /// [server] is the current server row of a refused entry, if there is one.
  Future<void> keep(
    List<SyncOperation> operations, {
    required SyncSession session,
    RemoteEntry? server,
    DateTime? now,
  }) => _db.transaction(() async {
    final latest = operations.last;
    final restriction = server == null
        ? null
        : await _restriction(latest, server);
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
    if (latest.operation == 'delete') await _keepPhotos(id);
    if (restriction == null) return;
    await _inbox.apply([
      server!.restrictedTo(restriction.visibility, restriction.revealDate),
    ], session);
    await _queue.enqueue(
      entityType: type,
      entityId: id,
      operation: 'upsert',
      now: now,
    );
  });

  Future<void> _keepPhotos(String entryId) async {
    for (final operation in await _queue.pending()) {
      if (operation.entityType == EntriesRepository.mediaEntityType &&
          (operation.payload == entryId ||
              operation.payload ==
                  '${EntriesRepository.deletedWithPrefix}$entryId')) {
        await _queue.acknowledge(operation.id);
      }
    }
  }
}
