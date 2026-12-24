import 'package:connectivity_plus/connectivity_plus.dart';

abstract class ConnectivityMonitor {
  Stream<bool> get changes;

  Future<bool> isOnline();

  Future<bool> isUnmetered();
}

/// [ConnectivityMonitor] over the platform network status.
class PlatformConnectivityMonitor implements ConnectivityMonitor {
  PlatformConnectivityMonitor([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<bool> get changes => _connectivity.onConnectivityChanged.map(_online);

  @override
  Future<bool> isOnline() async =>
      _online(await _connectivity.checkConnectivity());

  @override
  Future<bool> isUnmetered() async {
    final results = await _connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  bool _online(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
