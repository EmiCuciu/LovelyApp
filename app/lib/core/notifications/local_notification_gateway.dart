import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';
import '../notification_logic.dart';

/// Current Android permission state, surfaced in the settings screen.
class NotificationPermissionState {
  final bool platformSupported;
  final bool notificationsEnabled;
  final bool exactAlarmsGranted;

  const NotificationPermissionState({
    this.platformSupported = false,
    this.notificationsEnabled = false,
    this.exactAlarmsGranted = false,
  });

  bool get needsAttention =>
      platformSupported && (!notificationsEnabled || !exactAlarmsGranted);
}

/// Platform boundary for local notifications.
///
/// Android uses scheduled local notifications with the plugin's boot receiver
/// and timezone-aware `zonedSchedule`; Windows shows discreet in-app reminders
/// while the app runs (APP_DESIGN.md §15), so its gateway is a no-op.
abstract class LocalNotificationGateway {
  /// Whether this platform uses native scheduled notifications (Android).
  /// Other platforms show discreet in-app reminders while the app runs.
  bool get supportsNativeNotifications => false;

  Future<void> initialize();
  Future<NotificationPermissionState> permissionState();
  Future<NotificationPermissionState> requestPermissions();
  Future<void> replaceSchedule(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  );
  Future<void> show(ScheduledNotification notification, AppLocalizations l10n);
  Future<String?> currentTimezone();
}

class PlatformNotificationGateway implements LocalNotificationGateway {
  PlatformNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const channelId = 'lovely_gentle_reminders';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _exactAlarmsGranted = false;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  @override
  bool get supportsNativeNotifications => _isAndroid;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  AndroidNotificationDetails _details(AppLocalizations l10n) =>
      AndroidNotificationDetails(
        channelId,
        l10n.notificationChannelName,
        channelDescription: l10n.notificationChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        showProgress: false,
        number: 0,
        onlyAlertOnce: true,
      );

  @override
  Future<void> initialize() async {
    if (!_isAndroid || _initialized) return;
    tz_data.initializeTimeZones();
    await _loadTimezone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    _initialized = true;
  }

  Future<void> _loadTimezone() async {
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name.identifier));
    } catch (error) {
      debugPrint('Lovely: could not load local timezone: $error');
    }
  }

  @override
  Future<NotificationPermissionState> permissionState() async {
    if (!_isAndroid) return const NotificationPermissionState();
    final enabled = await _android?.areNotificationsEnabled() ?? false;
    _exactAlarmsGranted =
        await _android?.canScheduleExactNotifications() ?? false;
    return NotificationPermissionState(
      platformSupported: true,
      notificationsEnabled: enabled,
      exactAlarmsGranted: _exactAlarmsGranted,
    );
  }

  @override
  Future<NotificationPermissionState> requestPermissions() async {
    if (!_isAndroid) return const NotificationPermissionState();
    final enabled = await _android?.requestNotificationsPermission() ?? false;
    _exactAlarmsGranted =
        await _android?.requestExactAlarmsPermission() ?? false;
    return NotificationPermissionState(
      platformSupported: true,
      notificationsEnabled: enabled,
      exactAlarmsGranted: _exactAlarmsGranted,
    );
  }

  @override
  Future<void> replaceSchedule(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  ) async {
    if (!_isAndroid || !_initialized) return;
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        l10n.notificationChannelName,
        description: l10n.notificationChannelDescription,
        importance: Importance.defaultImportance,
      ),
    );
    await _plugin.cancelAllPendingNotifications();
    final mode = _exactAlarmsGranted
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final notification in notifications) {
      try {
        await _plugin.zonedSchedule(
          id: notification.id,
          title: notification.title,
          body: notification.body,
          payload: notification.payload,
          scheduledDate: tz.TZDateTime.from(notification.scheduledAt, tz.local),
          androidScheduleMode: mode,
          notificationDetails: NotificationDetails(android: _details(l10n)),
        );
      } catch (error) {
        debugPrint(
          'Lovely: could not schedule notification: ${error.runtimeType}',
        );
      }
    }
  }

  @override
  Future<void> show(
    ScheduledNotification notification,
    AppLocalizations l10n,
  ) async {
    if (!_isAndroid || !_initialized) return;
    try {
      await _plugin.show(
        id: notification.id,
        title: notification.title,
        body: notification.body,
        payload: notification.payload,
        notificationDetails: NotificationDetails(android: _details(l10n)),
      );
    } catch (error) {
      debugPrint('Lovely: could not show notification: $error');
    }
  }

  @override
  Future<String?> currentTimezone() async {
    if (!_isAndroid) return null;
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      return null;
    }
  }
}
