import 'dart:typed_data';

import '../models.dart';

class SyncSession {
  const SyncSession({
    required this.userId,
    required this.coupleId,
    this.pairing,
    this.joinedAt,
  });

  final String userId;
  final String coupleId;
  final String? pairing;
  final String? joinedAt;
}

class PushRevisions {
  const PushRevisions({this.text, this.title});

  final int? text;
  final int? title;
}

sealed class PushMutation {
  const PushMutation(this.id);

  final String id;
}

class EntryUpsert extends PushMutation {
  const EntryUpsert(
    super.id, {
    required this.localDate,
    required this.kind,
    required this.visibility,
    required this.revealDate,
    required this.createdAt,
    required this.deletedAt,
    required this.body,
    required this.title,
    required this.recurrence,
    required this.isMilestone,
    this.baseRevision = 0,
    this.baseTitleRevision = 0,
  });

  final int? baseRevision;
  final int? baseTitleRevision;
  final String localDate;
  final EntryKind kind;
  final Visibility visibility;
  final String? revealDate;
  final DateTime createdAt;
  final DateTime? deletedAt;
  final String body;
  final String title;
  final String recurrence;
  final bool isMilestone;
}

class EntryPurge extends PushMutation {
  const EntryPurge(super.id, {this.onlyExpired = false, this.baseRevision = 0});

  final int? baseRevision;

  final bool onlyExpired;
}

class PerspectiveUpsert extends PushMutation {
  const PerspectiveUpsert(
    super.id, {
    required this.localDate,
    required this.createdAt,
    required this.body,
    required this.ready,
    required this.revealedEarly,
    this.baseRevision = 0,
  });

  final int? baseRevision;

  final String localDate;
  final DateTime createdAt;
  final String body;
  final bool ready;
  final bool revealedEarly;
}

class ProfileUpsert extends PushMutation {
  const ProfileUpsert(
    super.id, {
    required this.displayName,
    required this.locale,
    this.avatar,
  });

  final String displayName;
  final String locale;
  final String? avatar;
}

class MilestoneUpsert extends PushMutation {
  const MilestoneUpsert(
    super.id, {
    required this.title,
    required this.localDate,
    required this.recurrence,
    required this.createdAt,
    required this.deletedAt,
    this.baseRevision = 0,
  });

  final int? baseRevision;
  final String title;
  final String localDate;
  final String recurrence;
  final DateTime createdAt;
  final DateTime? deletedAt;
}

class MilestonePurge extends PushMutation {
  const MilestonePurge(
    super.id, {
    this.onlyExpired = false,
    this.baseRevision = 0,
  });

  final int? baseRevision;

  final bool onlyExpired;
}

class DayCoverUpsert extends PushMutation {
  const DayCoverUpsert(super.id, {required this.mediaId});

  final String mediaId;
}

class DayDetailUpsert extends PushMutation {
  const DayDetailUpsert(
    super.id, {
    required this.field,
    required this.value,
    required this.editedAt,
  });

  final DayField field;
  final String? value;
  final DateTime editedAt;
}

class CoupleUpsert extends PushMutation {
  const CoupleUpsert(
    super.id, {
    required this.anniversaryDate,
    this.name,
    this.timezone,
  });

  final String? anniversaryDate;
  final String? name;
  final String? timezone;
}

class MediaUpsert extends PushMutation {
  const MediaUpsert(
    super.id, {
    required this.entryId,
    required this.position,
    required this.createdAt,
    this.width,
    this.height,
    this.checksum,
    this.takenAt,
    this.description = '',
    this.files,
    this.storedByteSize,
  });

  final int? storedByteSize;

  int get byteSize =>
      files?.values.fold<int>(0, (total, file) => total + file.length) ??
      storedByteSize ??
      0;

  final String entryId;
  final int position;
  final DateTime createdAt;
  final int? width;
  final int? height;
  final String? checksum;
  final DateTime? takenAt;
  final String description;
  final Map<MediaVariant, Uint8List>? files;
}

class MediaDelete extends PushMutation {
  const MediaDelete(super.id, {this.expiredEntryId});

  final String? expiredEntryId;
}

class CommentUpsert extends PushMutation {
  const CommentUpsert(
    super.id, {
    required this.entryId,
    required this.body,
    required this.createdAt,
    this.isEdit = false,
  });

  final bool isEdit;
  final String entryId;
  final String body;
  final DateTime createdAt;
}

class CommentDelete extends PushMutation {
  const CommentDelete(super.id);
}

class ReactionSet extends PushMutation {
  const ReactionSet(super.id, {required this.reacted});

  final bool reacted;
}

class DateIdeaUpsert extends PushMutation {
  const DateIdeaUpsert(
    super.id, {
    required this.title,
    required this.details,
    required this.status,
    required this.plannedDate,
    required this.createdAt,
    this.isEdit = false,
  });

  final String title;
  final String details;
  final DateIdeaStatus status;
  final String? plannedDate;
  final DateTime createdAt;
  final bool isEdit;
}

class DateIdeaDelete extends PushMutation {
  const DateIdeaDelete(super.id);
}

