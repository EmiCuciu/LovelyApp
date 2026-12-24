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
  const EntryPurge(super.id);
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
  const MilestonePurge(super.id);
}

class CoupleUpsert extends PushMutation {
  const CoupleUpsert(super.id, {required this.anniversaryDate});

  final String? anniversaryDate;
}

/// The server side of the outbox. Every mutation is safe to send again, and
/// every method throws an `AppException` on failure.
abstract class SyncRemote {
  Stream<void> get sessionChanges;

  Future<SyncSession?> session();

  Future<void> push(PushMutation mutation, SyncSession session);
}
