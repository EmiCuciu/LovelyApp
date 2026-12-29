import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/date_logic.dart';
import '../../core/restore_archive.dart';
import '../app_state.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import '../sync/sync_account.dart';
import 'couple_profile_repository.dart';
import 'date_ideas_repository.dart';
import 'day_pages_repository.dart';
import 'entries_repository.dart';
import 'profiles_repository.dart';
import 'responses_repository.dart';
import 'sync_queue_repository.dart';

final _seed = AppData.seed();

typedef RestoreSummary = ({int added, int skipped, int missingPhotos});

/// Adds the content of a [RestoreArchive] to the local database.
///
/// Existing rows are never changed or removed, except untouched demo
/// placeholders. Only the importing user's own content is queued for upload;
/// everything else stays on this device, authored by the partner placeholder,
/// which sync neither pushes nor removes.
class RestoreRepository {
  RestoreRepository(this._db, {Uuid uuid = const Uuid()})
    : _uuid = uuid,
      _entries = EntriesRepository(_db),
      _days = DayPagesRepository(_db),
      _profiles = ProfilesRepository(_db),
      _responses = ResponsesRepository(_db),
      _couple = CoupleProfileRepository(_db),
      _dateIdeas = DateIdeasRepository(_db),
      _queue = SyncQueueRepository(_db);

  final AppDatabase _db;
  final Uuid _uuid;
  final EntriesRepository _entries;
  final DayPagesRepository _days;
  final ProfilesRepository _profiles;
  final ResponsesRepository _responses;
  final CoupleProfileRepository _couple;
  final DateIdeasRepository _dateIdeas;
  final SyncQueueRepository _queue;

  Future<RestoreSummary> restore(
    RestoreArchive archive, {
    required bool mine,
    bool live = false,
    DateTime? now,
  }) => _db.transaction(() async {
    final currentUserId = await SyncAccount(_db).userId() ?? localProfileId;
    final run = _Run(
      archive,
      currentUserId: currentUserId,
      mine: mine,
      serverOwnsOthers: live && await _isSameSpace(archive, currentUserId),
      now: (now ?? DateTime.now()).toUtc(),
    );
    for (final entry in archive.entries) {
      if (run.isOwn(entry.authorId)) await _restoreEntry(run, entry);
    }
    for (final perspective in archive.perspectives) {
      if (run.isOwn(perspective.authorId)) {
        await _restorePerspective(run, perspective);
      }
    }
    final queued = {for (final op in await _queue.pending()) op.id};
    for (final entry in archive.entries) {
      if (!run.isOwn(entry.authorId)) await _restoreEntry(run, entry);
    }
    for (final perspective in archive.perspectives) {
      if (!run.isOwn(perspective.authorId)) {
        await _restorePerspective(run, perspective);
      }
    }
    await _restoreCovers(run, own: false);
    for (final op in await _queue.pending()) {
      if (!queued.contains(op.id)) await _queue.acknowledge(op.id);
    }
    await _markLocal(run);
    await _restoreCovers(run, own: true);
    await _restoreResponses(run);
    await _restoreDateIdeas(run);
    for (final id in archive.openedCapsules) {
      await _entries.markCapsuleOpened(id, now: run.now);
    }
    if (mine) {
      await _restoreUnattached(run);
      await _restoreDayDetails(run);
      await _restoreCoupleAndProfile(run);
    }
    return (
      added: run.added,
      skipped: run.skipped,
      missingPhotos: run.missingPhotos,
    );
  });

  Future<bool> _isSameSpace(RestoreArchive archive, String userId) async {
    final members = {
      archive.exportedBy,
      for (final profile in archive.profiles) profile.id,
    };
    return (await _profiles.all()).any(
      (profile) =>
          profile.id != localProfileId &&
          profile.id != userId &&
          members.contains(profile.id),
    );
  }

