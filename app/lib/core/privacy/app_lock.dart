import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_state.dart';
import 'device_auth_gateway.dart';

const appLockKey = 'lovely_app_lock_seconds';
const focusReturnGrace = Duration(seconds: 2);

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
  Duration _allowedAway = Duration.zero;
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
    if (timeout.duration == Duration.zero) {
      _lock();
    } else {
      _startAway(timeout.duration);
    }
  }

  void comeBack() {
    final since = _awaySince;
    final allowed = _allowedAway;
    _clearAway();
    if (since == null) return;
    final away = ref.read(clockProvider)().difference(since);
    if (away.isNegative || away >= allowed) _lock();
  }

  bool takePendingPrompt() {
    final pending = _promptPending && state.locked;
    _promptPending = false;
    return pending;
  }

  Future<void> unlock(DeviceAuthPrompt prompt) async {
    _settle(await _verify(prompt));
    _watchFocusAfterPrompt();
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
    _watchFocusAfterPrompt();
    return result;
  }

  Future<void> turnOffUnverifiable(DeviceAuthPrompt prompt) async {
    if (!state.cannotVerify) return;
    final result = await _verify(prompt);
    if (result == DeviceAuthResult.unavailable) {
      await _save(null);
    } else {
      _settle(result);
    }
    _watchFocusAfterPrompt();
  }

  void _settle(DeviceAuthResult? result) {
    if (result == null) return;
    if (result == DeviceAuthResult.success) {
      _clearAway();
      state = AppLockState(timeout: state.timeout);
    } else {
      state = AppLockState(
        timeout: state.timeout,
        locked: true,
        cannotVerify: result == DeviceAuthResult.unavailable,
      );
    }
  }

  void _watchFocusAfterPrompt() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final timeout = state.timeout;
    if (lifecycle == null || lifecycle == AppLifecycleState.resumed) return;
    if (timeout == null || state.locked) return;
    _startAway(
      timeout.duration > focusReturnGrace ? timeout.duration : focusReturnGrace,
    );
  }

  void _startAway(Duration allowed) {
    if (_awaySince != null) return;
    _awaySince = ref.read(clockProvider)();
    _allowedAway = allowed;
    _timer = Timer(allowed, _lock);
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
