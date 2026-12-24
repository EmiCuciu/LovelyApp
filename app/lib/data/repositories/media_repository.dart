import 'package:drift/drift.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'sync_queue_repository.dart';

/// Photos attached to entries and day pages (`public.media_attachments`).
///
/// [EntriesRepository] reconciles an entry's photos in its own transaction
/// when the entry is saved; this repository reads them and handles standalone
/// media such as a day cover.
class MediaRepository {
  MediaRepository(this._db, {SyncQueueRepository? sync})
    : _sync = sync ?? SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncQueueRepository _sync;

  static const entityType = 'media_attachment';

  /// The attachments of one entry, in the order the user picked them.
  Future<List<MediaAttachment>> forEntry(String entryId) async {
    final rows =
        await (_db.select(
            _db.mediaAttachments,
          )..where((t) => t.entryId.equals(entryId))).get()
          ..sort((a, b) => a.position.compareTo(b.position));
    return rows.map(_toModel).toList();
  }

  /// The attachments of one day page (for example its cover).
  Future<List<MediaAttachment>> forDay(String dayId) async {
    final rows =
        await (_db.select(
            _db.mediaAttachments,
          )..where((t) => t.dayId.equals(dayId))).get()
          ..sort((a, b) => a.position.compareTo(b.position));
    return rows.map(_toModel).toList();
  }

  /// Adds one attachment and queues it for upload.
  Future<MediaAttachment> add(
    MediaAttachment attachment, {
    DateTime? now,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      await _db
          .into(_db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: attachment.id,
              createdAt: stamp,
              updatedAt: stamp,
              syncState: const Value(SyncStates.pending),
              coupleId: localCoupleId,
              entryId: Value(attachment.entryId),
              dayId: Value(attachment.dayId),
              storagePath: Value(attachment.storagePath),
              thumbPath: Value(attachment.thumbPath),
              byteSize: Value(attachment.byteSize),
              remoteUrl: Value(attachment.remoteUrl),
              localBase64: Value(attachment.localBase64),
              mediaType: Value(attachment.mediaType),
              takenAt: Value(attachment.takenAt?.toUtc()),
              width: Value(attachment.width),
              height: Value(attachment.height),
              checksum: Value(attachment.checksum),
              position: Value(attachment.position),
            ),
          );
      await _sync.enqueue(
        entityType: entityType,
        entityId: attachment.id,
        operation: 'upsert',
        now: stamp,
      );
    });
    return attachment;
  }

  /// Deletes one attachment forever and queues the deletion.
  Future<void> remove(String id, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      await (_db.delete(
        _db.mediaAttachments,
      )..where((t) => t.id.equals(id))).go();
      await _sync.enqueue(
        entityType: entityType,
        entityId: id,
        operation: 'delete',
        now: stamp,
      );
    });
  }

  MediaAttachment _toModel(MediaAttachmentRow row) => MediaAttachment(
    id: row.id,
    entryId: row.entryId,
    dayId: row.dayId,
    storagePath: row.storagePath,
    thumbPath: row.thumbPath,
    byteSize: row.byteSize,
    remoteUrl: row.remoteUrl,
    localBase64: row.localBase64,
    mediaType: row.mediaType,
    position: row.position,
    width: row.width,
    height: row.height,
    checksum: row.checksum,
    takenAt: row.takenAt,
  );
}
