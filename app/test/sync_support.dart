import 'dart:async';
import 'dart:typed_data';

import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/connectivity_monitor.dart';
import 'package:lovely_app/data/sync/sync_account.dart';

const testUserId = '11111111-1111-4111-8111-111111111111';
const testCoupleId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

Future<void> confirmPairing(AppDatabase db) => SyncAccount(
  db,
).confirm(const SyncSession(userId: testUserId, coupleId: testCoupleId));

class FakeRemote implements SyncRemote {
  SyncSession? currentSession = const SyncSession(
    userId: testUserId,
    coupleId: testCoupleId,
  );
  final sessions = StreamController<void>.broadcast();
  final attempts = <PushMutation>[];
  final server = <String, PushMutation>{};
  void Function()? onSession;
  Future<void> Function(PushMutation mutation)? before;
  Future<void> Function(PushMutation mutation)? after;
  int active = 0;
  int maxActive = 0;
  final rows = <String, RemoteEntry>{};
  final hidden = <String>{};
  final realtime = StreamController<void>.broadcast();
  List<Profile> remoteProfiles = const [];
  final remoteMilestones = <String, RemoteMilestone>{};
  RemoteCouple? remoteCouple;
  Object? pullFailure;
  List<RemoteEntry>? stuckPage;
  final remoteMedia = <String, RemoteMedia>{};
  final objects = <String, Uint8List>{};
  final downloads = <String>[];
  final remoteCovers = <String, RemoteDayCover>{};
  final cursors = <RemoteCursor?>[];
  final remoteDetails = <String, RemoteDayDetail>{};
  final remoteComments = <String, RemoteComment>{};
  final remoteReactions = <String, RemoteReaction>{};
  final remoteDateIdeas = <String, DateIdea>{};

  void _storeResponse(PushMutation mutation, SyncSession session) {
    switch (mutation) {
      case DateIdeaUpsert(isEdit: true)
          when !remoteDateIdeas.containsKey(mutation.id):
        return;
      case DateIdeaUpsert():
        remoteDateIdeas[mutation.id] = DateIdea(
          id: mutation.id,
          title: mutation.title,
          details: mutation.details,
          status: mutation.status,
          plannedDate: mutation.plannedDate,
          createdAt: mutation.createdAt,
        );
      case DateIdeaDelete():
        remoteDateIdeas.remove(mutation.id);
      case CommentUpsert(isEdit: true)
          when !remoteComments.containsKey(mutation.id):
        return;
      case CommentUpsert():
        remoteComments[mutation.id] = RemoteComment(
          id: mutation.id,
          entryId: mutation.entryId,
          authorId: session.userId,
          body: mutation.body,
          createdAt: mutation.createdAt,
        );
      case CommentDelete():
        remoteComments.remove(mutation.id);
      case ReactionSet():
        final id = '${mutation.id}/${session.userId}';
        if (!mutation.reacted) {
          remoteReactions.remove(id);
          return;
        }
        remoteReactions[id] = RemoteReaction(
          id: id,
          entryId: mutation.id,
          authorId: session.userId,
          createdAt: DateTime.utc(2026, 12, 20),
        );
      default:
    }
  }

  void _storeCover(PushMutation mutation) {
    if (mutation is! DayCoverUpsert) return;
    remoteCovers[mutation.id] = RemoteDayCover(
      id: mutation.id,
      localDate: mutation.id,
      mediaId: mutation.mediaId,
    );
  }

  void _storeMedia(PushMutation mutation, SyncSession session) {
    if (mutation is MediaDelete) {
      remoteMedia.remove(mutation.id);
    }
    if (mutation is! MediaUpsert) return;
    final display = mediaObjectPath(session, mutation.id, MediaVariant.display);
    final thumb = mediaObjectPath(session, mutation.id, MediaVariant.thumb);
    for (final MapEntry(:key, :value)
        in (mutation.files ?? const <MediaVariant, Uint8List>{}).entries) {
      objects[mediaObjectPath(session, mutation.id, key)] = value;
    }
    remoteMedia[mutation.id] = RemoteMedia(
      id: mutation.id,
      entryId: mutation.entryId,
      ownerId: session.userId,
      storagePath: display,
      thumbPath: thumb,
      width: mutation.width,
      height: mutation.height,
      checksum: mutation.checksum,
      takenAt: mutation.takenAt,
      createdAt: mutation.createdAt,
      description: mutation.description,
      position: mutation.position,
      byteSize: mutation.byteSize,
    );
  }

