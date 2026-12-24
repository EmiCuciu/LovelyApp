import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_error.dart';
import '../../core/memory_access.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/sync_remote.dart';

const pushedEntityTypes = {
  EntriesRepository.entityType,
  EntriesRepository.perspectiveEntityType,
  ProfilesRepository.entityType,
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
  const OutboxTask({this.mutation, this.syncState = SyncStates.local});

  final PushMutation? mutation;
  final String syncState;
}

/// Turns a queued operation into what has to be sent, read from the current
/// rows so that the newest local content wins.
class OutboxReader {
  OutboxReader(this._db);

  final AppDatabase _db;

  Future<OutboxTask> read(SyncOperation operation, SyncSession session) =>
      _db.transaction(
        () async => switch (operation.entityType) {
          EntriesRepository.entityType => _entry(operation, session),
          EntriesRepository.perspectiveEntityType => _perspective(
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
      return OutboxTask(mutation: EntryPurge(serverId));
    }
    final row = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return const OutboxTask();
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
        row.titleKey == null &&
        row.title.isNotEmpty &&
        row.title != seed?.title;
    final isDemo = seed != null || row.bodyKey != null || row.titleKey != null;
    if (isDemo &&
        !row.wasPushed &&
        body.isEmpty &&
        !wroteTitle &&
        photos.every((photo) => photo.localBase64 == null)) {
      return const OutboxTask();
    }
    _requireOwn(row.authorId, session);
    await (_db.update(_db.memoryEntries)..where((t) => t.id.equals(id))).write(
      const MemoryEntriesCompanion(wasPushed: Value(true)),
    );
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.id.equals(row.dayId))).getSingle();
    final milestone = await (_db.select(
      _db.milestones,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return OutboxTask(
      syncState: photos.every((photo) => photo.storagePath != null)
          ? SyncStates.synced
          : SyncStates.local,
      mutation: EntryUpsert(
        serverId,
        localDate: day.localDate,
        kind: row.kind,
        visibility: row.visibility,
        revealDate: row.revealDate,
        createdAt: row.createdAt,
        deletedAt: row.deletedAt,
        body: body,
        title: row.title,
        recurrence: row.recurrence,
        isMilestone: milestone != null,
      ),
    );
  }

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
      ),
    );
  }

  Future<OutboxTask> _profile(String id, SyncSession session) async {
    final row = await (_db.select(
      _db.profiles,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || id != session.userId) return const OutboxTask();
    return OutboxTask(
      syncState: SyncStates.synced,
      mutation: ProfileUpsert(
        id,
        displayName: row.displayName,
        locale: row.locale,
      ),
    );
  }

  void _requireOwn(String authorId, SyncSession session) {
    if (!isOwnMemory(authorId, session.userId)) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
  }
}
