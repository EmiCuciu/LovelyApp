import 'package:drift/drift.dart';

import '../../core/memory_access.dart';
import '../app_state.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import '../repositories/couple_profile_repository.dart';
import '../repositories/date_ideas_repository.dart';
import '../repositories/day_pages_repository.dart';
import '../repositories/entries_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/responses_repository.dart';
import '../repositories/sync_remote.dart';
import '../repositories/text_versions_repository.dart';
import 'outbox_reader.dart';

class InboxResult {
  const InboxResult({required this.changed, this.heldBack});

  final bool changed;
  final RemoteEntry? heldBack;
}

/// Writes server rows into the local database without queueing them again. A
/// row with a queued operation is never touched: it is reported as held back so
/// that it is fetched again once the outbox or conflict handling resolved it.
class InboxWriter {
  InboxWriter(this._db, {DateTime Function() clock = DateTime.now})
    : _clock = clock,
      _days = DayPagesRepository(_db),
      _entries = EntriesRepository(_db),
      _versions = TextVersionsRepository(_db);

  final TextVersionsRepository _versions;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final DayPagesRepository _days;
  final EntriesRepository _entries;

  Future<String?> cursor(SyncSession session) async {
    final row = await (_db.select(
      _db.syncCursors,
    )..where((t) => t.scope.equals(_scope(session)))).getSingleOrNull();
    return row?.updatedAt;
  }

  Future<void> saveCursor(SyncSession session, String updatedAt) => _db
      .into(_db.syncCursors)
      .insertOnConflictUpdate(
        SyncCursorsCompanion.insert(
          scope: _scope(session),
          updatedAt: updatedAt,
        ),
      );

