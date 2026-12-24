import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/app_error.dart';
import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import '../repositories/couple_profile_repository.dart';
import '../repositories/entries_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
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
  }) : _db = database,
       _remote = remote,
       _connectivity = connectivity,
       _clock = clock,
       _random = random ?? Random(),
       _onPulled = onPulled,
       _account = SyncAccount(database),
       _pull = SyncPull(
         database: database,
         remote: remote,
         config: config,
         clock: clock,
       ),
       _outbox = SyncQueueRepository(database),
       _reader = OutboxReader(database);

  final AppDatabase _db;
  final SyncRemote _remote;
  final ConnectivityMonitor _connectivity;
  final SyncConfig config;
  final DateTime Function() _clock;
  final Random _random;
  final SyncQueueRepository _outbox;
  final OutboxReader _reader;
  final SyncPull _pull;
  final Future<void> Function(bool changed)? _onPulled;
  final SyncAccount _account;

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
      for (final operations in due) {
        if (_disposed || !await _connectivity.isOnline()) return;
        if (!await _pushEntity(operations, session)) return;
      }
    }
    await _scheduleNext();
  }

  Future<void> _pullIfRequested() async {
    if (!_pullRequested || _disposed || !await _connectivity.isOnline()) return;
    final session = await _remote.session().timeout(config.requestTimeout);
    if (_disposed) return;
    if (session == null || !await _account.claim(session)) {
      _clearUnreachable();
      return _unsubscribe();
    }
    _subscribe(session);
    _pullRequested = false;
    try {
      final changed = await _pull.run(session);
      _clearUnreachable();
      if (!_disposed) await _onPulled?.call(changed);
    } catch (_) {
      _pullRequested = true;
      rethrow;
    }
  }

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
    for (final operation in await _outbox.pending()) {
      if (!pushedEntityTypes.contains(operation.entityType)) continue;
      grouped
          .putIfAbsent(
            syncKey(operation.entityType, operation.entityId),
            () => [],
          )
          .add(operation);
    }
    return grouped.values.map(_upToFirstDelete).toList();
  }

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

  Future<bool> _pushEntity(
    List<SyncOperation> operations,
    SyncSession session,
  ) async {
    final latest = operations.last;
    final key = syncKey(latest.entityType, latest.entityId);
    inFlight.value = {...inFlight.value, key};
    try {
      final task = await _reader.read(latest, session);
      final mutation = task.mutation;
      if (mutation != null) {
        await _remote.push(mutation, session).timeout(config.requestTimeout);
        _clearUnreachable();
      }
      await _acknowledge(operations, task.syncState);
    } catch (error) {
      final code = error is AppException ? error.code : AppErrorCode.unknown;
      if (code == AppErrorCode.notAuthenticated) return false;
      _report(error);
      await _noteFailure(error);
      await _recordFailure(operations, code);
    } finally {
      if (!_disposed) inFlight.value = {...inFlight.value}..remove(key);
    }
    return true;
  }

  Future<void> _acknowledge(List<SyncOperation> operations, String syncState) =>
      _db.transaction(() async {
        for (final operation in operations) {
          await _outbox.acknowledge(operation.id);
        }
        final latest = operations.last;
        if (await _outbox.hasPending(latest.entityType, latest.entityId)) {
          _again = true;
        } else {
          await _mark(latest, syncState);
        }
      });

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