  Future<void> _restoreEntry(_Run run, MemoryEntry source) async {
    final own = run.isOwn(source.authorId);
    final deletedAt = source.deletedAt;
    if (run.leftToServer(source.authorId) ||
        (deletedAt != null &&
            (!own || !deletedAt.isAfter(run.now.subtract(trashRetention))))) {
      run.skipped++;
      return;
    }
    final row = await (_db.select(
      _db.memoryEntries,
    )..where((t) => t.id.equals(source.id))).getSingleOrNull();
    final milestone = await (_db.select(
      _db.milestones,
    )..where((t) => t.id.equals(source.id))).getSingleOrNull();
    if (row != null || milestone != null) {
      if (!await _isReplaceableDemo(row, source)) {
        run.skipped++;
        return;
      }
      await _entries.removeRows(source.id);
    }
    if (source.authorId.isEmpty && source.kind == EntryKind.milestone) {
      await _insertMilestone(run, source);
      run.added++;
      return;
    }
    final photos = <String>[];
    for (final photo in source.photos) {
      final restored = await _restorePhoto(run, source, photo, own);
      if (restored == null) {
        run.missingPhotos++;
      } else {
        photos.add(restored);
        run.photos[photo] = (ref: restored, day: source.day, own: own);
      }
    }
    await _entries.save(
      MemoryEntry(
        id: source.id,
        day: source.day,
        authorId: run.authorOf(source.authorId),
        kind: source.kind,
        visibility: source.visibility,
        body: source.body,
        bodyKey: source.bodyKey,
        title: source.title,
        titleKey: source.titleKey,
        revealDate: source.revealDate,
        capsuleVisibleToPartner: source.capsuleVisibleToPartner,
        recurrence: source.recurrence,
        photos: photos,
        photoUrls: source.photoUrls.where(run.knownUrls.contains).toList(),
        createdAt: source.createdAt,
        deletedAt: deletedAt,
      ),
      now: run.now,
      attachTrashedMedia: true,
    );
    if (!own) run.localOnly.add(source.id);
    run.added++;
  }

  Future<bool> _isReplaceableDemo(
    MemoryEntryRow? row,
    MemoryEntry source,
  ) async {
    final seed = _seed.entries.where((e) => e.id == source.id).firstOrNull;
    if (seed == null ||
        row == null ||
        row.wasPushed ||
        await _responses.hasResponses(source.id)) {
      return false;
    }
    final stored = (await _entries.byIds([source.id])).single;
    return _sameContent(stored, seed) && !_sameContent(source, seed);
  }

  bool _sameContent(MemoryEntry a, MemoryEntry b) {
    String content(MemoryEntry entry) =>
        jsonEncode(entry.toJson()..remove('createdAt'));
    return content(a) == content(b);
  }

  bool _isDemo(PerspectiveRow row, String day) => _seed.perspectives.any(
    (seed) =>
        seed.day == day &&
        seed.authorId == row.authorId &&
        seed.body == row.body &&
        seed.bodyKey == row.bodyKey &&
        seed.ready == row.ready &&
        seed.revealedEarly == row.revealedEarly,
  );

  Future<void> _insertMilestone(_Run run, MemoryEntry entry) => _db
      .into(_db.milestones)
      .insert(
        MilestonesCompanion.insert(
          id: entry.id,
          createdAt: entry.createdAt.toUtc(),
          updatedAt: run.now,
          coupleId: localCoupleId,
          title: entry.title,
          localDate: entry.day,
          recurrence: Value(entry.recurrence),
        ),
      );

  Future<String?> _restorePhoto(
    _Run run,
    MemoryEntry entry,
    String photo,
    bool own,
  ) async {
    final id = mediaIdOf(photo);
    if (id == null) {
      return run.archive.inlinePhoto(photo) == null ? null : photo;
    }
    final bytes = run.archive.photo('media/${entry.day}/${entry.id}-$id');
    if (bytes == null) return null;
    final taken = await _hasMedia(id);
    final restoredId = taken ? _uuid.v4() : id;
    await _insertMedia(
      run,
      restoredId,
      bytes,
      description: run.archive.descriptions[photo],
      ownerId: own ? null : localPartnerProfileId,
      syncState: SyncStates.local,
    );
    if (!own) run.localOnly.add(restoredId);
    return mediaRef(restoredId);
  }

  Future<bool> _hasMedia(String id) async =>
      await (_db.select(
        _db.mediaAttachments,
      )..where((t) => t.id.equals(id))).getSingleOrNull() !=
      null;