class RemoteComment {
  const RemoteComment({
    required this.id,
    required this.entryId,
    required this.authorId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String entryId;
  final String authorId;
  final String body;
  final DateTime createdAt;
}

class RemoteReaction {
  const RemoteReaction({
    required this.id,
    required this.entryId,
    required this.authorId,
    required this.createdAt,
  });

  final String id;
  final String entryId;
  final String authorId;
  final DateTime createdAt;
}

String mediaObjectPath(SyncSession session, String id, MediaVariant variant) =>
    '${session.coupleId}/${session.userId}/$id/${variant.name}.jpg';

class RemoteMedia {
  const RemoteMedia({
    required this.id,
    required this.entryId,
    required this.ownerId,
    required this.storagePath,
    required this.createdAt,
    this.thumbPath,
    this.width,
    this.height,
    this.checksum,
    this.takenAt,
    this.deletedAt,
    this.description = '',
    this.position = 0,
    this.byteSize,
  });

  final String id;
  final String? entryId;
  final String ownerId;
  final String storagePath;
  final String? thumbPath;
  final int? width;
  final int? height;
  final String? checksum;
  final DateTime? takenAt;
  final DateTime createdAt;
  final DateTime? deletedAt;
  final String description;
  final int position;
  final int? byteSize;
}

class RemoteCursor {
  const RemoteCursor(this.updatedAt, this.id);

  final String updatedAt;
  final String id;
}

class RemoteEntry {
  const RemoteEntry({
    required this.id,
    required this.authorId,
    required this.localDate,
    required this.createdAt,
    required this.updatedAt,
    this.kind = 'memory',
    this.visibility = Visibility.shared,
    this.sealedState,
    this.revealDate,
    this.revealedAt,
    this.deletedAt,
    this.purgedAt,
    this.body,
    this.title = '',
    this.recurrence = 'none',
    this.isMilestone = false,
    this.serverStamp,
    this.revision,
  });

  final int? revision;

  final String id;
  final String authorId;
  final String localDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String kind;
  final Visibility visibility;
  final String? sealedState;
  final String? revealDate;
  final DateTime? revealedAt;
  final DateTime? deletedAt;
  final DateTime? purgedAt;
  final String? body;
  final String title;
  final String recurrence;
  final bool? isMilestone;
  final String? serverStamp;

  RemoteEntry restrictedTo(Visibility visibility, String? revealDate) =>
      RemoteEntry(
        id: id,
        authorId: authorId,
        localDate: localDate,
        createdAt: createdAt,
        updatedAt: updatedAt,
        kind: kind,
        visibility: visibility,
        sealedState: sealedState,
        revealDate: revealDate,
        revealedAt: revealedAt,
        deletedAt: deletedAt,
        purgedAt: purgedAt,
        body: body,
        title: title,
        recurrence: recurrence,
        isMilestone: isMilestone,
        serverStamp: serverStamp,
        revision: revision,
      );

  String get stamp => serverStamp ?? updatedAt.toUtc().toIso8601String();
}

class RemoteEntryRef {
  const RemoteEntryRef(this.id, {required this.authorId, this.deletedAt});

  final String id;
  final String authorId;
  final DateTime? deletedAt;
}

class RemoteMilestone {
  const RemoteMilestone({
    required this.id,
    required this.title,
    required this.localDate,
    required this.createdAt,
    required this.updatedAt,
    this.recurrence = 'none',
    this.deletedAt,
    this.purgedAt,
    this.revision,
  });

  final int? revision;
  final String id;
  final String title;
  final String localDate;
  final String recurrence;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? purgedAt;
}

class RemoteDayCover {
  const RemoteDayCover({
    required this.id,
    required this.localDate,
    required this.mediaId,
  });

  final String id;
  final String localDate;
  final String mediaId;
}

class RemoteDayDetail {
  const RemoteDayDetail({
    required this.id,
    required this.localDate,
    this.mood,
    this.location,
    this.hasMood = false,
    this.hasLocation = false,
  });

  final String id;
  final String localDate;
  final String? mood;
  final String? location;
  final bool hasMood;
  final bool hasLocation;
}

class RemoteCouple {
  const RemoteCouple({this.name, this.anniversaryDate, required this.timezone});

  final String? name;
  final String? anniversaryDate;
  final String timezone;
}

/// The server side of synchronization. Every mutation is safe to send again, and
/// every method throws an `AppException` on failure.
abstract class SyncRemote {
  Stream<void> get sessionChanges;

  bool get signedIn;

  Future<SyncSession?> session();

  Future<PushRevisions> push(PushMutation mutation, SyncSession session);

  Stream<void> changes(SyncSession session);

  Future<List<RemoteEntry>> entriesSince(
    SyncSession session,
    RemoteCursor? after,
    int limit,
  );

  Future<List<RemoteEntry>> entriesByIds(SyncSession session, List<String> ids);

  Future<List<RemoteEntryRef>> visibleEntries(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteMilestone>> milestones(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteMedia>> media(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<DateIdea>> dateIdeas(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteComment>> comments(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteReaction>> reactions(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteDayCover>> dayCovers(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<List<RemoteDayDetail>> dayDetails(
    SyncSession session,
    String? afterId,
    int limit,
  );

  Future<Uint8List> download(String path);

  Future<List<Profile>> profiles();

  Future<RemoteCouple?> couple(SyncSession session);
}
