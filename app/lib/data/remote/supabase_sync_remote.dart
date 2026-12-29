import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/app_error.dart';
import '../local/converters.dart';
import '../models.dart';
import '../repositories/sync_remote.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

const _entryColumns =
    'id, author_id, kind, visibility, sealed_state, reveal_date, revealed_at, '
    'created_at, updated_at, deleted_at, purged_at, day_pages(local_date), '
    'entry_bodies(body, title, recurrence, is_milestone, revision)';

/// [SyncRemote] over the push and purge RPCs, the pulled tables and the
/// realtime channel.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(
    this._gateway, {
    this.signedUrlTtl = const Duration(minutes: 10),
  }) : assert(signedUrlTtl <= const Duration(hours: 1));

  final SupabaseGateway _gateway;
  final Duration signedUrlTtl;

  @override
  Stream<void> get sessionChanges => _gateway.sessionChanges;

  @override
  Future<SyncSession?> session() => guardSupabase(() async {
    final userId = _gateway.currentUserId;
    if (userId == null) return null;
    final coupleId = await _gateway.activeCoupleId(userId);
    if (coupleId == null) return null;
    return SyncSession(
      userId: userId,
      coupleId: coupleId,
      pairing: await _gateway.pairing(userId, coupleId),
      joinedAt: await _gateway.joinedAt(userId, coupleId),
    );
  });

  @override
  bool get signedIn => _gateway.currentUserId != null;

  @override
  Future<PushRevisions> push(
    PushMutation mutation,
    SyncSession session,
  ) => guardSupabase(() async {
    var revisions = const PushRevisions();
    switch (mutation) {
      case EntryUpsert():
        final result = await _gateway.rpc(
          'push_entry_checked',
          params: {
            'p_base_revision': mutation.baseRevision,
            'p_base_title_revision': mutation.baseTitleRevision,
            'p_id': mutation.id,
            'p_couple_id': session.coupleId,
            'p_local_date': mutation.localDate,
            'p_kind': const EntryKindConverter().toSql(mutation.kind),
            'p_visibility': const VisibilityConverter().toSql(
              mutation.visibility,
            ),
            'p_reveal_date': mutation.revealDate,
            'p_created_at': mutation.createdAt.toIso8601String(),
            'p_deleted_at': mutation.deletedAt?.toIso8601String(),
            'p_body': mutation.body,
            'p_title': mutation.title,
            'p_recurrence': mutation.recurrence,
            'p_is_milestone': mutation.isMilestone,
          },
        );
        final map = result as Map<String, dynamic>?;
        revisions = PushRevisions(
          text: map?['text'] as int?,
          title: map?['title'] as int?,
        );
      case EntryPurge():
        await _gateway.rpc(
          mutation.onlyExpired ? 'purge_expired_entry' : 'purge_entry_checked',
          params: {
            'p_id': mutation.id,
            if (!mutation.onlyExpired) 'p_base_revision': mutation.baseRevision,
          },
        );
      case PerspectiveUpsert():
        final revision = await _gateway.rpc(
          'push_perspective_checked',
          params: {
            'p_base_revision': mutation.baseRevision,
            'p_id': mutation.id,
            'p_couple_id': session.coupleId,
            'p_local_date': mutation.localDate,
            'p_created_at': mutation.createdAt.toIso8601String(),
            'p_body': mutation.body,
            'p_ready': mutation.ready,
            'p_reveal_early': mutation.revealedEarly,
          },
        );
        revisions = PushRevisions(text: revision as int?);
        if (mutation.ready || mutation.revealedEarly) {
          unawaited(_notifyPartner());
        }
      case MilestoneUpsert():
        final revision = await _gateway.rpc(
          'push_milestone_checked',
          params: {
            'p_base_revision': mutation.baseRevision,
            'p_id': mutation.id,
            'p_couple_id': session.coupleId,
            'p_title': mutation.title,
            'p_local_date': mutation.localDate,
            'p_recurrence': mutation.recurrence,
            'p_created_at': mutation.createdAt.toIso8601String(),
            'p_deleted_at': mutation.deletedAt?.toIso8601String(),
          },
        );
        revisions = PushRevisions(title: revision as int?);
      case MilestonePurge():
        await _gateway.rpc(
          mutation.onlyExpired
              ? 'purge_expired_milestone'
              : 'purge_milestone_checked',
          params: {
            'p_id': mutation.id,
            if (!mutation.onlyExpired) 'p_base_revision': mutation.baseRevision,
          },
        );
      case DayCoverUpsert():
        final dayId = await _gateway.rpc(
          'ensure_day_page',
          params: {
            'p_couple_id': session.coupleId,
            'p_local_date': mutation.id,
          },
        );
        await _gateway.updateDayCover(dayId! as String, mutation.mediaId);
      case DayDetailUpsert():
        await _gateway.rpc(
          'set_day_detail',
          params: {
            'p_couple_id': session.coupleId,
            'p_local_date': mutation.id,
            'p_field': mutation.field.name,
            'p_value': mutation.value,
            'p_edited_at': mutation.editedAt.toUtc().toIso8601String(),
          },
        );
      case CoupleUpsert():
        await _gateway.updateCouple(mutation.id, {
          'anniversary_date': mutation.anniversaryDate,
          'name': ?mutation.name,
          'timezone': ?mutation.timezone,
        });
      case DateIdeaUpsert():
        final fields = {
          'p_id': mutation.id,
          'p_title': mutation.title,
          'p_details': mutation.details,
          'p_status': mutation.status.name,
          'p_planned_date': mutation.plannedDate,
        };
        await _gateway.rpc(
          mutation.isEdit ? 'edit_date_idea' : 'push_date_idea',
          params: mutation.isEdit
              ? fields
              : {
                  ...fields,
                  'p_couple_id': session.coupleId,
                  'p_created_at': mutation.createdAt.toIso8601String(),
                },
        );
      case DateIdeaDelete():
        await _gateway.rpc('delete_date_idea', params: {'p_id': mutation.id});
      case CommentUpsert(isEdit: true):
        await _gateway.rpc(
          'edit_comment',
          params: {'p_id': mutation.id, 'p_body': mutation.body},
        );
      case CommentUpsert():
        await _gateway.rpc(
          'push_comment',
          params: {
            'p_id': mutation.id,
            'p_entry_id': mutation.entryId,
            'p_body': mutation.body,
            'p_created_at': mutation.createdAt.toIso8601String(),
          },
        );
      case CommentDelete():
        await _gateway.rpc('delete_comment', params: {'p_id': mutation.id});
      case ReactionSet():
        await _gateway.rpc(
          'set_reaction',
          params: {'p_entry_id': mutation.id, 'p_reacted': mutation.reacted},
        );
      case MediaUpsert():
        await _pushMedia(mutation, session);
      case MediaDelete():
        await _deleteMedia(mutation, session);
      case ProfileUpsert():
        await _gateway.updateProfile(mutation.id, {
          if (mutation.displayName.isNotEmpty)
            'display_name': mutation.displayName,
          'locale': mutation.locale,
          'avatar_path': ?mutation.avatar,
        });
    }
    return revisions;
  });

  Future<void> _pushMedia(MediaUpsert media, SyncSession session) async {
    for (final MapEntry(key: variant, value: bytes)
        in (media.files ?? const <MediaVariant, Uint8List>{}).entries) {
      final path = mediaObjectPath(session, media.id, variant);
      await _gateway.uploadObject(path, bytes);
      if (await _gateway.objectSize(path) != bytes.length) {
        await _gateway.removeObjects([path]);
        throw const AppException(AppErrorCode.unknown);
      }
    }
    await _gateway.upsertMedia({
      'id': media.id,
      'couple_id': session.coupleId,
      'entry_id': media.entryId,
      'owner_id': session.userId,
      'storage_path': mediaObjectPath(session, media.id, MediaVariant.display),
      'thumb_path': mediaObjectPath(session, media.id, MediaVariant.thumb),
      'width': media.width,
      'height': media.height,
      'checksum': media.checksum,
      'taken_at': media.takenAt?.toIso8601String(),
      'created_at': media.createdAt.toIso8601String(),
      'description': media.description,
      'position': media.position,
      'byte_size': media.byteSize,
    });
  }

  Future<void> _deleteMedia(MediaDelete media, SyncSession session) async {
    final entryId = media.expiredEntryId;
    if (entryId != null && !await _gateway.isEntryPurged(entryId)) return;
    await _gateway.removeObjects([
      mediaObjectPath(session, media.id, MediaVariant.display),
      mediaObjectPath(session, media.id, MediaVariant.thumb),
    ]);
    await _gateway.deleteMediaRow(media.id);
  }

  @override
  Future<List<RemoteMedia>> media(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.mediaRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        RemoteMedia(
          id: row['id'] as String,
          entryId: row['entry_id'] as String?,
          ownerId: row['owner_id'] as String,
          storagePath: row['storage_path'] as String,
          thumbPath: row['thumb_path'] as String?,
          width: row['width'] as int?,
          height: row['height'] as int?,
          checksum: row['checksum'] as String?,
          takenAt: _instant(row['taken_at']),
          createdAt: _instant(row['created_at'])!,
          deletedAt: _instant(row['deleted_at']),
          description: row['description'] as String,
          position: row['position'] as int,
          byteSize: row['byte_size'] as int,
        ),
    ];
  });

  @override
  Future<List<DateIdea>> dateIdeas(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.dateIdeaRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        DateIdea(
          id: row['id'] as String,
          title: row['title'] as String,
          details: row['details'] as String,
          status: DateIdeaStatus.values.byName(row['status'] as String),
          plannedDate: row['planned_date'] as String?,
          createdAt: _instant(row['created_at'])!,
        ),
    ];
  });

  @override
  Future<List<RemoteComment>> comments(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.commentRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        RemoteComment(
          id: row['id'] as String,
          entryId: row['entry_id'] as String,
          authorId: row['author_id'] as String,
          body: row['body'] as String,
          createdAt: _instant(row['created_at'])!,
        ),
    ];
  });

  @override
  Future<List<RemoteReaction>> reactions(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.reactionRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        RemoteReaction(
          id: row['id'] as String,
          entryId: row['entry_id'] as String,
          authorId: row['author_id'] as String,
          createdAt: _instant(row['created_at'])!,
        ),
    ];
  });

  @override
  Future<List<RemoteDayCover>> dayCovers(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.dayCoverRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        RemoteDayCover(
          id: row['id'] as String,
          localDate: row['local_date'] as String,
          mediaId: row['cover_media_id'] as String,
        ),
    ];
  });

  @override
  Future<List<RemoteDayDetail>> dayDetails(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.rpc(
      'day_details',
      params: {
        'p_couple_id': session.coupleId,
        'p_after': afterId,
        'p_limit': limit,
      },
    );
    return [
      for (final row in (rows! as List).cast<Map<String, dynamic>>())
        RemoteDayDetail(
          id: row['id'] as String,
          localDate: row['local_date'] as String,
          mood: row['mood'] as String?,
          location: row['location_label'] as String?,
          hasMood: row['mood_at'] != null,
          hasLocation: row['location_at'] != null,
        ),
    ];
  });

  @override
  Future<Uint8List> download(String path) =>
      guardSupabase(() => _gateway.downloadObject(path, signedUrlTtl));

  @override
  Stream<void> changes(SyncSession session) =>
      _gateway.coupleChanges(session.coupleId);

  @override
  Future<List<RemoteEntry>> entriesSince(
    SyncSession session,
    RemoteCursor? after,
    int limit,
  ) => guardSupabase(() async {
    final since = after?.updatedAt;
    final rows = await _gateway.entryRows(
      session.coupleId,
      columns: _entryColumns,
      orderBy: const ['updated_at', 'id'],
      limit: limit,
      anyOf: after == null
          ? null
          : 'updated_at.gt."$since",'
                'and(updated_at.eq."$since",id.gt.${after.id})',
    );
    return rows.map(_entry).toList();
  });

  @override
  Future<List<RemoteEntry>> entriesByIds(
    SyncSession session,
    List<String> ids,
  ) => guardSupabase(() async {
    final rows = await _gateway.entryRows(
      session.coupleId,
      columns: _entryColumns,
      orderBy: const ['updated_at', 'id'],
      ids: ids,
    );
    return rows.map(_entry).toList();
  });

  @override
  Future<List<RemoteEntryRef>> visibleEntries(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.entryRows(
      session.coupleId,
      columns: 'id, author_id, deleted_at',
      orderBy: const ['id'],
      limit: limit,
      anyOf: afterId == null ? null : 'id.gt.$afterId',
      withoutPurged: true,
    );
    return [
      for (final row in rows)
        RemoteEntryRef(
          row['id'] as String,
          authorId: row['author_id'] as String,
          deletedAt: _instant(row['deleted_at']),
        ),
    ];
  });

  @override
  Future<List<RemoteMilestone>> milestones(
    SyncSession session,
    String? afterId,
    int limit,
  ) => guardSupabase(() async {
    final rows = await _gateway.milestoneRows(
      session.coupleId,
      afterId: afterId,
      limit: limit,
    );
    return [
      for (final row in rows)
        RemoteMilestone(
          id: row['id'] as String,
          title: row['title'] as String,
          localDate: row['local_date'] as String,
          recurrence: row['recurrence'] as String,
          createdAt: _instant(row['created_at'])!,
          updatedAt: _instant(row['updated_at'])!,
          deletedAt: _instant(row['deleted_at']),
          purgedAt: _instant(row['purged_at']),
          revision: row['revision'] as int?,
        ),
    ];
  });

  @override
  Future<List<Profile>> profiles() => guardSupabase(() async {
    final rows = await _gateway.profileRows();
    return [
      for (final row in rows)
        Profile(
          id: row['id'] as String,
          displayName: row['display_name'] as String,
          locale: row['locale'] as String,
          avatar: row['avatar_path'] as String?,
          former: row['deleted_at'] != null,
        ),
    ];
  });

  @override
  Future<RemoteCouple?> couple(SyncSession session) => guardSupabase(() async {
    final row = await _gateway.coupleRow(session.coupleId);
    if (row == null) return null;
    return RemoteCouple(
      name: row['name'] as String?,
      anniversaryDate: row['anniversary_date'] as String?,
      timezone: row['timezone'] as String,
    );
  });

  RemoteEntry _entry(Map<String, dynamic> row) {
    final body = row['entry_bodies'] as Map<String, dynamic>?;
    return RemoteEntry(
      id: row['id'] as String,
      authorId: row['author_id'] as String,
      localDate:
          (row['day_pages'] as Map<String, dynamic>)['local_date'] as String,
      createdAt: _instant(row['created_at'])!,
      updatedAt: _instant(row['updated_at'])!,
      kind: row['kind'] as String,
      visibility: const VisibilityConverter().fromSql(
        row['visibility'] as String,
      ),
      sealedState: row['sealed_state'] as String?,
      revealDate: row['reveal_date'] as String?,
      revealedAt: _instant(row['revealed_at']),
      deletedAt: _instant(row['deleted_at']),
      purgedAt: _instant(row['purged_at']),
      body: body?['body'] as String?,
      title: body?['title'] as String? ?? '',
      recurrence: body?['recurrence'] as String? ?? 'none',
      isMilestone: body?['is_milestone'] as bool?,
      serverStamp: row['updated_at'] as String,
      revision: body?['revision'] as int?,
    );
  }

  DateTime? _instant(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();

  Future<void> _notifyPartner() async {
    try {
      await _gateway.invokeFunction('notify-partner', {});
    } catch (error) {
      debugPrint('Lovely: partner notification failed: ${error.runtimeType}');
    }
  }
}
