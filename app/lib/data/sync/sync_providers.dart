import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage_quota.dart';
import '../app_state.dart';
import '../auth/auth_controller.dart';
import '../media/media_providers.dart';
import '../repositories/sync_remote.dart';
import 'connectivity_monitor.dart';
import 'sync_config.dart';
import 'sync_engine.dart';
import 'sync_overview.dart';

final syncRemoteProvider = Provider<SyncRemote?>((ref) => null);

final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => PlatformConnectivityMonitor(),
);

final syncConfigProvider = Provider<SyncConfig>((ref) => const SyncConfig());

class PullCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

final pullCountProvider = NotifierProvider<PullCountNotifier, int>(
  PullCountNotifier.new,
);

final syncEngineProvider = Provider<SyncEngine?>((ref) {
  final remote = ref.watch(syncRemoteProvider);
  if (remote == null) return null;
  final engine = SyncEngine(
    database: ref.watch(databaseProvider),
    remote: remote,
    connectivity: ref.watch(connectivityMonitorProvider),
    config: ref.watch(syncConfigProvider),
    media: ref.watch(mediaLibraryProvider),
    quota: ref.watch(storageQuotaProvider),
    onSpaceChanged: () =>
        unawaited(ref.read(authControllerProvider.notifier).refreshCouple()),
    onPulled: (changed) async {
      await ref.read(appDataProvider.notifier).afterPull(changed: changed);
      if (!ref.mounted) return;
      ref.read(pullCountProvider.notifier).increment();
      unawaited(
        ref.read(mediaLibraryProvider).prefetchThumbnails().then((fetched) {
          if (fetched && ref.mounted) ref.invalidate(mediaImageProvider);
        }),
      );
    },
  );
  ref.onDispose(engine.dispose);
  return engine;
});

class SyncInFlightNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final inFlight = ref.watch(syncEngineProvider)?.inFlight;
    if (inFlight == null) return const {};
    void update() => state = inFlight.value;
    inFlight.addListener(update);
    ref.onDispose(() => inFlight.removeListener(update));
    return inFlight.value;
  }
}

final syncInFlightProvider =
    NotifierProvider<SyncInFlightNotifier, Set<String>>(
      SyncInFlightNotifier.new,
    );

class CloudPausedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final unreachable = ref.watch(syncEngineProvider)?.unreachable;
    if (unreachable == null) return false;
    void update() => state = unreachable.value;
    unreachable.addListener(update);
    ref.onDispose(() => unreachable.removeListener(update));
    return unreachable.value;
  }

  void dismiss() => state = false;
}

final cloudPausedProvider = NotifierProvider<CloudPausedNotifier, bool>(
  CloudPausedNotifier.new,
);

final syncOverviewProvider = StreamProvider<SyncOverview>((ref) async* {
  final db = ref.watch(databaseProvider);
  final inFlight = ref.watch(syncInFlightProvider);
  final updates = db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.syncOperations,
      db.memoryEntries,
      db.mediaAttachments,
      db.milestones,
      db.perspectives,
    ]),
  );
  yield await loadSyncOverview(db, inFlight);
  await for (final _ in updates) {
    yield await loadSyncOverview(db, inFlight);
  }
});
