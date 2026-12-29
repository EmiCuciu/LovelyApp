import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/app_error.dart';
import '../../core/storage_quota.dart';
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
import '../repositories/settings_repository.dart';
import '../repositories/storage_usage_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
import '../repositories/text_versions_repository.dart';
import 'conflict_keeper.dart';
import 'connectivity_monitor.dart';
import 'outbox_reader.dart';
import 'sync_account.dart';
import 'sync_config.dart';
import 'sync_pull.dart';

const _permanentErrors = {
  AppErrorCode.permissionDenied,
  AppErrorCode.invalidData,
  AppErrorCode.notAMember,
  AppErrorCode.entryPurged,
  AppErrorCode.storageFull,
};

String syncKey(String entityType, String entityId) => '$entityType/$entityId';

/// Pushes the outbox to the server, one request at a time and oldest entity
/// first, retrying transient failures and parking permanent ones, then pulls
/// server changes when asked to. Running both in one loop keeps a pull from
/// overtaking a push.
class SyncEngine {
  SyncEngine({
    required AppDatabase database,
    required SyncRemote remote,
    required ConnectivityMonitor connectivity,
    this.config = const SyncConfig(),
    DateTime Function() clock = DateTime.now,
    Random? random,
    Future<void> Function(bool changed)? onPulled,
    void Function()? onSpaceChanged,
    MediaLibrary? media,
    StorageQuota quota = const StorageQuota(),
  }) : _db = database,
       _quota = quota,
       _usage = StorageUsageRepository(database),
       _media = media ?? MediaLibrary(database, remote: remote),
       _settings = SettingsRepository(database),
       _remote = remote,
       _connectivity = connectivity,
       _clock = clock,
       _random = random ?? Random(),
       _onPulled = onPulled,
       _onSpaceChanged = onSpaceChanged,
       _account = SyncAccount(database),
       _pull = SyncPull(
         database: database,
         remote: remote,
         config: config,
         clock: clock,
       ),
       _outbox = SyncQueueRepository(database),
       _versions = TextVersionsRepository(database),
       _conflicts = ConflictKeeper(database);

  final TextVersionsRepository _versions;
  final ConflictKeeper _conflicts;

  final MediaLibrary _media;
  final StorageQuota _quota;
  final StorageUsageRepository _usage;
  final SettingsRepository _settings;

  final AppDatabase _db;
  final SyncRemote _remote;
  final ConnectivityMonitor _connectivity;
  final SyncConfig config;
  final DateTime Function() _clock;
  final Random _random;
  final SyncQueueRepository _outbox;
  late final _reader = OutboxReader(_db, _media);
  final SyncPull _pull;
  final Future<void> Function(bool changed)? _onPulled;
  final SyncAccount _account;
  final void Function()? _onSpaceChanged;

  final inFlight = ValueNotifier<Set<String>>(const {});
  final unreachable = ValueNotifier<bool>(false);

  final _subscriptions = <StreamSubscription<Object?>>[];
  Future<void>? _running;
  Timer? _timer;
  int _passFailures = 0;
  int _unreachableFailures = 0;
  bool _again = false;
  bool _disposed = false;
  bool _pullRequested = false;
  int _completedPulls = 0;
  StreamSubscription<void>? _changes;
  String? _subscribedCouple;

  Future<void> start() async {
    _subscriptions.addAll([
      _db
          .tableUpdates(TableUpdateQuery.onTable(_db.syncOperations))
          .listen((_) => unawaited(push())),
      _connectivity.changes.listen((online) {
        online ? unawaited(resume()) : _clearUnreachable();
      }, onError: _report),
      _remote.sessionChanges.listen(
        (_) => unawaited(resume()),
        onError: _report,
      ),
    ]);
    await resume();
  }

  Future<void> resume() async {
    if (_disposed) return;
    await _outbox.resetRetries();
    await pull();
  }

  Future<void> pull() {
    _pullRequested = true;
    return push();
  }

  Future<bool> confirmPull() async {
    while (_running != null) {
      await _running;
    }
    final before = _completedPulls;
    await pull();
    return _completedPulls > before;
  }

  Future<void> retryFailed() async {
    await _outbox.resetRetries(includeFailed: true);
    await push();
  }

  Future<void> push() {
    if (_disposed) return Future.value();
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _drain().whenComplete(() {
      _running = null;
      if (_again) unawaited(push());
    });
  }

