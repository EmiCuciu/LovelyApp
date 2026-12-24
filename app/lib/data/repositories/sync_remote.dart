import '../models.dart';

class SyncSession {
  const SyncSession({required this.userId, required this.coupleId});

  final String userId;
  final String coupleId;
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
  });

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
  const EntryPurge(super.id, {this.onlyExpired = false});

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
  });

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
  });

  final String displayName;
  final String locale;
}

class MilestoneUpsert extends PushMutation {
  const MilestoneUpsert(
    super.id, {
    required this.title,
    required this.localDate,
    required this.recurrence,
    required this.createdAt,
    required this.deletedAt,
  });

  final String title;
  final String localDate;
  final String recurrence;
  final DateTime createdAt;
  final DateTime? deletedAt;
}

class MilestonePurge extends PushMutation {
  const MilestonePurge(super.id, {this.onlyExpired = false});

  final bool onlyExpired;
}

class CoupleUpsert extends PushMutation {
  const CoupleUpsert(super.id, {required this.anniversaryDate});

  final String? anniversaryDate;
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
  });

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
  });

  final String id;
  final String title;
  final String localDate;
  final String recurrence;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? purgedAt;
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

  Future<SyncSession?> session();

  Future<void> push(PushMutation mutation, SyncSession session);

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

  Future<List<Profile>> profiles();

  Future<RemoteCouple?> couple(SyncSession session);
}
