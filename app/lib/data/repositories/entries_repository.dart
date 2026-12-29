import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/memory_access.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'day_pages_repository.dart';
import 'responses_repository.dart';
import '../sync/sync_account.dart';
import 'sync_queue_repository.dart';
import 'text_versions_repository.dart';

/// Reads and writes memory entries, their bodies, photos and perspectives.
///
/// Every write bumps `updated_at` and `revision`, sets `sync_state` to
/// `pending` and queues a `sync_operations` row in the same transaction, so the
/// offline queue can never disagree with the rows. Callers only see the models
/// from `models.dart`, never Drift rows (APP_DESIGN.md §10).
class EntriesRepository {
  EntriesRepository(
    this._db, {
    Uuid uuid = const Uuid(),
    DayPagesRepository? days,
    SyncQueueRepository? sync,
  }) : _uuid = uuid,
       _days = days ?? DayPagesRepository(_db, uuid: uuid),
       _sync = sync ?? SyncQueueRepository(_db, uuid: uuid),
       _versions = TextVersionsRepository(_db, uuid: uuid);

  final TextVersionsRepository _versions;

  final AppDatabase _db;
  final Uuid _uuid;
  final DayPagesRepository _days;
  final SyncQueueRepository _sync;

  static const entityType = 'memory_entry';
  static const perspectiveEntityType = 'perspective';
  static const mediaEntityType = 'media_attachment';
  static const milestoneEntityType = 'milestone';
  static const expiredPayload = 'expired';
  static const deletedWithPrefix = 'entry:';
  static const visibilityPrefix = 'visibility:';

  /// Every entry, including trashed ones, oldest first.
  Future<List<MemoryEntry>> all() async => [
    ...await _queryEntries(null),
    ...await _milestonesWithoutEntry(null),
  ];

  /// The entries with the given ids, in insertion order.
  Future<List<MemoryEntry>> byIds(Iterable<String> ids) async {
    final list = ids.toSet();
    if (list.isEmpty) return const [];
    return [
      ...await _queryEntries(list),
      ...await _milestonesWithoutEntry(list),
    ];
  }