  Iterable<RemoteEntry> get _visible =>
      rows.values.where((row) => !hidden.contains(row.id)).toList()
        ..sort((a, b) {
          final time = a.updatedAt.compareTo(b.updatedAt);
          return time != 0 ? time : a.id.compareTo(b.id);
        });

  @override
  Stream<void> changes(SyncSession session) => realtime.stream;

  @override
  Future<List<RemoteEntry>> entriesSince(
    SyncSession session,
    RemoteCursor? after,
    int limit,
  ) async {
    if (pullFailure case final error?) throw error;
    cursors.add(after);
    if (stuckPage case final page?) return page;
    return _visible
        .where(
          (row) =>
              after == null ||
              row.updatedAt.isAfter(DateTime.parse(after.updatedAt)) ||
              (row.updatedAt == DateTime.parse(after.updatedAt) &&
                  row.id.compareTo(after.id) > 0),
        )
        .take(limit)
        .toList();
  }

  @override
  Future<List<RemoteEntry>> entriesByIds(
    SyncSession session,
    List<String> ids,
  ) async => _visible.where((row) => ids.contains(row.id)).toList();

  @override
  Future<List<RemoteEntryRef>> visibleEntries(
    SyncSession session,
    String? afterId,
    int limit,
  ) async {
    final live =
        _visible
            .where(
              (row) =>
                  row.purgedAt == null &&
                  (afterId == null || row.id.compareTo(afterId) > 0),
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    return [
      for (final row in live.take(limit))
        RemoteEntryRef(
          row.id,
          authorId: row.authorId,
          deletedAt: row.deletedAt,
        ),
    ];
  }

  @override
  Future<List<RemoteMilestone>> milestones(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteMilestones.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<List<RemoteMedia>> media(
    SyncSession session,
    String? afterId,
    int limit,
  ) async => (remoteMedia.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
      .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
      .take(limit)
      .toList();

  @override
  Future<List<DateIdea>> dateIdeas(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteDateIdeas.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<List<RemoteComment>> comments(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteComments.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<List<RemoteReaction>> reactions(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteReactions.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<List<RemoteDayCover>> dayCovers(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteCovers.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<List<RemoteDayDetail>> dayDetails(
    SyncSession session,
    String? afterId,
    int limit,
  ) async =>
      (remoteDetails.values.toList()..sort((a, b) => a.id.compareTo(b.id)))
          .where((row) => afterId == null || row.id.compareTo(afterId) > 0)
          .take(limit)
          .toList();

  @override
  Future<Uint8List> download(String path) async {
    downloads.add(path);
    return objects[path]!;
  }

  @override
  Future<List<Profile>> profiles() async => remoteProfiles;

  @override
  Future<RemoteCouple?> couple(SyncSession session) async => remoteCouple;

  @override
  Stream<void> get sessionChanges => sessions.stream;

  bool signedInWithoutSpace = false;

  @override
  bool get signedIn => currentSession != null || signedInWithoutSpace;

  @override
  Future<SyncSession?> session() async {
    onSession?.call();
    return currentSession;
  }

  @override
  Future<PushRevisions> push(PushMutation mutation, SyncSession session) async {
    attempts.add(mutation);
    active++;
    if (active > maxActive) maxActive = active;
    try {
      await before?.call(mutation);
      server[mutation.id] = mutation;
      _storeMedia(mutation, session);
      _storeCover(mutation);
      _storeResponse(mutation, session);
      await after?.call(mutation);
    } finally {
      active--;
    }
    return const PushRevisions();
  }
}

class FakeConnectivity implements ConnectivityMonitor {
  bool online = true;
  bool unmetered = true;
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get changes => controller.stream;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<bool> isUnmetered() async => unmetered;

  void set(bool value) {
    online = value;
    controller.add(value);
  }
}

Future<void> eventually(FutureOr<bool> Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!await condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('condition was never met');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
