import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_error.dart';
import '../../core/memory_access.dart';
import '../../core/date_logic.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../media/media_library.dart';
import '../models.dart';
import '../repositories/couple_profile_repository.dart';
import '../repositories/date_ideas_repository.dart';
import '../repositories/day_pages_repository.dart';
import '../repositories/entries_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/responses_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
import '../repositories/text_versions_repository.dart';

bool isMediaUploaded(MediaAttachmentRow photo) =>
    photo.storagePath != null ||
    (photo.localBase64 == null && photo.remoteUrl != null);

const pushedEntityTypes = {
  DateIdeasRepository.entityType,
  ResponsesRepository.commentEntityType,
  ResponsesRepository.reactionEntityType,
  EntriesRepository.mediaEntityType,
  EntriesRepository.entityType,
  EntriesRepository.perspectiveEntityType,
  ProfilesRepository.entityType,
  EntriesRepository.milestoneEntityType,
  CoupleProfileRepository.entityType,
  DayPagesRepository.coverEntityType,
  DayPagesRepository.moodEntityType,
  DayPagesRepository.locationEntityType,
};

const contentEntityTypes = {
  DateIdeasRepository.entityType,
  ResponsesRepository.commentEntityType,
  ResponsesRepository.reactionEntityType,
  EntriesRepository.mediaEntityType,
  EntriesRepository.entityType,
  EntriesRepository.perspectiveEntityType,
  EntriesRepository.milestoneEntityType,
  DayPagesRepository.coverEntityType,
  DayPagesRepository.moodEntityType,
  DayPagesRepository.locationEntityType,
};

String serverEntityId(String localId, SyncSession session) =>
    Uuid.isValidUUID(fromString: localId)
    ? localId
    : const Uuid().v5(
        Namespace.url.value,
        '${session.coupleId}/${session.userId}/$localId',
      );

final _seedEntries = {
  for (final entry in AppData.seed().entries) entry.id: entry,
};

class OutboxTask {
  const OutboxTask({this.mutation, this.syncState = SyncStates.local})
    : deferred = false;

  const OutboxTask.deferred()
    : mutation = null,
      syncState = SyncStates.local,
      deferred = true;

  final PushMutation? mutation;
  final String syncState;
  final bool deferred;
}

/// Turns a queued operation into what has to be sent, read from the current
/// rows so that the newest local content wins.
class OutboxReader {
  OutboxReader(this._db, this._media)
    : _queue = SyncQueueRepository(_db),
      _responses = ResponsesRepository(_db),
      _versions = TextVersionsRepository(_db);

  final TextVersionsRepository _versions;

  final AppDatabase _db;
  final MediaLibrary _media;
  final SyncQueueRepository _queue;
  final ResponsesRepository _responses;

  Future<OutboxTask> read(SyncOperation operation, SyncSession session) =>
      operation.entityType == EntriesRepository.mediaEntityType
      ? _attachment(operation, session)
      : _db.transaction(
          () async => switch (operation.entityType) {
            EntriesRepository.entityType => _entry(operation, session),
            EntriesRepository.perspectiveEntityType => _perspective(
              operation.entityId,
              session,
            ),
            EntriesRepository.milestoneEntityType => _milestone(
              operation,
              session,
            ),
            CoupleProfileRepository.entityType => _couple(
              operation.entityId,
              session,
            ),
            DayPagesRepository.coverEntityType => _dayCover(
              operation.entityId,
              session,
            ),
            DayPagesRepository.moodEntityType => _dayDetail(
              operation,
              DayField.mood,
            ),
            DayPagesRepository.locationEntityType => _dayDetail(
              operation,
              DayField.location,
            ),
            DateIdeasRepository.entityType => _dateIdea(operation),
            ResponsesRepository.commentEntityType => _comment(
              operation,
              session,
            ),
            ResponsesRepository.reactionEntityType => _reaction(
              operation.entityId,
              session,
            ),
            _ => _profile(operation.entityId, session),
          },
        );

