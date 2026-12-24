import 'package:connectivity_plus/connectivity_plus.dart';

abstract class ConnectivityMonitor {
  Stream<bool> get changes;

  Future<bool> isOnline();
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

  bool _online(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
