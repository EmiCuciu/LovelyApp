import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_error.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
import 'media_config.dart';
import 'photo_processor.dart';

const _keptOnDevice =
    '(SELECT entity_id FROM sync_operations WHERE failure = ?)';

/// Owns the photo files, which live as blobs inside the encrypted database:
/// originals stay on the device for good, derivatives of uploaded photos are a
/// size-limited cache that can be downloaded again.
class MediaLibrary {
  MediaLibrary(
    this._db, {
    SyncRemote? remote,
    this.config = const MediaConfig(),
    PhotoProcessor? processor,
    DateTime Function() clock = DateTime.now,
    Uuid uuid = const Uuid(),
  }) : _remote = remote,
       _processor = processor ?? PhotoProcessor(config: config),
       _clock = clock,
       _uuid = uuid,
       _sync = SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncRemote? _remote;
  final MediaConfig config;
  final PhotoProcessor _processor;
  final DateTime Function() _clock;
  final Uuid _uuid;
  final SyncQueueRepository _sync;

  Future<String> ingest(
    Uint8List source, {
    Iterable<String> attached = const [],
  }) async {
    final checksum = sha256.convert(source).toString();
    for (final ref in attached) {
      final id = mediaIdOf(ref);
      if (id != null && (await _row(id))?.checksum == checksum) return ref;
    }
    final photo = await _processor.process(source);
    final id = _uuid.v4();
    final stamp = _clock().toUtc();
    await _db.transaction(() async {
      await _db
          .into(_db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: id,
              createdAt: stamp,
              updatedAt: stamp,
              syncState: const Value(SyncStates.local),
              coupleId: localCoupleId,
              checksum: Value(checksum),
              width: Value(photo.width),
              height: Value(photo.height),
              takenAt: Value(photo.takenAt),
            ),
          );
      await _put(id, MediaVariant.original, source);
      await _put(id, MediaVariant.display, photo.display);
      await _put(id, MediaVariant.thumb, photo.thumb);
    });
    return mediaRef(id);
  }

  Future<Uint8List?> bytes(String id, MediaVariant variant) async {
    final cached = await _blob(id, variant);
    if (cached != null) return cached;
    final row = await _row(id);
    if (row == null) return null;
    final original = await _original(row);
    if (variant == MediaVariant.original) return original;
    if (original != null) {
      return (await _derive(id, original))[variant];
    }
    final path = variant == MediaVariant.thumb
        ? row.thumbPath
        : row.storagePath;
    final remote = _remote;
    if (path == null || remote == null) return null;
    final downloaded = await remote
        .download(path)
        .timeout(config.downloadTimeout);
    await _db.transaction(() async {
      if (await _row(id) == null) return;
      await _put(id, variant, downloaded);
      await _evict(keep: id);
    });
    return downloaded;
  }

  Future<Map<MediaVariant, Uint8List>> uploadFiles(String id) async {
    final display = await _blob(id, MediaVariant.display);
    final thumb = await _blob(id, MediaVariant.thumb);
    if (display != null && thumb != null) {
      return {MediaVariant.display: display, MediaVariant.thumb: thumb};
    }
    final row = await _row(id);
    final original = row == null ? null : await _original(row);
    if (original == null) throw const AppException(AppErrorCode.invalidData);
    return _derive(id, original);
  }

  Future<Uint8List?> exportBytes(String ref) async {
    final id = mediaIdOf(ref);
    if (id == null) return null;
    for (final variant in MediaVariant.values) {
      try {
        final found = await bytes(id, variant);
        if (found != null) return found;
      } catch (error) {
        debugPrint('Lovely: photo not exported: ${error.runtimeType}');
      }
    }
    return null;
  }

  Future<List<String>> unattachedRefs() async {
    final rows =
        await (_db.select(_db.mediaAttachments)
              ..where((t) => t.syncState.equals(SyncStates.detached))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    return [for (final row in rows) mediaRef(row.id)];
  }

  Future<Map<String, String>> descriptionsOf(Iterable<String> refs) async {
    final descriptions = <String, String>{};
    for (final ref in refs) {
      final id = mediaIdOf(ref);
      if (id == null) continue;
      final description = await descriptionOf(id);
      if (description.isNotEmpty) descriptions[ref] = description;
    }
    return descriptions;
  }

  Future<String> descriptionOf(String id) async =>
      (await _row(id))?.description ?? '';

  Future<void> describe(String id, String description) =>
      _db.transaction(() async {
        final row = await _row(id);
        if (row == null || row.description == description) return;
        final stamp = _clock().toUtc();
        await (_db.update(
          _db.mediaAttachments,
        )..where((t) => t.id.equals(id))).write(
          MediaAttachmentsCompanion(
            description: Value(description),
            updatedAt: Value(stamp),
            revision: Value(row.revision + 1),
          ),
        );
        if (row.entryId == null) return;
        await _sync.enqueue(
          entityType: EntriesRepository.mediaEntityType,
          entityId: id,
          operation: 'upsert',
          now: stamp,
        );
      });

  Future<bool> prefetchThumbnails() async {
    final rows = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.thumbPath.isNotNull())).get();
    var fetched = false;
    for (final row in rows) {
      try {
        if (await _has(row.id, MediaVariant.thumb)) continue;
        fetched = await bytes(row.id, MediaVariant.thumb) != null || fetched;
      } catch (error) {
        debugPrint('Lovely: thumbnail download failed: ${error.runtimeType}');
      }
    }
    return fetched;
  }

  Future<void> clearCache() => _db.customUpdate(
    'DELETE FROM media_blobs WHERE variant != ? AND media_id IN '
    '(SELECT id FROM media_attachments WHERE storage_path IS NOT NULL) '
    'AND media_id NOT IN $_keptOnDevice',
    variables: [
      Variable.withString(MediaVariant.original.name),
      Variable.withString(keptOnDeviceFailure),
    ],
    updates: {_db.mediaBlobs},
  );

  Future<void> prune() => _db.transaction(() async {
    await (_db.delete(_db.mediaAttachments)..where(
          (t) =>
              t.entryId.isNull() &
              t.syncState.equals(SyncStates.detached).not() &
              t.dayId.isNull() &
              t.storagePath.isNull() &
              t.remoteUrl.isNull() &
              t.localBase64.isNull(),
        ))
        .go();
    await _db.customUpdate(
      'DELETE FROM media_blobs WHERE media_id NOT IN '
      '(SELECT id FROM media_attachments)',
      updates: {_db.mediaBlobs},
    );
  });

  Future<Map<MediaVariant, Uint8List>> _derive(
    String id,
    Uint8List original,
  ) async {
    final photo = await _processor.process(original);
    await _db.transaction(() async {
      final row = await _row(id);
      if (row == null) return;
      await _put(id, MediaVariant.display, photo.display);
      await _put(id, MediaVariant.thumb, photo.thumb);
      if (row.checksum != null) return;
      await (_db.update(
        _db.mediaAttachments,
      )..where((t) => t.id.equals(id))).write(
        MediaAttachmentsCompanion(
          checksum: Value(sha256.convert(original).toString()),
          width: Value(photo.width),
          height: Value(photo.height),
          takenAt: Value(photo.takenAt),
        ),
      );
    });
    return {
      MediaVariant.display: photo.display,
      MediaVariant.thumb: photo.thumb,
    };
  }

  Future<Uint8List?> _original(MediaAttachmentRow row) async {
    final legacy = row.localBase64;
    if (legacy == null) return _blob(row.id, MediaVariant.original);
    try {
      return base64Decode(legacy);
    } on FormatException {
      return null;
    }
  }

  Future<MediaAttachmentRow?> _row(String id) => (_db.select(
    _db.mediaAttachments,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Uint8List?> _blob(String id, MediaVariant variant) async {
    final query = _db.select(_db.mediaBlobs)
      ..where((t) => t.mediaId.equals(id) & t.variant.equals(variant.name));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    await (_db.update(_db.mediaBlobs)
          ..where((t) => t.mediaId.equals(id) & t.variant.equals(variant.name)))
        .write(MediaBlobsCompanion(lastUsedAt: Value(_clock().toUtc())));
    return row.bytes;
  }

  Future<bool> _has(String id, MediaVariant variant) async {
    final rows =
        await (_db.selectOnly(_db.mediaBlobs)
              ..addColumns([_db.mediaBlobs.byteSize])
              ..where(
                _db.mediaBlobs.mediaId.equals(id) &
                    _db.mediaBlobs.variant.equals(variant.name),
              ))
            .get();
    return rows.isNotEmpty;
  }

  Future<void> _put(String id, MediaVariant variant, Uint8List bytes) => _db
      .into(_db.mediaBlobs)
      .insertOnConflictUpdate(
        MediaBlobsCompanion.insert(
          mediaId: id,
          variant: variant.name,
          bytes: bytes,
          byteSize: bytes.length,
          lastUsedAt: _clock().toUtc(),
        ),
      );

  Future<void> _evict({required String keep}) async {
    final rows = await _db
        .customSelect(
          'SELECT b.media_id, b.variant, b.byte_size FROM media_blobs b '
          'JOIN media_attachments m ON m.id = b.media_id '
          'WHERE b.variant != ? AND m.storage_path IS NOT NULL '
          'AND m.id NOT IN $_keptOnDevice '
          'ORDER BY b.last_used_at DESC, b.rowid DESC',
          variables: [
            Variable.withString(MediaVariant.original.name),
            Variable.withString(keptOnDeviceFailure),
          ],
        )
        .get();
    var total = 0;
    for (final row in rows) {
      total += row.read<int>('byte_size');
      final id = row.read<String>('media_id');
      if (total <= config.cacheLimit || id == keep) continue;
      await (_db.delete(_db.mediaBlobs)..where(
            (t) =>
                t.mediaId.equals(id) &
                t.variant.equals(row.read<String>('variant')),
          ))
          .go();
    }
  }
}