  Future<void> settled() async {
    while (_running != null) {
      await _running;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _unsubscribe();
    inFlight.dispose();
    unreachable.dispose();
  }

  Future<void> _drain() async {
    do {
      _again = false;
      try {
        if (await _account.pendingDeletion() != null) return;
        await _pass();
        await _pullIfRequested();
        _passFailures = 0;
      } catch (error) {
        _report(error);
        await _noteFailure(error);
        _wakeAfter(config.retryDelay(++_passFailures, _random));
      }
    } while (_again && !_disposed);
  }

  Future<void> _pass() async {
    _timer?.cancel();
    if (!await _connectivity.isOnline()) return _clearUnreachable();
    final due = (await _queuedEntities()).where(_isDue).toList();
    if (due.isNotEmpty) {
      final session = await _remote.session().timeout(config.requestTimeout);
      if (session == null || !await _account.claim(session)) return;
      if (!await _isConfirmed(session)) return;
      for (final operations in due) {
        if (_disposed || !await _connectivity.isOnline()) return;
        if (_belongsElsewhere(operations, session)) {
          await _recordFailure(operations, AppErrorCode.permissionDenied);
          continue;
        }
        if (!await _pushEntity(operations, session)) return;
      }
    }
    await _scheduleNext();
  }

  Future<void> _pullIfRequested() async {
    if (!_pullRequested || _disposed || !await _connectivity.isOnline()) return;
    final session = await _remote.session().timeout(config.requestTimeout);
    if (_disposed) return;
    if (session == null && _remote.signedIn) {
      _clearUnreachable();
      _unsubscribe();
      _onSpaceChanged?.call();
      return;
    }
    if (session == null || !await _account.claim(session)) {
      _clearUnreachable();
      _unsubscribe();
      return _media.clearCache();
    }
    if (!await _isConfirmed(session)) {
      _onSpaceChanged?.call();
      return _clearUnreachable();
    }
    _subscribe(session);
    _pullRequested = false;
    try {
      final changed = await _pull.run(session);
      _completedPulls++;
      _clearUnreachable();
      if (!_disposed) await _onPulled?.call(changed);
    } catch (_) {
      _pullRequested = true;
      rethrow;
    }
  }

  Future<bool> _isConfirmed(SyncSession session) => _account.isConfirmed(
    session.coupleId,
    pairing: session.pairing,
    joinedAt: session.joinedAt,
  );

  void _subscribe(SyncSession session) {
    if (_subscribedCouple == session.coupleId) return;
    _unsubscribe();
    _subscribedCouple = session.coupleId;
    _changes = _remote
        .changes(session)
        .listen((_) => unawaited(pull()), onError: _report);
  }

  void _unsubscribe() {
    unawaited(_changes?.cancel());
    _changes = null;
    _subscribedCouple = null;
  }

  Future<List<List<SyncOperation>>> _queuedEntities() async {
    final grouped = <String, List<SyncOperation>>{};
    for (final operation in sendableOperations(await _outbox.pending())) {
      if (!pushedEntityTypes.contains(operation.entityType)) continue;
      grouped
          .putIfAbsent(
            syncKey(operation.entityType, operation.entityId),
            () => [],
          )
          .add(operation);
    }
    final groups = grouped.values.map(_upToFirstDelete).toList();
    return [
      for (var rank = 0; rank <= 2; rank++)
        ...groups.where((group) => _pushRank(group) == rank),
    ];
  }

  int _pushRank(List<SyncOperation> group) => switch (group.first.entityType) {
    EntriesRepository.mediaEntityType => 1,
    ResponsesRepository.commentEntityType => 1,
    ResponsesRepository.reactionEntityType => 1,
    DayPagesRepository.coverEntityType => 2,
    _ => 0,
  };

  List<SyncOperation> _upToFirstDelete(List<SyncOperation> operations) {
    final delete = operations.indexWhere((op) => op.operation == 'delete');
    return delete < 0 ? operations : operations.sublist(0, delete + 1);
  }

  bool _isDue(List<SyncOperation> operations) {
    final latest = operations.last;
    final nextAttemptAt = latest.nextAttemptAt;
    return latest.failure == null &&
        (nextAttemptAt == null || !nextAttemptAt.isAfter(_clock().toUtc()));
  }

  bool _belongsElsewhere(List<SyncOperation> operations, SyncSession session) =>
      operations.any(
        (operation) =>
            (operation.accountId ?? session.userId) != session.userId ||
            (operation.entityType != ProfilesRepository.entityType &&
                (operation.coupleId ?? session.coupleId) != session.coupleId),
      );

  Future<bool> _pushEntity(
    List<SyncOperation> operations,
    SyncSession session,
  ) async {
    final latest = operations.last;
    final key = syncKey(latest.entityType, latest.entityId);
    inFlight.value = {...inFlight.value, key};
    try {
      if (!await _outbox.hasPending(latest.entityType, latest.entityId)) {
        return true;
      }
      final task = await _reader.read(latest, session);
      if (task.deferred) return true;
      final mutation = task.mutation;
      var revisions = const PushRevisions();
      if (mutation != null) {
        final upload = mutation is MediaUpsert && mutation.files != null;
        if (upload) {
          if (await _mustWaitForWifi()) return true;
          await _requireSpace(mutation);
        }
        revisions = await _remote
            .push(mutation, session)
            .timeout(upload ? config.uploadTimeout : config.requestTimeout);
        _clearUnreachable();
      }
      await _acknowledge(operations, task, session, revisions);
    } catch (error) {
      final code = error is AppException ? error.code : AppErrorCode.unknown;
      if (code == AppErrorCode.notAuthenticated) return false;
      if (code == AppErrorCode.revisionConflict) {
        await _conflicts.keep(
          operations,
          session: session,
          server: await _serverEntry(latest, session),
          now: _clock(),
        );
        _pullRequested = true;
        _again = true;
        return true;
      }
      _report(error);
      await _noteFailure(error);
      await _recordFailure(operations, code);
    } finally {
      if (!_disposed) inFlight.value = {...inFlight.value}..remove(key);
    }
    return true;
  }

  Future<RemoteEntry?> _serverEntry(
    SyncOperation operation,
    SyncSession session,
  ) async {
    if (operation.entityType != EntriesRepository.entityType) return null;
    final rows = await _remote
        .entriesByIds(session, [serverEntityId(operation.entityId, session)])
        .timeout(config.requestTimeout);
    return rows.firstOrNull;
  }

  Future<bool> _mustWaitForWifi() async =>
      await _settings.wifiOnlyUploads() && !await _connectivity.isUnmetered();

  Future<void> _requireSpace(MediaUpsert media) async {
    final usage = await _usage.read();
    final total = usage.uploadedBytes + media.byteSize;
    if (_quota.levelOf(total) == QuotaLevel.full) {
      throw const AppException(AppErrorCode.storageFull);
    }
  }

  Future<void> _acknowledge(
    List<SyncOperation> operations,
    OutboxTask task,
    SyncSession session,
    PushRevisions revisions,
  ) => _db.transaction(() async {
    for (final operation in operations) {
      await _outbox.acknowledge(operation.id);
    }
    final latest = operations.last;
    if (task.mutation != null &&
        (DayPagesRepository.entityTypes.contains(latest.entityType) ||
            latest.entityType == ResponsesRepository.reactionEntityType)) {
      await _outbox.discardKept(latest.entityType, latest.entityId);
    }
    await _versions.setRevision(
      latest.entityType,
      latest.entityId,
      revisions.text,
    );
    await _versions.setRevision(
      EntriesRepository.milestoneEntityType,
      latest.entityId,
      revisions.title,
    );
    final mutation = task.mutation;
    if (mutation is DateIdeaUpsert) {
      await (_db.update(_db.dateIdeas)
            ..where((t) => t.id.equals(latest.entityId)))
          .write(const DateIdeasCompanion(wasPushed: Value(true)));
    }
    if (mutation is CommentUpsert) {
      await (_db.update(_db.comments)
            ..where((t) => t.id.equals(latest.entityId)))
          .write(const CommentsCompanion(wasPushed: Value(true)));
    }
    if (mutation is MediaUpsert && mutation.files != null) {
      await (_db.update(
        _db.mediaAttachments,
      )..where((t) => t.id.equals(latest.entityId))).write(
        MediaAttachmentsCompanion(
          storagePath: Value(
            mediaObjectPath(session, mutation.id, MediaVariant.display),
          ),
          thumbPath: Value(
            mediaObjectPath(session, mutation.id, MediaVariant.thumb),
          ),
          byteSize: Value(mutation.byteSize),
        ),
      );
    }
    if (await _outbox.hasPending(latest.entityType, latest.entityId)) {
      _again = true;
    } else {
      await _mark(latest, task.syncState);
      if (mutation is MediaUpsert) await _markEntryOf(latest.entityId);
    }
  });

  Future<void> _markEntryOf(String mediaId) async {
    final media = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.id.equals(mediaId))).getSingleOrNull();
    final entryId = media?.entryId;
    if (entryId == null ||
        await _outbox.hasPending(EntriesRepository.entityType, entryId)) {
      return;
    }
    final photos = await (_db.select(
      _db.mediaAttachments,
    )..where((t) => t.entryId.equals(entryId))).get();
    if (!photos.every(isMediaUploaded)) return;
    await (_db.update(
      _db.memoryEntries,
    )..where((t) => t.id.equals(entryId) & t.wasPushed.equals(true))).write(
      const MemoryEntriesCompanion(syncState: Value(SyncStates.synced)),
    );
  }

  Future<void> _recordFailure(
    List<SyncOperation> operations,
    AppErrorCode code,
  ) => _db.transaction(() async {
    final latest = operations.last;
    final permanent = _permanentErrors.contains(code);
    final now = _clock().toUtc();
    await _outbox.recordFailure(
      latest.id,
      now: now,
      failure: permanent ? code.backendCode : null,
      nextAttemptAt: permanent
          ? null
          : now.add(config.retryDelay(latest.attemptCount + 1, _random)),
    );
    if (permanent) await _mark(latest, SyncStates.failed);
  });

  Future<void> _mark(SyncOperation operation, String syncState) async {
    final id = operation.entityId;
    final value = Value(syncState);
    switch (operation.entityType) {
      case EntriesRepository.mediaEntityType:
        await (_db.update(_db.mediaAttachments)
              ..where((t) => t.id.equals(id) & t.entryId.isNotNull()))
            .write(MediaAttachmentsCompanion(syncState: value));
      case EntriesRepository.entityType:
        await (_db.update(_db.memoryEntries)..where((t) => t.id.equals(id)))
            .write(MemoryEntriesCompanion(syncState: value));
      case EntriesRepository.perspectiveEntityType:
        await (_db.update(_db.perspectives)..where((t) => t.id.equals(id)))
            .write(PerspectivesCompanion(syncState: value));
      case ProfilesRepository.entityType:
        await (_db.update(_db.profiles)..where((t) => t.id.equals(id))).write(
          ProfilesCompanion(syncState: value),
        );
      case EntriesRepository.milestoneEntityType:
        await (_db.update(_db.milestones)..where((t) => t.id.equals(id))).write(
          MilestonesCompanion(syncState: value),
        );
      case DateIdeasRepository.entityType:
        await (_db.update(_db.dateIdeas)..where((t) => t.id.equals(id))).write(
          DateIdeasCompanion(syncState: value),
        );
      case ResponsesRepository.commentEntityType:
        await (_db.update(_db.comments)..where((t) => t.id.equals(id))).write(
          CommentsCompanion(syncState: value),
        );
      case ResponsesRepository.reactionEntityType:
        await (_db.update(_db.reactions)..where(
              (t) =>
                  t.entryId.equals(id) &
                  t.syncState.equals(SyncStates.local).not(),
            ))
            .write(ReactionsCompanion(syncState: value));
      case CoupleProfileRepository.entityType:
        await (_db.update(_db.couples)..where((t) => t.id.equals(id))).write(
          CouplesCompanion(syncState: value),
        );
    }
  }

  Future<void> _scheduleNext() async {
    final now = _clock().toUtc();
    DateTime? earliest;
    for (final operations in await _queuedEntities()) {
      final latest = operations.last;
      final next = latest.nextAttemptAt;
      if (latest.failure != null || next == null || !next.isAfter(now)) {
        continue;
      }
      if (earliest == null || next.isBefore(earliest)) earliest = next;
    }
    if (earliest != null) _wakeAfter(earliest.difference(now));
  }

  void _wakeAfter(Duration delay) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(push()));
  }

  Future<void> _noteFailure(Object error) async {
    final transport =
        error is TimeoutException ||
        error is AppException && error.code == AppErrorCode.backendUnreachable;
    if (!transport || !await _connectivity.isOnline() || _disposed) return;
    if (++_unreachableFailures >= config.unreachableThreshold) {
      unreachable.value = true;
    }
  }

  void _clearUnreachable() {
    _unreachableFailures = 0;
    if (!_disposed) unreachable.value = false;
  }

  void _report(Object error) =>
      debugPrint('Lovely: sync failed: ${error.runtimeType}');
}
