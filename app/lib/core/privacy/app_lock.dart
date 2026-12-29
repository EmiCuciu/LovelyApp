import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_state.dart';
import 'device_auth_gateway.dart';

const appLockKey = 'lovely_app_lock_seconds';

enum AppLockTimeout {
  immediately(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  fifteenMinutes(Duration(minutes: 15));

  const AppLockTimeout(this.duration);

  final Duration duration;
}

AppLockTimeout? readAppLockTimeout(SharedPreferences preferences) {
  final seconds = preferences.getInt(appLockKey);
  if (seconds == null) return null;
  return AppLockTimeout.values.firstWhere(
    (timeout) => timeout.duration.inSeconds == seconds,
    orElse: () => AppLockTimeout.immediately,
  );
}

class AppLockState {
  const AppLockState({
    this.timeout,
    this.locked = false,
    this.cannotVerify = false,
  });

  final AppLockTimeout? timeout;
  final bool locked;
  final bool cannotVerify;

  bool get enabled => timeout != null;
}

/// The saved timeout, read before `runApp` so the first frame is already locked.
final initialAppLockProvider = Provider<AppLockTimeout?>((ref) => null);

/// Decides when the app is locked and saves the lock setting of this device.
///
/// Every start is locked, and a return after at least the chosen time away locks
/// again. Turning the lock on, off or changing it needs a verified owner.
class AppLockController extends Notifier<AppLockState> {
  DateTime? _awaySince;
  Timer? _timer;
  bool _promptPending = false;
  bool _authenticating = false;

  @override
  AppLockState build() {
    ref.onDispose(_clearAway);
    final timeout = ref.read(initialAppLockProvider);
    _promptPending = timeout != null;
    return AppLockState(timeout: timeout, locked: timeout != null);
  }

  void leave({bool focusOnly = false}) {
    final timeout = state.timeout;
    if (timeout == null || state.locked || (focusOnly && _authenticating)) {
      return;
    }
    _awaySince ??= ref.read(clockProvider)();
    if (timeout.duration == Duration.zero) {
      _lock();
    } else {
      _timer ??= Timer(timeout.duration, _lock);
    }
  }

  void comeBack() {
    final since = _awaySince;
    final timeout = state.timeout;
    _clearAway();
    if (since == null || timeout == null) return;
    final away = ref.read(clockProvider)().difference(since);
    if (away.isNegative || away >= timeout.duration) _lock();
  }

  bool takePendingPrompt() {
    final pending = _promptPending && state.locked;
    _promptPending = false;
    return pending;
  }

  Future<void> unlock(DeviceAuthPrompt prompt) async {
    final result = await _verify(prompt);
    if (result == DeviceAuthResult.success) {
      _clearAway();
      state = AppLockState(timeout: state.timeout);
    } else if (result == DeviceAuthResult.unavailable) {
      state = AppLockState(
        timeout: state.timeout,
        locked: true,
        cannotVerify: true,
      );
    }
  }

  Future<DeviceAuthResult?> change(
    AppLockTimeout? timeout,
    DeviceAuthPrompt prompt,
  ) async {
    final result = await _verify(prompt);
    if (result == DeviceAuthResult.success ||
        (result == DeviceAuthResult.unavailable && timeout == null)) {
      await _save(timeout);
    }
    return result;
  }

  Future<void> turnOffUnverifiable() async {
    if (state.cannotVerify) await _save(null);
  }

  Future<DeviceAuthResult?> _verify(DeviceAuthPrompt prompt) async {
    if (_authenticating) return null;
    _authenticating = true;
    try {
      return await ref.read(deviceAuthGatewayProvider).authenticate(prompt);
    } finally {
      _authenticating = false;
    }
  }

  Future<void> _save(AppLockTimeout? timeout) async {
    final preferences = await SharedPreferences.getInstance();
    if (timeout == null) {
      await preferences.remove(appLockKey);
    } else {
      await preferences.setInt(appLockKey, timeout.duration.inSeconds);
    }
    _clearAway();
    state = AppLockState(timeout: timeout);
  }

  void _lock() {
    _clearAway();
    if (state.locked) return;
    _promptPending = true;
    state = AppLockState(timeout: state.timeout, locked: true);
  }

  void _clearAway() {
    _timer?.cancel();
    _timer = null;
    _awaySince = null;
  }
}

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(
  AppLockController.new,
);