  Future<OutboxTask> _entry(
    SyncOperation operation,
    SyncSession session,
  ) async {
    final id = operation.entityId;
    final serverId = serverEntityId(id, session);
    if (operation.operation == 'delete') {
      return OutboxTask(
        mutation: EntryPurge(
          serverId,
          onlyExpired: _isExpiry(operation),
          baseRevision: await _versions.revision(operation.entityType, id),
        ),
      );
    }
    final row = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return const OutboxTask();
    final milestone = await _milestoneRow(id);
    if (milestone != null && !isOwnMemory(row.authorId, session.userId)) {
      return const OutboxTask(syncState: SyncStates.synced);
    }
    final title = milestone?.title ?? row.title;
    final stored = await (_db.select(
      _db.entryBodies,
    )..where((t) => t.entryId.equals(id))).getSingleOrNull();
    final photos = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.entryId.equals(id))).get();
    final seed = _seedEntries[id];
    final body = row.bodyKey != null || stored?.body == seed?.body
        ? ''
        : stored?.body ?? '';
    final wroteTitle =
        (row.titleKey == null || title != row.title) &&
        title.isNotEmpty &&
        title != seed?.title;
    final isDemo = seed != null || row.bodyKey != null || row.titleKey != null;
    if (isDemo &&
        !row.wasPushed &&
        body.isEmpty &&
        !wroteTitle &&
        photos.every(
          (photo) => photo.localBase64 == null && photo.checksum == null,
        )) {
      return const OutboxTask();
    }
    _requireOwn(row.authorId, session);
    await (_db.update(_db.memoryEntries)..where((t) => t.id.equals(id))).write(
      const MemoryEntriesCompanion(wasPushed: Value(true)),
    );
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.id.equals(row.dayId))).getSingle();
    return OutboxTask(
      syncState: photos.every(isMediaUploaded)
          ? SyncStates.synced
          : SyncStates.local,
      mutation: EntryUpsert(
        serverId,
        localDate: milestone?.localDate ?? day.localDate,
        kind: row.kind,
        visibility: row.visibility,
        revealDate: row.revealDate,
        createdAt: row.createdAt,
        deletedAt: milestone != null ? milestone.deletedAt : row.deletedAt,
        body: body,
        title: title,
        recurrence: milestone?.recurrence ?? row.recurrence,
        isMilestone: milestone != null,
        baseRevision: await _versions.revision(
          EntriesRepository.entityType,
          id,
        ),
        baseTitleRevision: await _versions.revision(
          EntriesRepository.milestoneEntityType,
          id,
        ),
      ),
    );
  }

  Future<OutboxTask> _attachment(
    SyncOperation operation,
    SyncSession session,
  ) async {
    final id = operation.entityId;
    final serverId = serverEntityId(id, session);
    if (operation.operation == 'delete') {
      final payload = operation.payload;
      if (payload == null) {
        return OutboxTask(mutation: MediaDelete(serverId));
      }
      const prefix = EntriesRepository.deletedWithPrefix;
      final withEntry = payload.startsWith(prefix);
      final entryId = withEntry ? payload.substring(prefix.length) : payload;
      if (await _queue.hasPending(EntriesRepository.entityType, entryId)) {
        return const OutboxTask.deferred();
      }
      return OutboxTask(
        mutation: MediaDelete(
          serverId,
          expiredEntryId: withEntry ? null : serverEntityId(entryId, session),
        ),
      );
    }
    final row = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final entryId = row?.entryId;
    if (row == null || entryId == null) return const OutboxTask();
    if (!isOwnMemory(row.ownerId ?? '', session.userId) ||
        (row.localBase64 == null && row.remoteUrl != null)) {
      return const OutboxTask(syncState: SyncStates.synced);
    }
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entryId))).getSingleOrNull();
    if (entry == null) return const OutboxTask();
    if (!entry.wasPushed ||
        entry.deletedAt != null ||
        await _queue.hasPending(EntriesRepository.entityType, entryId)) {
      return const OutboxTask.deferred();
    }
    final files = row.storagePath == null ? await _media.uploadFiles(id) : null;
    final current = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(id))).getSingle();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: MediaUpsert(
        serverId,
        entryId: serverEntityId(entryId, session),
        position: current.position,
        createdAt: current.createdAt,
        width: current.width,
        height: current.height,
        checksum: current.checksum,
        takenAt: current.takenAt,
        description: current.description,
        storedByteSize: current.byteSize,
        files: files,
      ),
    );
  }

  Future<OutboxTask> _milestone(
    SyncOperation operation,
    SyncSession session,
  ) async {
    final id = operation.entityId;
    final serverId = serverEntityId(id, session);
    if (operation.operation == 'delete') {
      return OutboxTask(
        mutation: MilestonePurge(
          serverId,
          onlyExpired: _isExpiry(operation),
          baseRevision: await _versions.revision(operation.entityType, id),
        ),
      );
    }
    final row = await _milestoneRow(id);
    if (row == null) return const OutboxTask();
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (entry != null &&
        (isOwnMemory(entry.authorId, session.userId) ||
            entry.visibility != Visibility.shared)) {
      return const OutboxTask(syncState: SyncStates.synced);
    }
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: MilestoneUpsert(
        serverId,
        title: row.deletedAt == null ? row.title : '',
        localDate: row.localDate,
        recurrence: row.recurrence,
        createdAt: row.createdAt,
        deletedAt: row.deletedAt,
        baseRevision: await _versions.revision(operation.entityType, id),
      ),
    );
  }

  Future<OutboxTask> _dayCover(String localDate, SyncSession session) async {
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.localDate.equals(localDate))).getSingleOrNull();
    final mediaId = day?.coverMediaId;
    if (mediaId == null) return const OutboxTask();
    final photo = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(mediaId))).getSingleOrNull();
    if (photo == null || photo.entryId == null) return const OutboxTask();
    if (await _queue.isKept(EntriesRepository.mediaEntityType, mediaId)) {
      return const OutboxTask();
    }
    if (photo.storagePath == null) {
      return await _queue.hasPending(EntriesRepository.mediaEntityType, mediaId)
          ? const OutboxTask.deferred()
          : const OutboxTask();
    }
    return OutboxTask(
      mutation: DayCoverUpsert(
        localDate,
        mediaId: serverEntityId(mediaId, session),
      ),
    );
  }

  Future<OutboxTask> _dayDetail(SyncOperation operation, DayField field) async {
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.localDate.equals(operation.entityId))).getSingleOrNull();
    if (day == null) return const OutboxTask();
    return OutboxTask(
      mutation: DayDetailUpsert(
        operation.entityId,
        field: field,
        value: switch (field) {
          DayField.mood => day.mood,
          DayField.location => day.locationLabel,
        },
        editedAt: operation.createdAt,
      ),
    );
  }

  Future<OutboxTask> _couple(String id, SyncSession session) async {
    final row = await (_db.select(
      _db.couples,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return const OutboxTask();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: CoupleUpsert(
        session.coupleId,
        anniversaryDate: row.anniversaryDate,
        name: row.name,
        timezone: coupleLocation(row.timezone) == null ? null : row.timezone,
      ),
    );
  }

  Future<MilestoneRow?> _milestoneRow(String id) => (_db.select(
    _db.milestones,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<OutboxTask> _perspective(String id, SyncSession session) async {
    final row = await (_db.select(
      _db.perspectives,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null ||
        row.bodyKey != null ||
        row.authorId == localPartnerProfileId) {
      return const OutboxTask();
    }
    _requireOwn(row.authorId, session);
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.id.equals(row.dayId))).getSingle();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: PerspectiveUpsert(
        serverEntityId(id, session),
        localDate: day.localDate,
        createdAt: row.createdAt,
        body: row.body,
        ready: row.ready,
        revealedEarly: row.revealedEarly,
        baseRevision: await _versions.revision(
          EntriesRepository.perspectiveEntityType,
          id,
        ),
      ),
    );
  }

  Future<OutboxTask> _dateIdea(SyncOperation operation) async {
    final id = operation.entityId;
    if (operation.operation == 'delete') {
      return OutboxTask(mutation: DateIdeaDelete(id));
    }
    final row = await (_db.select(
      _db.dateIdeas,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return const OutboxTask();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: DateIdeaUpsert(
        id,
        title: row.title,
        details: row.details,
        status: DateIdeaStatus.values.byName(row.status),
        plannedDate: row.plannedDate,
        createdAt: row.createdAt,
        isEdit: row.wasPushed,
      ),
    );
  }

  Future<OutboxTask> _comment(
    SyncOperation operation,
    SyncSession session,
  ) async {
    final id = operation.entityId;
    final serverId = serverEntityId(id, session);
    if (operation.operation == 'delete') {
      return OutboxTask(mutation: CommentDelete(serverId));
    }
    final row = await (_db.select(
      _db.comments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || !isOwnMemory(row.authorId, session.userId)) {
      return const OutboxTask();
    }
    if (await _responses.neverUploads(row.entryId)) return const OutboxTask();
    if (!await _canRespond(row.entryId)) return const OutboxTask.deferred();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: CommentUpsert(
        serverId,
        entryId: serverEntityId(row.entryId, session),
        body: row.body,
        createdAt: row.createdAt,
        isEdit: row.wasPushed,
      ),
    );
  }

  Future<OutboxTask> _reaction(String entryId, SyncSession session) async {
    final rows = await (_db.select(
      _db.reactions,
    )..where((t) => t.entryId.equals(entryId))).get();
    final reacted = rows.any(
      (row) => isOwnMemory(row.authorId, session.userId),
    );
    if (reacted) {
      if (await _responses.neverUploads(entryId)) return const OutboxTask();
      if (!await _canRespond(entryId)) return const OutboxTask.deferred();
    }
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: ReactionSet(serverEntityId(entryId, session), reacted: reacted),
    );
  }

  Future<bool> _canRespond(String entryId) async {
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entryId))).getSingleOrNull();
    return entry != null &&
        entry.wasPushed &&
        entry.deletedAt == null &&
        !await _queue.hasPending(EntriesRepository.entityType, entryId);
  }

  Future<OutboxTask> _profile(String id, SyncSession session) async {
    final row = await (_db.select(
      _db.profiles,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final ownDeviceProfile =
        id == localProfileId &&
        (row?.displayName.isNotEmpty == true || row?.avatarMediaId != null);
    if (row == null || (id != session.userId && !ownDeviceProfile)) {
      return const OutboxTask();
    }
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: ProfileUpsert(
        session.userId,
        displayName: row.displayName,
        avatar: row.avatarMediaId,
        locale: row.locale,
      ),
    );
  }

  bool _isExpiry(SyncOperation operation) =>
      operation.payload == EntriesRepository.expiredPayload;

  void _requireOwn(String authorId, SyncSession session) {
    if (!isOwnMemory(authorId, session.userId)) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
  }
}