  Future<void> _insertMedia(
    _Run run,
    String id,
    Uint8List bytes, {
    required String syncState,
    String? description,
    String? ownerId,
  }) async {
    await _db
        .into(_db.mediaAttachments)
        .insert(
          MediaAttachmentsCompanion.insert(
            id: id,
            createdAt: run.now,
            updatedAt: run.now,
            syncState: Value(syncState),
            coupleId: localCoupleId,
            ownerId: Value(ownerId),
            checksum: Value(sha256.convert(bytes).toString()),
            description: Value(description ?? ''),
          ),
        );
    await _db
        .into(_db.mediaBlobs)
        .insert(
          MediaBlobsCompanion.insert(
            mediaId: id,
            variant: MediaVariant.original.name,
            bytes: bytes,
            byteSize: bytes.length,
            lastUsedAt: run.now,
          ),
        );
  }

  Future<void> _restorePerspective(_Run run, Perspective source) async {
    if (run.leftToServer(source.authorId)) {
      run.skipped++;
      return;
    }
    final own = run.isOwn(source.authorId);
    final dayId = await _days.ensureDay(source.day, now: run.now);
    final rows = await (_db.select(
      _db.perspectives,
    )..where((t) => t.dayId.equals(dayId))).get();
    final existing = rows
        .where(
          (row) =>
              (row.authorId == localProfileId ||
                  row.authorId == run.currentUserId) ==
              own,
        )
        .firstOrNull;
    if (existing != null && !_isDemo(existing, source.day)) {
      run.skipped++;
      return;
    }
    final authorId = existing?.authorId ?? run.authorOf(source.authorId);
    await _entries.savePerspective(
      Perspective(
        day: source.day,
        authorId: authorId,
        body: source.body,
        bodyKey: source.bodyKey,
        ready: source.ready,
        revealedEarly: source.revealedEarly,
      ),
      now: run.now,
    );
    if (!own) {
      final saved =
          await (_db.select(_db.perspectives)..where(
                (t) => t.dayId.equals(dayId) & t.authorId.equals(authorId),
              ))
              .getSingle();
      run.localOnly.add(saved.id);
    }
    run.added++;
  }

  Future<void> _markLocal(_Run run) async {
    const local = Value(SyncStates.local);
    await (_db.update(_db.memoryEntries)
          ..where((t) => t.id.isIn(run.localOnly)))
        .write(const MemoryEntriesCompanion(syncState: local));
    await (_db.update(_db.milestones)..where((t) => t.id.isIn(run.localOnly)))
        .write(const MilestonesCompanion(syncState: local));
    await (_db.update(_db.perspectives)..where((t) => t.id.isIn(run.localOnly)))
        .write(const PerspectivesCompanion(syncState: local));
    await (_db.update(_db.mediaAttachments)
          ..where((t) => t.id.isIn(run.localOnly)))
        .write(const MediaAttachmentsCompanion(syncState: local));
  }

  Future<void> _restoreResponses(_Run run) async {
    final entryIds = {
      for (final row in await _db.select(_db.memoryEntries).get()) row.id,
    };
    bool wanted(String entryId, String authorId) =>
        entryIds.contains(entryId) && !run.leftToServer(authorId);

    final present = {for (final c in await _responses.comments()) c.id};
    for (final comment in run.archive.comments) {
      if (!wanted(comment.entryId, comment.authorId) ||
          present.contains(comment.id)) {
        continue;
      }
      await _responses.saveComment(
        comment.copyWith(authorId: run.authorOf(comment.authorId)),
        now: run.now,
        queue: run.isOwn(comment.authorId),
      );
    }
    final hearts = {
      for (final r in await _responses.reactions())
        (r.entryId, run.isOwn(r.authorId)),
    };
    for (final reaction in run.archive.reactions) {
      final own = run.isOwn(reaction.authorId);
      if (!wanted(reaction.entryId, reaction.authorId) ||
          !hearts.add((reaction.entryId, own))) {
        continue;
      }
      await _responses.setReaction(
        reaction.entryId,
        run.authorOf(reaction.authorId),
        reacted: true,
        now: run.now,
        queue: own,
      );
    }
  }

