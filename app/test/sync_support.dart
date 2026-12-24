import 'dart:async';

import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/connectivity_monitor.dart';

const testUserId = '11111111-1111-4111-8111-111111111111';
const testCoupleId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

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

  @override
  Stream<void> get sessionChanges => sessions.stream;

  @override
  Future<SyncSession?> session() async {
    onSession?.call();
    return currentSession;
  }

  @override
  Future<void> push(PushMutation mutation, SyncSession session) async {
    attempts.add(mutation);
    active++;
    if (active > maxActive) maxActive = active;
    try {
      await before?.call(mutation);
      server[mutation.id] = mutation;
      await after?.call(mutation);
    } finally {
      active--;
    }
  }
}

class FakeConnectivity implements ConnectivityMonitor {
  bool online = true;
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get changes => controller.stream;

  @override
  Future<bool> isOnline() async => online;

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