  /// Inserts or updates [entry] together with its body, photos and milestone
  /// projection, and queues the sync operation.
  Future<void> save(
    MemoryEntry entry, {
    DateTime? now,
    bool attachTrashedMedia = false,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final stored = await _entryRow(entry.id);
      await _keepReplacedText(entry, stamp);
      if (stored == null && await _milestoneRow(entry.id) != null) {
        await _writeMilestone(entry, stamp);
        await _enqueueMilestone(entry.id, 'upsert', stamp);
        return;
      }
      final revision = await _writeEntry(entry, stamp);
      if (entry.deletedAt == null || attachTrashedMedia) {
        await _replaceMedia(entry, stamp);
      }
      await _writeMilestone(entry, stamp);
      await _sync.enqueue(
        entityType: entityType,
        entityId: entry.id,
        operation: 'upsert',
        payload: jsonEncode({'revision': revision}),
        now: stamp,
      );
      if (entry.kind == EntryKind.milestone &&
          entry.visibility == Visibility.shared &&
          entry.authorId != localProfileId) {
        await _enqueueMilestone(entry.id, 'upsert', stamp);
      }
    });
  }

  Future<void> _keepReplacedText(MemoryEntry entry, DateTime stamp) async {
    final previous = (await byIds([entry.id])).firstOrNull;
    if (previous == null ||
        previous.bodyKey != null ||
        (previous.body == entry.body && previous.title == entry.title)) {
      return;
    }
    await _versions.add(
      TextVersionKind.history,
      entityType: entityType,
      entityId: entry.id,
      title: previous.title,
      body: previous.body,
      now: stamp,
    );
  }

  /// Removes an entry and everything that belongs to it, forever.
  Future<void> deleteForever(String id, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await deleteForeverAll([id], now: stamp);
  }

  /// Removes several entries in one transaction, used by "empty trash".
  Future<void> deleteForeverAll(
    Iterable<String> ids, {
    DateTime? now,
    String? payload,
  }) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      for (final id in ids) {
        final sharedMilestone =
            await _milestoneRow(id) != null &&
            (await _entryRow(id))?.authorId != localProfileId;
        final own = await _isOwnEntry(id);
        final visibility = (await _entryRow(id))?.visibility;
        final restricted = visibility != null && visibility.restriction > 0
            ? '$visibilityPrefix${visibility.name}'
            : null;
        final photos = await (_db.select(
          _db.mediaAttachments,
        )..where((t) => t.entryId.equals(id))).get();
        await removeRows(id, keepOriginals: !own);
        await _versions.removeAll(id);
        for (final photo in own ? photos : const <MediaAttachmentRow>[]) {
          await _sync.enqueue(
            entityType: mediaEntityType,
            entityId: photo.id,
            operation: 'delete',
            payload: payload == expiredPayload ? id : '$deletedWithPrefix$id',
            now: stamp,
          );
        }
        await _sync.enqueue(
          entityType: entityType,
          entityId: id,
          operation: 'delete',
          payload: payload ?? restricted,
          now: stamp,
        );
        if (sharedMilestone) {
          await _enqueueMilestone(id, 'delete', stamp, payload: payload);
        }
      }
    });
  }

  /// Permanently removes trashed entries deleted at or before [cutoff].
  ///
  /// The boundary is purged, matching `purgeExpiredTrashForDate`: an entry
  /// deleted exactly `trashRetention` ago is no longer restorable.
  ///
  /// With [unsyncedOnly], rows the server knows are left for after a pull, so
  /// that a copy restored elsewhere is not expired from a stale one.
  Future<void> purgeTrash(DateTime cutoff, {bool unsyncedOnly = false}) async {
    final cutoffUtc = cutoff.toUtc();
    await _db.transaction(() async {
      final entries = await _db.select(_db.memoryEntries).get();
      final milestones = await _db.select(_db.milestones).get();
      final deletedAt = {
        for (final row in entries) row.id: row.deletedAt,
        for (final row in milestones) row.id: row.deletedAt,
      };
      final synced = {
        for (final row in entries)
          if (row.wasPushed) row.id,
        for (final row in milestones)
          if (row.syncState == SyncStates.synced) row.id,
      };
      final queued = {
        for (final operation in await _sync.pending())
          if (operation.entityType != ResponsesRepository.reactionEntityType)
            operation.entityId,
      };
      await deleteForeverAll([
        for (final MapEntry(:key, :value) in deletedAt.entries)
          if (value != null &&
              !value.isAfter(cutoffUtc) &&
              !(synced.contains(key) && (unsyncedOnly || queued.contains(key))))
            key,
      ], payload: expiredPayload);
    });
  }

  /// The two perspectives of every day, ordered by day and author.
  Future<List<Perspective>> perspectives() async {
    final rows =
        await (_db.select(_db.perspectives).join([
              innerJoin(
                _db.dayPages,
                _db.dayPages.id.equalsExp(_db.perspectives.dayId),
              ),
            ])..orderBy([
              OrderingTerm.asc(_db.dayPages.localDate),
              OrderingTerm.asc(_db.perspectives.authorId),
            ]))
            .get();
    return [
      for (final row in rows)
        Perspective(
          day: row.readTable(_db.dayPages).localDate,
          authorId: row.readTable(_db.perspectives).authorId,
          body: row.readTable(_db.perspectives).body,
          bodyKey: row.readTable(_db.perspectives).bodyKey,
          ready: row.readTable(_db.perspectives).ready,
          revealedEarly: row.readTable(_db.perspectives).revealedEarly,
        ),
    ];
  }

  /// Inserts or updates the perspective of one author for one day.
  Future<void> savePerspective(Perspective perspective, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final dayId = await _days.ensureDay(perspective.day, now: stamp);
      final existing =
          await (_db.select(_db.perspectives)..where(
                (t) =>
                    t.dayId.equals(dayId) &
                    t.authorId.equals(perspective.authorId),
              ))
              .getSingleOrNull();
      final id = existing?.id ?? _uuid.v4();
      final revision = (existing?.revision ?? 0) + 1;
      await _db
          .into(_db.perspectives)
          .insertOnConflictUpdate(
            PerspectivesCompanion.insert(
              id: id,
              createdAt: existing?.createdAt ?? stamp,
              updatedAt: stamp,
              revision: Value(revision),
              syncState: const Value(SyncStates.pending),
              dayId: dayId,
              coupleId: localCoupleId,
              authorId: perspective.authorId,
              body: Value(perspective.body),
              bodyKey: Value(perspective.bodyKey),
              ready: Value(perspective.ready),
              revealedEarly: Value(perspective.revealedEarly),
            ),
          );
      await _sync.enqueue(
        entityType: perspectiveEntityType,
        entityId: id,
        operation: 'upsert',
        payload: jsonEncode({'revision': revision}),
        now: stamp,
      );
    });
  }

  /// The ids of the capsules the couple already opened, oldest first.
  Future<List<String>> openedCapsules() async {
    final rows = await (_db.select(
      _db.openedCapsules,
    )..orderBy([(t) => OrderingTerm.asc(t.openedAt)])).get();
    return rows.map((row) => row.entryId).toList();
  }

  /// Records that a capsule was opened; opening it twice is a no-op.
  Future<void> markCapsuleOpened(String entryId, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db
        .into(_db.openedCapsules)
        .insert(
          OpenedCapsulesCompanion.insert(entryId: entryId, openedAt: stamp),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<List<MemoryEntry>> _queryEntries(Set<String>? ids) async {
    final query = _db.select(_db.memoryEntries).join([
      innerJoin(
        _db.dayPages,
        _db.dayPages.id.equalsExp(_db.memoryEntries.dayId),
      ),
      leftOuterJoin(
        _db.entryBodies,
        _db.entryBodies.entryId.equalsExp(_db.memoryEntries.id),
      ),
      leftOuterJoin(
        _db.milestones,
        _db.milestones.id.equalsExp(_db.memoryEntries.id),
      ),
    ]);
    if (ids != null) query.where(_db.memoryEntries.id.isIn(ids));
    query.orderBy([
      OrderingTerm.asc(_db.memoryEntries.createdAt),
      OrderingTerm.asc(_db.memoryEntries.id),
    ]);

    final rows = await query.get();
    final media = await _mediaByEntry(ids);
    return [
      for (final row in rows)
        _toEntry(
          entry: row.readTable(_db.memoryEntries),
          day: row.readTable(_db.dayPages),
          body: row.readTableOrNull(_db.entryBodies)?.body ?? '',
          milestone: row.readTableOrNull(_db.milestones),
          media: media[row.readTable(_db.memoryEntries).id] ?? const [],
        ),
    ];
  }

  Future<List<MemoryEntry>> _milestonesWithoutEntry(Set<String>? ids) async {
    final query = _db.select(_db.milestones).join([
      leftOuterJoin(
        _db.memoryEntries,
        _db.memoryEntries.id.equalsExp(_db.milestones.id),
      ),
    ])..where(_db.memoryEntries.id.isNull());
    if (ids != null) query.where(_db.milestones.id.isIn(ids));
    query.orderBy([
      OrderingTerm.asc(_db.milestones.createdAt),
      OrderingTerm.asc(_db.milestones.id),
    ]);
    return [
      for (final row in await query.get())
        _fromMilestone(row.readTable(_db.milestones)),
    ];
  }

  MemoryEntry _fromMilestone(MilestoneRow row) => MemoryEntry(
    id: row.id,
    day: row.localDate,
    kind: EntryKind.milestone,
    title: row.title,
    recurrence: row.recurrence,
    createdAt: row.createdAt,
    deletedAt: row.deletedAt,
  );

  Future<Map<String, List<MediaAttachmentRow>>> _mediaByEntry(
    Set<String>? entryIds,
  ) async {
    final query = _db.select(_db.mediaAttachments)
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    if (entryIds != null) query.where((t) => t.entryId.isIn(entryIds));
    final rows = await query.get();
    final grouped = <String, List<MediaAttachmentRow>>{};
    for (final row in rows) {
      final entryId = row.entryId;
      if (entryId == null) continue;
      grouped.putIfAbsent(entryId, () => []).add(row);
    }
    return grouped;
  }

  MemoryEntry _toEntry({
    required MemoryEntryRow entry,
    required DayPageRow day,
    required String body,
    required MilestoneRow? milestone,
    required List<MediaAttachmentRow> media,
  }) => MemoryEntry(
    id: entry.id,
    day: milestone?.localDate ?? day.localDate,
    authorId: entry.authorId,
    kind: milestone != null ? EntryKind.milestone : entry.kind,
    visibility: entry.visibility,
    body: body,
    bodyKey: entry.bodyKey,
    title: milestone?.title ?? entry.title,
    titleKey: milestone == null || milestone.title == entry.title
        ? entry.titleKey
        : null,
    revealDate: entry.revealDate,
    capsuleVisibleToPartner: entry.capsuleVisibleToPartner,
    recurrence: milestone?.recurrence ?? entry.recurrence,
    photos: [
      for (final row in media)
        if (row.localBase64 != null)
          row.localBase64!
        else if (row.remoteUrl == null &&
            (row.checksum != null || row.storagePath != null))
          mediaRef(row.id),
    ],
    photoUrls: [
      for (final row in media)
        if (row.remoteUrl != null) row.remoteUrl!,
    ],
    createdAt: entry.createdAt,
    deletedAt: milestone != null ? milestone.deletedAt : entry.deletedAt,
  );

  Future<MemoryEntryRow?> _entryRow(String id) => (_db.select(
    _db.memoryEntries,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<MilestoneRow?> _milestoneRow(String id) => (_db.select(
    _db.milestones,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> _enqueueMilestone(
    String id,
    String operation,
    DateTime stamp, {
    String? payload,
  }) => _sync.enqueue(
    entityType: milestoneEntityType,
    entityId: id,
    operation: operation,
    payload: payload,
    now: stamp,
  );

  Future<int> _writeEntry(MemoryEntry entry, DateTime stamp) async {
    final dayId = await _days.ensureDay(entry.day, now: stamp);
    final existing = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entry.id))).getSingleOrNull();
    final revision = (existing?.revision ?? 0) + 1;

    await _db
        .into(_db.memoryEntries)
        .insertOnConflictUpdate(
          MemoryEntriesCompanion.insert(
            id: entry.id,
            createdAt: existing?.createdAt ?? entry.createdAt.toUtc(),
            updatedAt: stamp,
            revision: Value(revision),
            deletedAt: Value(entry.deletedAt?.toUtc()),
            syncState: const Value(SyncStates.pending),
            dayId: dayId,
            coupleId: localCoupleId,
            authorId: entry.authorId,
            kind: entry.kind,
            visibility: entry.visibility,
            bodyKey: Value(entry.bodyKey),
            revealDate: Value(entry.revealDate),
            title: Value(entry.title),
            titleKey: Value(entry.titleKey),
            capsuleVisibleToPartner: Value(entry.capsuleVisibleToPartner),
            recurrence: Value(entry.recurrence),
          ),
        );

    if (entry.body.isEmpty) {
      await (_db.delete(
        _db.entryBodies,
      )..where((t) => t.entryId.equals(entry.id))).go();
    } else {
      await _db
          .into(_db.entryBodies)
          .insertOnConflictUpdate(
            EntryBodiesCompanion.insert(
              entryId: entry.id,
              body: Value(entry.body),
              updatedAt: stamp,
            ),
          );
    }
    return revision;
  }

  /// Reconciles the entry's media rows with [MemoryEntry.photos] and
  /// [MemoryEntry.photoUrls].
  ///
  /// Existing rows are matched by value, so an unchanged photo keeps its id,
  /// upload metadata (`storagePath`, `thumbPath`, size, checksum, `takenAt`)
  /// and `sync_state` across edits. Removed attachments are deleted and queued
  /// for sync; only new attachments are inserted and marked pending.
  Future<void> _replaceMedia(MemoryEntry entry, DateTime stamp) async {
    final existing =
        await (_db.select(_db.mediaAttachments)
              ..where((t) => t.entryId.equals(entry.id))
              ..orderBy([
                (t) => OrderingTerm.asc(t.position),
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();

    final matched = <String>{};
    MediaAttachmentRow? take(bool Function(MediaAttachmentRow row) test) {
      for (final row in existing) {
        if (matched.contains(row.id)) continue;
        if (!test(row)) continue;
        matched.add(row.id);
        return row;
      }
      return null;
    }

    MediaAttachmentRow? keptWithRemoteUrl(String url) {
      for (final row in existing) {
        if (matched.contains(row.id) && row.remoteUrl == url) return row;
      }
      return null;
    }

    final desired = <_DesiredMedia>[];
    var position = 0;
    for (final photo in entry.photos) {
      final id = mediaIdOf(photo);
      if (id != null) {
        final row =
            take((row) => row.id == id) ?? await _claimDraft(id, entry, stamp);
        if (row != null) {
          desired.add(_DesiredMedia(existing: row, position: position++));
        }
        continue;
      }
      final row = take((row) => row.localBase64 == photo);
      desired.add(
        _DesiredMedia(existing: row, localBase64: photo, position: position++),
      );
    }
    for (final url in entry.photoUrls) {
      // A kept local photo that already finished uploading carries this URL;
      // do not add a duplicate row for it.
      if (keptWithRemoteUrl(url) != null) continue;
      final row = take((row) => row.remoteUrl == url);
      desired.add(
        _DesiredMedia(existing: row, remoteUrl: url, position: position++),
      );
    }

    for (final item in desired) {
      final row = item.existing;
      if (row == null) {
        await _insertMedia(
          entryId: entry.id,
          stamp: stamp,
          position: item.position,
          localBase64: item.localBase64,
          remoteUrl: item.remoteUrl,
        );
        continue;
      }
      if (row.position != item.position) {
        await (_db.update(_db.mediaAttachments)
              ..where((t) => t.id.equals(row.id)))
            .write(MediaAttachmentsCompanion(position: Value(item.position)));
      }
    }

    for (final row in existing) {
      if (matched.contains(row.id)) continue;
      await _removeMedia(row.id);
      await _sync.enqueue(
        entityType: mediaEntityType,
        entityId: row.id,
        operation: 'delete',
        now: stamp,
      );
    }
  }

  Future<MediaAttachmentRow?> _claimDraft(
    String id,
    MemoryEntry entry,
    DateTime stamp,
  ) async {
    final draft = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(id) & t.entryId.isNull())).getSingleOrNull();
    if (draft == null) return null;
    await (_db.update(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(id))).write(
      MediaAttachmentsCompanion(
        entryId: Value(entry.id),
        updatedAt: Value(stamp),
        syncState: const Value(SyncStates.pending),
      ),
    );
    await _queueUpload(id, stamp);
    return draft;
  }

  Future<void> _queueUpload(String mediaId, DateTime stamp) => _sync.enqueue(
    entityType: mediaEntityType,
    entityId: mediaId,
    operation: 'upsert',
    now: stamp,
  );

  Future<void> _removeMedia(String id) async {
    await (_db.delete(_db.mediaBlobs)..where((t) => t.mediaId.equals(id))).go();
    await (_db.delete(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(id))).go();
  }

  Future<void> detachOrRemoveMedia(MediaAttachmentRow row) async {
    if (row.localBase64 == null && !await _hasOriginal(row.id)) {
      return _removeMedia(row.id);
    }
    await (_db.update(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(row.id))).write(
      const MediaAttachmentsCompanion(
        entryId: Value(null),
        dayId: Value(null),
        syncState: Value(SyncStates.detached),
      ),
    );
  }

  Future<bool> _hasOriginal(String id) async {
    final rows =
        await (_db.selectOnly(_db.mediaBlobs)
              ..addColumns([_db.mediaBlobs.byteSize])
              ..where(
                _db.mediaBlobs.mediaId.equals(id) &
                    _db.mediaBlobs.variant.equals(MediaVariant.original.name),
              ))
            .get();
    return rows.isNotEmpty;
  }

  Future<bool> _isOwnEntry(String id) async {
    final authorId = (await _entryRow(id))?.authorId;
    if (authorId == null) return true;
    final account = await (_db.select(
      _db.syncAccounts,
    )..where((t) => t.id.equals(accountBindingId))).getSingleOrNull();
    return isOwnMemory(authorId, account?.userId ?? localProfileId);
  }

  Future<void> _insertMedia({
    required String entryId,
    required DateTime stamp,
    required int position,
    String? localBase64,
    String? remoteUrl,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.mediaAttachments)
        .insert(
          MediaAttachmentsCompanion.insert(
            id: id,
            createdAt: stamp,
            updatedAt: stamp,
            syncState: const Value(SyncStates.pending),
            coupleId: localCoupleId,
            entryId: Value(entryId),
            localBase64: Value(localBase64),
            remoteUrl: Value(remoteUrl),
            position: Value(position),
          ),
        );
    if (localBase64 != null) await _queueUpload(id, stamp);
  }

  /// Keeps the `milestones` projection in step with the entry.
  Future<void> _writeMilestone(MemoryEntry entry, DateTime stamp) async {
    if (entry.kind != EntryKind.milestone) {
      await (_db.delete(
        _db.milestones,
      )..where((t) => t.id.equals(entry.id))).go();
      return;
    }
    final existing = await _milestoneRow(entry.id);
    await _db
        .into(_db.milestones)
        .insertOnConflictUpdate(
          MilestonesCompanion.insert(
            id: entry.id,
            createdAt: existing?.createdAt ?? entry.createdAt.toUtc(),
            updatedAt: stamp,
            revision: Value((existing?.revision ?? 0) + 1),
            deletedAt: Value(entry.deletedAt?.toUtc()),
            syncState: const Value(SyncStates.pending),
            coupleId: localCoupleId,
            title: entry.title,
            localDate: entry.day,
            recurrence: Value(entry.recurrence),
          ),
        );
  }

  Future<void> removeRows(String id, {bool keepOriginals = true}) async {
    await _versions.removeHistory(id);
    await ResponsesRepository(_db).removeForEntry(id);
    final photos = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.entryId.equals(id))).get();
    for (final photo in photos) {
      if (keepOriginals) {
        await detachOrRemoveMedia(photo);
      } else {
        await _removeMedia(photo.id);
      }
    }
    await (_db.delete(
      _db.entryBodies,
    )..where((t) => t.entryId.equals(id))).go();
    await (_db.delete(_db.milestones)..where((t) => t.id.equals(id))).go();
    await (_db.delete(_db.memoryEntries)..where((t) => t.id.equals(id))).go();
  }
}

/// One media row [EntriesRepository] wants to keep, matched to an existing
/// row or inserted as a new one.
class _DesiredMedia {
  const _DesiredMedia({
    required this.existing,
    required this.position,
    this.localBase64,
    this.remoteUrl,
  });

  final MediaAttachmentRow? existing;
  final int position;
  final String? localBase64;
  final String? remoteUrl;
}