  Future<InboxResult> apply(
    List<RemoteEntry> entries,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queuedEntries();
    final queuedViews = await _queued(EntriesRepository.perspectiveEntityType);
    final aliases = await _aliases(session);
    var changed = false;
    RemoteEntry? heldBack;
    for (final remote in entries) {
      final id = aliases[remote.id] ?? remote.id;
      final applied = remote.kind == 'perspective'
          ? await _applyPerspective(remote, id, session, queuedViews)
          : queued.contains(id)
          ? null
          : await _applyEntry(remote, id, session);
      if (applied == null) {
        if (heldBack == null || remote.updatedAt.isBefore(heldBack.updatedAt)) {
          heldBack = remote;
        }
      } else {
        changed = changed || applied;
      }
    }
    return InboxResult(changed: changed, heldBack: heldBack);
  });

  Future<List<String>> missing(
    List<RemoteEntryRef> visible,
    SyncSession session,
  ) async {
    final known = {
      for (final row in await _db.select(_db.memoryEntries).get())
        serverEntityId(row.id, session),
      for (final row in await _db.select(_db.perspectives).get())
        serverEntityId(row.id, session),
      for (final id in await _queuedEntries()) serverEntityId(id, session),
    };
    return [
      for (final entry in visible)
        if (!known.contains(entry.id) &&
            (entry.deletedAt == null || entry.authorId == session.userId))
          entry.id,
    ];
  }

  Future<List<String>> unreadSealedCapsules(SyncSession session) async {
    final capsules =
        await (_db.select(_db.memoryEntries)..where(
              (t) =>
                  t.kind.equalsValue(EntryKind.capsule) &
                  t.visibility.equalsValue(Visibility.sealed),
            ))
            .get();
    final withBody = {
      for (final row in await _db.select(_db.entryBodies).get()) row.entryId,
    };
    return [
      for (final row in capsules)
        if (!isOwnMemory(row.authorId, session.userId) &&
            !withBody.contains(row.id))
          serverEntityId(row.id, session),
    ];
  }

  Future<bool> removeHidden(
    Set<String> visible,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queuedEntries();
    final queuedViews = await _queued(EntriesRepository.perspectiveEntityType);
    bool hidden(String id, String authorId, Set<String> pending) =>
        !isOwnMemory(authorId, session.userId) &&
        authorId != localPartnerProfileId &&
        !pending.contains(id) &&
        !visible.contains(serverEntityId(id, session));

    var changed = false;
    for (final row in await _db.select(_db.memoryEntries).get()) {
      if (!hidden(row.id, row.authorId, queued)) continue;
      await _versions.removeHistory(row.id);
      if (!await _hasLocalOnlyMedia(row.id)) {
        await _entries.removeRows(row.id);
      } else if (row.visibility != Visibility.private) {
        await (_db.update(
          _db.memoryEntries,
        )..where((t) => t.id.equals(row.id))).write(
          const MemoryEntriesCompanion(visibility: Value(Visibility.private)),
        );
      } else {
        continue;
      }
      changed = true;
    }
    for (final row in await _db.select(_db.perspectives).get()) {
      if (!hidden(row.id, row.authorId, queuedViews)) continue;
      await _versions.removeHistory(row.id);
      await _removePerspective(row.id);
      changed = true;
    }
    return changed;
  });

  Future<bool> applyProfiles(List<Profile> profiles, SyncSession session) =>
      _db.transaction(() async {
        final queued = await _queued(ProfilesRepository.entityType);
        var changed = false;
        for (final profile in profiles) {
          final signedIn = await _profile(profile.id);
          final id = profile.id == session.userId && signedIn == null
              ? localProfileId
              : profile.id;
          if (queued.contains(id)) continue;
          final existing = await _profile(id);
          if (existing?.displayName == profile.displayName &&
              existing?.locale == profile.locale &&
              existing?.avatarMediaId == profile.avatar &&
              (existing?.deletedAt != null) == profile.former) {
            continue;
          }
          final stamp = _clock().toUtc();
          await _db
              .into(_db.profiles)
              .insertOnConflictUpdate(
                ProfilesCompanion.insert(
                  id: id,
                  createdAt: existing?.createdAt ?? stamp,
                  updatedAt: stamp,
                  syncState: const Value(SyncStates.synced),
                  displayName: Value(profile.displayName),
                  locale: Value(profile.locale),
                  avatarMediaId: Value(profile.avatar),
                  deletedAt: Value(profile.former ? stamp : null),
                ),
              );
          changed = true;
        }
        return changed;
      });

  Future<ProfileRow?> _profile(String id) => (_db.select(
    _db.profiles,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Set<String>> _queuedEntries() async => {
    ...await _queued(EntriesRepository.entityType),
    ...await _queued(EntriesRepository.milestoneEntityType),
  };

  Future<bool> _hasLocalOnlyMedia(String entryId) async {
    final rows = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.entryId.equals(entryId) & t.storagePath.isNull())).get();
    return rows.isNotEmpty;
  }

  Future<bool> applyMilestones(
    List<RemoteMilestone> milestones,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queuedEntries();
    final aliases = await _aliases(session);
    var changed = false;
    for (final remote in milestones) {
      final id = aliases[remote.id] ?? remote.id;
      if (queued.contains(id)) continue;
      changed = await _applyMilestone(remote, id, session) || changed;
    }
    return changed;
  });

  Future<bool> _applyMilestone(
    RemoteMilestone remote,
    String id,
    SyncSession session,
  ) async {
    final existing = await (_db.select(
      _db.milestones,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final entry = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final own = entry != null && isOwnMemory(entry.authorId, session.userId);
    final blanked = remote.deletedAt != null && remote.title.isEmpty;
    if (!own && (remote.purgedAt != null || blanked)) {
      await _versions.removeHistory(id);
    }
    if (remote.purgedAt != null) {
      if (existing == null) return false;
      await (_db.delete(_db.milestones)..where((t) => t.id.equals(id))).go();
      return true;
    }
    await _versions.setRevision(
      EntriesRepository.milestoneEntityType,
      id,
      remote.revision,
    );
    final deletedAt = remote.deletedAt;
    if (deletedAt != null && (own || existing == null)) return false;

    final title = remote.title;
    if (existing != null &&
        existing.title == title &&
        existing.localDate == remote.localDate &&
        existing.recurrence == remote.recurrence &&
        existing.deletedAt?.millisecondsSinceEpoch ==
            deletedAt?.millisecondsSinceEpoch) {
      return false;
    }
    if (existing != null &&
        deletedAt == null &&
        existing.title.isNotEmpty &&
        existing.title != title) {
      await _versions.add(
        TextVersionKind.history,
        entityType: EntriesRepository.milestoneEntityType,
        entityId: id,
        title: existing.title,
        now: _clock(),
      );
    }
    if (existing?.deletedAt != null && deletedAt == null) {
      await _versions.add(
        TextVersionKind.notice,
        entityType: EntriesRepository.milestoneEntityType,
        entityId: id,
        title: title,
        now: _clock(),
      );
    }
    await _db
        .into(_db.milestones)
        .insertOnConflictUpdate(
          MilestonesCompanion.insert(
            id: id,
            createdAt: existing?.createdAt ?? remote.createdAt,
            updatedAt: remote.updatedAt,
            revision: Value((existing?.revision ?? 0) + 1),
            deletedAt: Value(deletedAt),
            syncState: const Value(SyncStates.synced),
            coupleId: localCoupleId,
            title: title,
            localDate: remote.localDate,
            recurrence: Value(remote.recurrence),
          ),
        );
    return true;
  }

  Future<bool> applyMedia(List<RemoteMedia> media, SyncSession session) =>
      _db.transaction(() async {
        final queued = await _queued(EntriesRepository.mediaEntityType);
        final aliases = await _aliases(session);
        final entries = {
          for (final row in await _db.select(_db.memoryEntries).get()) row.id,
        };
        final rows = {
          for (final row in await _db.select(_db.mediaAttachments).get())
            serverEntityId(row.id, session): row,
        };
        final listed = <String>{};
        var changed = false;
        for (final remote in media) {
          if (remote.deletedAt != null) continue;
          listed.add(remote.id);
          final existing = rows[remote.id];
          final id = existing?.id ?? remote.id;
          final entryId = aliases[remote.entryId] ?? remote.entryId;
          if (entryId == null ||
              !entries.contains(entryId) ||
              queued.contains(id) ||
              (existing != null &&
                  existing.entryId == entryId &&
                  existing.storagePath == remote.storagePath &&
                  existing.thumbPath == remote.thumbPath &&
                  existing.description == remote.description &&
                  existing.position == remote.position)) {
            continue;
          }
          await _db
              .into(_db.mediaAttachments)
              .insertOnConflictUpdate(
                MediaAttachmentsCompanion.insert(
                  id: id,
                  createdAt: existing?.createdAt ?? remote.createdAt,
                  updatedAt: _clock().toUtc(),
                  syncState: const Value(SyncStates.synced),
                  coupleId: localCoupleId,
                  entryId: Value(entryId),
                  ownerId: Value(
                    remote.ownerId == session.userId
                        ? existing?.ownerId
                        : remote.ownerId,
                  ),
                  storagePath: Value(remote.storagePath),
                  thumbPath: Value(remote.thumbPath),
                  width: Value(remote.width),
                  height: Value(remote.height),
                  checksum: Value(remote.checksum),
                  takenAt: Value(remote.takenAt),
                  description: Value(remote.description),
                  position: Value(remote.position),
                  byteSize: Value(remote.byteSize),
                ),
              );
          changed = true;
        }
        for (final MapEntry(key: serverId, value: row) in rows.entries) {
          if (row.storagePath == null ||
              row.entryId == null ||
              listed.contains(serverId) ||
              queued.contains(row.id)) {
            continue;
          }
          await _entries.detachOrRemoveMedia(row);
          changed = true;
        }
        return changed;
      });

  Future<bool> applyDateIdeas(List<DateIdea> ideas) =>
      _db.transaction(() async {
        final queued = await _queued(DateIdeasRepository.entityType);
        final rows = {
          for (final row in await _db.select(_db.dateIdeas).get()) row.id: row,
        };
        var changed = false;
        for (final remote in ideas) {
          final existing = rows[remote.id];
          if (queued.contains(remote.id) ||
              existing?.syncState == SyncStates.local ||
              (existing != null &&
                  existing.title == remote.title &&
                  existing.details == remote.details &&
                  existing.status == remote.status.name &&
                  existing.plannedDate == remote.plannedDate)) {
            continue;
          }
          await _db
              .into(_db.dateIdeas)
              .insertOnConflictUpdate(
                DateIdeasCompanion.insert(
                  id: remote.id,
                  createdAt: remote.createdAt,
                  updatedAt: _clock().toUtc(),
                  syncState: const Value(SyncStates.synced),
                  title: remote.title,
                  details: remote.details,
                  status: remote.status.name,
                  plannedDate: Value(remote.plannedDate),
                  wasPushed: const Value(true),
                ),
              );
          changed = true;
        }
        final listed = {for (final remote in ideas) remote.id};
        for (final row in rows.values) {
          if (row.syncState != SyncStates.synced ||
              listed.contains(row.id) ||
              queued.contains(row.id)) {
            continue;
          }
          await (_db.delete(
            _db.dateIdeas,
          )..where((t) => t.id.equals(row.id))).go();
          changed = true;
        }
        return changed;
      });

  Future<bool> applyComments(
    List<RemoteComment> comments,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queued(ResponsesRepository.commentEntityType);
    final aliases = await _aliases(session);
    final entries = await _entryIds();
    final rows = {
      for (final row in await _db.select(_db.comments).get())
        serverEntityId(row.id, session): row,
    };
    var changed = false;
    for (final remote in comments) {
      final existing = rows[remote.id];
      final id = existing?.id ?? remote.id;
      final entryId = aliases[remote.entryId] ?? remote.entryId;
      if (!entries.contains(entryId) ||
          queued.contains(id) ||
          existing?.syncState == SyncStates.local ||
          existing?.body == remote.body) {
        continue;
      }
      await _db
          .into(_db.comments)
          .insertOnConflictUpdate(
            CommentsCompanion.insert(
              id: id,
              createdAt: remote.createdAt,
              updatedAt: _clock().toUtc(),
              syncState: const Value(SyncStates.synced),
              entryId: entryId,
              authorId:
                  existing?.authorId ?? _localAuthor(remote.authorId, session),
              body: remote.body,
              wasPushed: const Value(true),
            ),
          );
      changed = true;
    }
    final listed = {for (final remote in comments) remote.id};
    for (final MapEntry(key: serverId, value: row) in rows.entries) {
      if (row.syncState != SyncStates.synced ||
          listed.contains(serverId) ||
          queued.contains(row.id)) {
        continue;
      }
      await (_db.delete(_db.comments)..where((t) => t.id.equals(row.id))).go();
      changed = true;
    }
    return changed;
  });

  Future<bool> applyReactions(
    List<RemoteReaction> reactions,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queued(ResponsesRepository.reactionEntityType);
    final aliases = await _aliases(session);
    final entries = await _entryIds();
    (String, String) keyOf(String entryId, String authorId) => (
      entryId,
      isOwnMemory(authorId, session.userId) ? session.userId : authorId,
    );
    final rows = {
      for (final row in await _db.select(_db.reactions).get())
        keyOf(row.entryId, row.authorId): row,
    };
    final listed = <(String, String)>{};
    var changed = false;
    for (final remote in reactions) {
      final entryId = aliases[remote.entryId] ?? remote.entryId;
      final key = keyOf(entryId, remote.authorId);
      listed.add(key);
      if (!entries.contains(entryId) ||
          queued.contains(entryId) ||
          rows.containsKey(key)) {
        continue;
      }
      await _db
          .into(_db.reactions)
          .insert(
            ReactionsCompanion.insert(
              entryId: entryId,
              authorId: _localAuthor(remote.authorId, session),
              createdAt: remote.createdAt,
              syncState: const Value(SyncStates.synced),
            ),
          );
      changed = true;
    }
    for (final MapEntry(key: key, value: row) in rows.entries) {
      if (row.syncState != SyncStates.synced ||
          listed.contains(key) ||
          queued.contains(row.entryId)) {
        continue;
      }
      await (_db.delete(_db.reactions)..where(
            (t) =>
                t.entryId.equals(row.entryId) & t.authorId.equals(row.authorId),
          ))
          .go();
      changed = true;
    }
    return changed;
  });

  Future<Set<String>> _entryIds() async => {
    for (final row in await _db.select(_db.memoryEntries).get()) row.id,
  };

  String _localAuthor(String authorId, SyncSession session) =>
      authorId == session.userId ? localProfileId : authorId;

  Future<bool> applyDayCovers(
    List<RemoteDayCover> covers,
    SyncSession session,
  ) => _db.transaction(() async {
    final queued = await _queued(DayPagesRepository.coverEntityType);
    final mediaIds = {
      for (final row in await _db.select(_db.mediaAttachments).get())
        serverEntityId(row.id, session): row.id,
    };
    var changed = false;
    for (final remote in covers) {
      if (queued.contains(remote.localDate)) continue;
      final mediaId = mediaIds[remote.mediaId] ?? remote.mediaId;
      final dayId = await _days.ensureDay(remote.localDate, now: _clock());
      final written =
          await (_db.update(_db.dayPages)..where(
                (t) =>
                    t.id.equals(dayId) &
                    (t.coverMediaId.isNull() |
                        t.coverMediaId.equals(mediaId).not()),
              ))
              .write(DayPagesCompanion(coverMediaId: Value(mediaId)));
      changed = written > 0 || changed;
    }
    return changed;
  });

  Future<bool> applyDayDetails(List<RemoteDayDetail> details) =>
      _db.transaction(() async {
        final queuedMoods = await _queued(DayPagesRepository.moodEntityType);
        final queuedLocations = await _queued(
          DayPagesRepository.locationEntityType,
        );
        var changed = false;
        for (final remote in details) {
          final dayId = await _days.ensureDay(remote.localDate, now: _clock());
          final row = await (_db.select(
            _db.dayPages,
          )..where((t) => t.id.equals(dayId))).getSingle();
          Future<void> write(DayField field, String? value) async {
            await _days.writeDetail(dayId, field, value, _clock().toUtc());
            changed = true;
          }

          if (remote.hasMood &&
              remote.mood != row.mood &&
              !queuedMoods.contains(remote.localDate)) {
            await write(DayField.mood, remote.mood);
          }
          if (remote.hasLocation &&
              remote.location != row.locationLabel &&
              !queuedLocations.contains(remote.localDate)) {
            await write(DayField.location, remote.location);
          }
        }
        return changed;
      });

  Future<bool> applyCouple(RemoteCouple couple) => _db.transaction(() async {
    final queued = await _queued(CoupleProfileRepository.entityType);
    if (queued.contains(localCoupleId)) return false;
    final existing = await (_db.select(
      _db.couples,
    )..where((t) => t.id.equals(localCoupleId))).getSingleOrNull();
    final keepsLocalDate =
        couple.anniversaryDate == null &&
        existing?.anniversaryDate != null &&
        existing?.syncState != SyncStates.synced;
    final anniversaryDate = keepsLocalDate
        ? existing?.anniversaryDate
        : couple.anniversaryDate;
    if (existing != null &&
        existing.name == couple.name &&
        existing.anniversaryDate == anniversaryDate &&
        existing.timezone == couple.timezone) {
      return false;
    }
    final stamp = _clock().toUtc();
    await _db
        .into(_db.couples)
        .insertOnConflictUpdate(
          CouplesCompanion.insert(
            id: localCoupleId,
            createdAt: existing?.createdAt ?? stamp,
            updatedAt: stamp,
            syncState: Value(
              keepsLocalDate ? SyncStates.pending : SyncStates.synced,
            ),
            name: Value(couple.name),
            anniversaryDate: Value(anniversaryDate),
            timezone: Value(couple.timezone),
          ),
        );
    return true;
  });

  Future<bool> _applyEntry(
    RemoteEntry remote,
    String id,
    SyncSession session,
  ) async {
    final existing = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final deletedAt = remote.deletedAt;
    final expired =
        remote.authorId != session.userId &&
        deletedAt != null &&
        !deletedAt.isAfter(_clock().subtract(trashRetention));
    if (remote.purgedAt != null || expired) {
      if (remote.authorId != session.userId) {
        await _versions.removeHistory(id);
      }
      if (existing == null || await _hasLocalOnlyMedia(id)) return false;
      await _entries.removeRows(
        id,
        keepOriginals: remote.authorId != session.userId,
      );
      return true;
    }
    await _versions.setRevision(
      EntriesRepository.entityType,
      id,
      remote.revision,
    );
    final withheld =
        remote.authorId != session.userId &&
        remote.visibility == Visibility.sealed &&
        remote.body == null;
    if (withheld) await _versions.removeHistory(id);
    final body = remote.body ?? '';
    final stored = await (_db.select(
      _db.entryBodies,
    )..where((t) => t.entryId.equals(id))).getSingleOrNull();
    if (existing != null &&
        _isCurrent(existing.updatedAt, remote) &&
        !(stored == null && body.isNotEmpty)) {
      return false;
    }

    final isDemo = id != remote.id;
    final keepText = isDemo && existing != null && body.isEmpty;
    final keepTitle =
        existing != null &&
        (remote.title.isEmpty ? isDemo : remote.title == existing.title);
    if (existing != null && !withheld) {
      final oldBody = stored?.body ?? '';
      final newBody = keepText ? oldBody : body;
      final newTitle = keepTitle ? existing.title : remote.title;
      if (existing.bodyKey == null &&
          (oldBody.isNotEmpty || existing.title.isNotEmpty) &&
          (oldBody != newBody || existing.title != newTitle)) {
        await _versions.add(
          TextVersionKind.history,
          entityType: EntriesRepository.entityType,
          entityId: id,
          title: existing.title,
          body: oldBody,
          now: _clock(),
        );
      }
      if (existing.deletedAt != null && deletedAt == null) {
        await _versions.add(
          TextVersionKind.notice,
          entityType: EntriesRepository.entityType,
          entityId: id,
          title: newTitle,
          body: newBody,
          now: _clock(),
        );
      }
    }
    final photos = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.entryId.equals(id))).get();
    final dayId = await _days.ensureDay(remote.localDate, now: _clock());

    await _db
        .into(_db.memoryEntries)
        .insertOnConflictUpdate(
          MemoryEntriesCompanion.insert(
            id: id,
            createdAt: existing?.createdAt ?? remote.createdAt,
            updatedAt: remote.updatedAt,
            revision: Value((existing?.revision ?? 0) + 1),
            deletedAt: Value(deletedAt),
            syncState: Value(
              !photos.every(isMediaUploaded)
                  ? SyncStates.local
                  : SyncStates.synced,
            ),
            dayId: dayId,
            coupleId: localCoupleId,
            authorId:
                existing?.authorId ??
                (remote.authorId == session.userId
                    ? localProfileId
                    : remote.authorId),
            kind: const EntryKindConverter().fromSql(remote.kind),
            visibility: remote.visibility,
            sealedState: Value(remote.sealedState),
            revealDate: Value(remote.revealDate),
            revealedAt: Value(remote.revealedAt),
            bodyKey: keepText ? const Value.absent() : const Value(null),
            title: keepTitle ? const Value.absent() : Value(remote.title),
            titleKey: keepTitle ? const Value.absent() : const Value(null),
            capsuleVisibleToPartner: Value(
              remote.visibility != Visibility.secretCapsule,
            ),
            recurrence: Value(remote.recurrence),
            wasPushed: const Value(true),
          ),
        );

    if (!keepText) {
      if (body.isEmpty) {
        await (_db.delete(
          _db.entryBodies,
        )..where((t) => t.entryId.equals(id))).go();
      } else {
        await _db
            .into(_db.entryBodies)
            .insertOnConflictUpdate(
              EntryBodiesCompanion.insert(
                entryId: id,
                body: Value(body),
                updatedAt: remote.updatedAt,
              ),
            );
      }
    }

    if (remote.isMilestone == true) {
      await _db
          .into(_db.milestones)
          .insertOnConflictUpdate(
            MilestonesCompanion.insert(
              id: id,
              createdAt: remote.createdAt,
              updatedAt: remote.updatedAt,
              deletedAt: Value(deletedAt),
              syncState: const Value(SyncStates.synced),
              coupleId: localCoupleId,
              title: remote.title,
              localDate: remote.localDate,
              recurrence: Value(remote.recurrence),
            ),
          );
    } else if (remote.isMilestone == false) {
      await (_db.delete(_db.milestones)..where((t) => t.id.equals(id))).go();
    }
    return true;
  }

  Future<bool?> _applyPerspective(
    RemoteEntry remote,
    String id,
    SyncSession session,
    Set<String> queued,
  ) async {
    final dayId = await _days.ensureDay(remote.localDate, now: _clock());
    final own = remote.authorId == session.userId;
    final authors = own ? [session.userId, localProfileId] : [remote.authorId];
    final rows =
        await (_db.select(_db.perspectives)..where(
              (t) =>
                  t.id.equals(id) |
                  (t.dayId.equals(dayId) & t.authorId.isIn(authors)),
            ))
            .get();
    if (rows.any((row) => queued.contains(row.id))) return null;
    final same = rows.where((row) => row.id == id).firstOrNull;

    if (remote.purgedAt != null || remote.deletedAt != null) {
      if (!own) await _versions.removeHistory(id);
      if (same == null) return false;
      await _removePerspective(id);
      return true;
    }
    await _versions.setRevision(
      EntriesRepository.perspectiveEntityType,
      id,
      remote.revision,
    );
    if (same != null && _isCurrent(same.updatedAt, remote)) return false;
    final newerLocal = rows.any(
      (row) =>
          row.id != id &&
          row.bodyKey == null &&
          row.updatedAt.isAfter(remote.updatedAt),
    );
    if (newerLocal) return false;

    for (final row in rows) {
      if (row.bodyKey == null && row.body != (remote.body ?? '')) {
        await _versions.add(
          TextVersionKind.history,
          entityType: EntriesRepository.perspectiveEntityType,
          entityId: id,
          body: row.body,
          now: _clock(),
        );
      }
      if (row.id != id) {
        if (!own) await _versions.removeHistory(row.id);
        await _removePerspective(row.id);
      }
    }
    if (!own) {
      await (_db.delete(_db.perspectives)..where(
            (t) =>
                t.dayId.equals(dayId) &
                t.authorId.equals(localPartnerProfileId),
          ))
          .go();
    }
    final replaced = rows.firstOrNull;
    await _db
        .into(_db.perspectives)
        .insertOnConflictUpdate(
          PerspectivesCompanion.insert(
            id: id,
            createdAt: remote.createdAt,
            updatedAt: remote.updatedAt,
            revision: Value((same?.revision ?? 0) + 1),
            syncState: const Value(SyncStates.synced),
            dayId: dayId,
            coupleId: localCoupleId,
            authorId:
                replaced?.authorId ?? (own ? localProfileId : remote.authorId),
            body: Value(remote.body ?? ''),
            bodyKey: const Value(null),
            ready: Value(
              remote.sealedState == 'ready' || remote.sealedState == 'revealed',
            ),
            revealedEarly: Value(remote.revealedAt != null),
          ),
        );
    return true;
  }

  Future<void> _removePerspective(String id) =>
      (_db.delete(_db.perspectives)..where((t) => t.id.equals(id))).go();

  bool _isCurrent(DateTime local, RemoteEntry remote) =>
      local.millisecondsSinceEpoch == remote.updatedAt.millisecondsSinceEpoch;

  Future<Set<String>> _queued(String entityType) async {
    final rows = await (_db.select(
      _db.syncOperations,
    )..where((t) => t.entityType.equals(entityType))).get();
    return {for (final row in rows) row.entityId};
  }

  Future<Map<String, String>> _aliases(SyncSession session) async => {
    for (final row in await _db.select(_db.memoryEntries).get())
      if (serverEntityId(row.id, session) != row.id)
        serverEntityId(row.id, session): row.id,
  };

  String _scope(SyncSession session) => '${session.userId}/${session.coupleId}';
}
