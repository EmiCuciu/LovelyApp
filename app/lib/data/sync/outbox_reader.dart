import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_error.dart';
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

String serverEntityId(String localId, String coupleId) =>
    Uuid.isValidUUID(fromString: localId)
    ? localId
    : const Uuid().v5(Namespace.url.value, '$coupleId/$localId');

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
    final serverId = serverEntityId(id, session.coupleId);
    if (operation.operation == 'delete') {
      return OutboxTask(mutation: EntryPurge(serverId));
    }
    final row = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || row.bodyKey != null || row.titleKey != null) {
      return const OutboxTask();
    }
    _requireOwn(row.authorId, session);
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.id.equals(row.dayId))).getSingle();
    final body = await (_db.select(
      _db.entryBodies,
    )..where((t) => t.entryId.equals(id))).getSingleOrNull();
    final milestone = await (_db.select(
      _db.milestones,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final waitingForUpload =
        await (_db.select(_db.mediaAttachments)
              ..where((t) => t.entryId.equals(id) & t.storagePath.isNull())
              ..limit(1))
            .get();
    return OutboxTask(
      syncState: waitingForUpload.isEmpty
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
        body: body?.body ?? '',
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
        serverEntityId(id, session.coupleId),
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
    if (authorId != localProfileId && authorId != session.userId) {
      throw const AppException(AppErrorCode.permissionDenied);
    }
  }
}
