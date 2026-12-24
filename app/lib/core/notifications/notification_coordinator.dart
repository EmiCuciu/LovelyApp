import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_state.dart';
import '../notification_logic.dart';
import 'local_notification_gateway.dart';

final notificationGatewayProvider = Provider<LocalNotificationGateway>(
  (ref) => PlatformNotificationGateway(),
);

final notificationPermissionProvider =
    NotifierProvider<
      NotificationPermissionNotifier,
      NotificationPermissionState
    >(NotificationPermissionNotifier.new);

class NotificationPermissionNotifier
    extends Notifier<NotificationPermissionState> {
  @override
  NotificationPermissionState build() => const NotificationPermissionState();

  Future<NotificationPermissionState> refresh() async =>
      state = await ref.read(notificationGatewayProvider).permissionState();

  Future<NotificationPermissionState> request() async =>
      state = await ref.read(notificationGatewayProvider).requestPermissions();
}

/// A discreet reminder shown inside the app on platforms without native
/// scheduled notifications (Windows, web).
final inAppReminderProvider =
    NotifierProvider<InAppReminderNotifier, ScheduledNotification?>(
      InAppReminderNotifier.new,
    );

class InAppReminderNotifier extends Notifier<ScheduledNotification?> {
  @override
  ScheduledNotification? build() => null;

  void set(ScheduledNotification? value) => state = value;
}

/// Set by the sync engine when a problem needs the user's attention.
final syncNeedsAttentionProvider =
    NotifierProvider<SyncAttentionNotifier, bool>(SyncAttentionNotifier.new);

class SyncAttentionNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final notificationCoordinatorProvider = Provider<NotificationCoordinator>(
  (ref) => NotificationCoordinator(ref),
);

/// Keeps scheduled local notifications and in-app reminders in sync with the
/// local app data, locale, quiet hours and device timezone.
class NotificationCoordinator {
  NotificationCoordinator(this._ref);

  final Ref _ref;
  final List<ProviderSubscription<dynamic>> _subscriptions = [];
  Timer? _debounce;
  Timer? _minuteTimer;
  bool _started = false;

  LocalNotificationGateway get _gateway =>
      _ref.read(notificationGatewayProvider);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _gateway.initialize();
    await _syncTimezone();
    await _permissionNotifier.refresh();

    _subscriptions.add(_ref.listen(appDataProvider, (_, _) => _scheduleSoon()));
    _subscriptions.add(_ref.listen(todayProvider, (_, _) => _scheduleSoon()));
    _subscriptions.add(
      _ref.listen(syncNeedsAttentionProvider, (_, _) => _scheduleSoon()),
    );
    _ref.onDispose(() {
      for (final subscription in _subscriptions) {
        subscription.close();
      }
      _debounce?.cancel();
      _minuteTimer?.cancel();
    });

    await reschedule();
    _minuteTimer?.cancel();
    _minuteTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => refreshInAppReminder(),
    );
  }

  /// Called when the app returns to the foreground: a timezone change or a
  /// reboot may have invalidated the scheduled local times.
  Future<void> onResume() async {
    if (!_started) return start();
    await _syncTimezone();
    await reschedule();
  }

  Future<void> requestPermissions() async {
    await _permissionNotifier.request();
    await reschedule();
  }

  Future<void> reportSyncAttention(bool needed) async {
    _ref.read(syncNeedsAttentionProvider.notifier).set(needed);
    await reschedule();
  }

  void dismissInAppReminder() =>
      _ref.read(inAppReminderProvider.notifier).set(null);

  Future<void> reschedule() async {
    final data = _ref.read(appDataProvider);
    final now = _ref.read(clockProvider)();
    final l10n = notificationsLocalizations(data.locale);
    final permission = await _permissionNotifier.refresh();
    final syncAttention = _ref.read(syncNeedsAttentionProvider);
    final notifications = buildScheduledNotifications(
      data,
      now: now,
      l10n: l10n,
      syncNeedsAttention: syncAttention,
      currentUserId: _ref.read(currentUserIdProvider),
    );
    if (!permission.platformSupported || permission.notificationsEnabled) {
      await _gateway.replaceSchedule(notifications, l10n);
    }
    refreshInAppReminder(now: now);
  }

  void refreshInAppReminder({DateTime? now}) {
    if (_gateway.supportsNativeNotifications) {
      _ref.read(inAppReminderProvider.notifier).set(null);
      return;
    }
    final data = _ref.read(appDataProvider);
    final current = now ?? _ref.read(clockProvider)();
    final due = dueInAppReminders(
      data,
      now: current,
      l10n: notificationsLocalizations(data.locale),
      syncNeedsAttention: _ref.read(syncNeedsAttentionProvider),
      currentUserId: _ref.read(currentUserIdProvider),
    );
    final existing = _ref.read(inAppReminderProvider);
    if (due.isEmpty) {
      if (existing != null) {
        _ref.read(inAppReminderProvider.notifier).set(null);
      }
      return;
    }
    // Keep the current banner while it is still due; otherwise show the next.
    if (existing == null || !due.any((item) => item.id == existing.id)) {
      _ref.read(inAppReminderProvider.notifier).set(due.first);
    }
  }

  NotificationPermissionNotifier get _permissionNotifier =>
      _ref.read(notificationPermissionProvider.notifier);

  void _scheduleSoon() {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(reschedule()),
    );
  }

  Future<void> _syncTimezone() async {
    final deviceTimezone = await _gateway.currentTimezone();
    final stored = _ref.read(appDataProvider).notificationTimezone;
    if (deviceTimezone != null && stored != deviceTimezone) {
      _ref
          .read(appDataProvider.notifier)
          .setNotificationTimezone(deviceTimezone);
    }
  }
}