  Future<void> _restoreDateIdeas(_Run run) async {
    final present = {for (final idea in await _dateIdeas.all()) idea.id};
    for (final idea in run.archive.dateIdeas) {
      if (run.leftToServer('') || !present.add(idea.id)) {
        run.skipped++;
        continue;
      }
      await _dateIdeas.save(idea, now: run.now, queue: run.isOwn(''));
      run.added++;
    }
  }

  Future<void> _restoreCovers(_Run run, {required bool own}) async {
    for (final MapEntry(key: day, value: cover) in run.archive.covers.entries) {
      final photo = run.photos[cover];
      if (photo == null || photo.day != day || photo.own != own) continue;
      final page =
          await (_db.select(_db.dayPages)
                ..where((t) => t.localDate.equals(localDateText(day))))
              .getSingleOrNull();
      if (page?.coverMediaId != null) continue;
      await _days.setCover(day, photo.ref, now: run.now);
    }
  }

  Future<void> _restoreDayDetails(_Run run) async {
    for (final MapEntry(key: field, value: values)
        in run.archive.details.entries) {
      final present = await _days.details(field);
      for (final MapEntry(key: day, :value) in values.entries) {
        if (present.containsKey(localDateText(day))) continue;
        await _days.setDetail(day, field, value, now: DateTime.parse(day));
      }
    }
  }

  Future<void> _restoreUnattached(_Run run) async {
    for (final (:id, :path) in run.archive.unattached) {
      if (await _hasMedia(id)) continue;
      final bytes = run.archive.photo(path);
      if (bytes == null) continue;
      await _insertMedia(
        run,
        id,
        bytes,
        description: run.archive.descriptions[mediaRef(id)],
        syncState: SyncStates.detached,
      );
    }
  }

  Future<void> _restoreCoupleAndProfile(_Run run) async {
    final archive = run.archive;
    final date = archive.anniversaryDate;
    if (date != null && await _couple.anniversaryDate() == null) {
      await _couple.saveAnniversaryDate(date, now: run.now);
    }
    final timezone = archive.timezone;
    final currentTimezone = await _couple.timezone();
    if (coupleLocation(timezone) != null &&
        timezone != currentTimezone &&
        (currentTimezone == null || currentTimezone == 'UTC')) {
      await _couple.saveDetails(timezone: timezone, now: run.now);
    }
    final exported = archive.profiles
        .where((p) => run.isOwn(p.id) && p.displayName.isNotEmpty)
        .firstOrNull;
    if (exported == null) return;
    final current = (await _profiles.all())
        .where((p) => p.id == localProfileId)
        .firstOrNull;
    if (current != null && current.displayName.isNotEmpty) return;
    final avatar = exported.avatar;
    await _profiles.save(
      Profile(
        id: localProfileId,
        displayName: exported.displayName,
        avatar:
            current?.avatar ??
            (avatar != null && archive.inlinePhoto(avatar) != null
                ? avatar
                : null),
        locale: current?.locale ?? exported.locale,
      ),
      now: run.now,
    );
  }
}

class _Run {
  _Run(
    this.archive, {
    required this.currentUserId,
    required this.mine,
    required this.serverOwnsOthers,
    required this.now,
  });

  final RestoreArchive archive;
  final String currentUserId;
  final bool mine;
  final bool serverOwnsOthers;
  final DateTime now;

  final knownUrls = {for (final entry in _seed.entries) ...entry.photoUrls};
  final photos = <String, ({String ref, String day, bool own})>{};
  final localOnly = <String>{};
  var added = 0;
  var skipped = 0;
  var missingPhotos = 0;

  bool isOwn(String authorId) =>
      (currentUserId != localProfileId && authorId == currentUserId) ||
      (mine &&
          (authorId.isEmpty ||
              authorId == localProfileId ||
              authorId == archive.exportedBy));

  bool leftToServer(String authorId) =>
      serverOwnsOthers && (authorId.isEmpty || !isOwn(authorId));

  String authorOf(String authorId) =>
      isOwn(authorId) ? localProfileId : localPartnerProfileId;
}
