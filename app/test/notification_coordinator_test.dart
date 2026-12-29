import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/notifications/local_notification_gateway.dart';
import 'package:lovely_app/core/notifications/notification_coordinator.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import 'test_support.dart';

class _Gateway implements LocalNotificationGateway {
  _Gateway({required this.native, this.enabled = true});

  final bool native;
  final bool enabled;
  final shown = <ScheduledNotification>[];
  var scheduled = <ScheduledNotification>[];

  @override
  bool get supportsNativeNotifications => native;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermissionState> permissionState() async =>
      NotificationPermissionState(
        platformSupported: native,
        notificationsEnabled: enabled,
      );

  @override
  Future<NotificationPermissionState> requestPermissions() => permissionState();

  @override
  Future<void> replaceSchedule(
    List<ScheduledNotification> notifications,
    AppLocalizations l10n,
  ) async => scheduled = notifications;

  @override
  Future<void> show(
    ScheduledNotification notification,
    AppLocalizations l10n,
  ) async => shown.add(notification);

  @override
  Future<String?> currentTimezone() async => null;
}

const _data = AppData(
  perspectives: [
    Perspective(day: '2026-03-01', authorId: localProfileId, ready: true),
  ],
);

Future<ProviderContainer> _partnerBecomesReady(
  _Gateway gateway, {
  required DateTime now,
}) async {
  final db = await openMemoryDatabase(seed: _data);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(_data),
      clockProvider.overrideWithValue(() => now),
      notificationGatewayProvider.overrideWithValue(gateway),
    ],
  );
  addTearDown(container.dispose);
  await container.read(notificationCoordinatorProvider).start();
  container
      .read(appDataProvider.notifier)
      .upsertPerspective(
        const Perspective(
          day: '2026-03-01',
          authorId: localPartnerProfileId,
          ready: true,
        ),
      );
  await Future<void>.delayed(const Duration(milliseconds: 500));
  await container.read(appDataProvider.notifier).pendingWrites;
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('shows a system notification at once', () async {
    final gateway = _Gateway(native: true);

    await _partnerBecomesReady(gateway, now: DateTime(2026, 3, 10, 12));

    expect(
      gateway.shown.single.category,
      NotificationCategory.perspectivesReady,
    );
  });

  test('shows nothing without permission', () async {
    final gateway = _Gateway(native: true, enabled: false);

    await _partnerBecomesReady(gateway, now: DateTime(2026, 3, 10, 12));

    expect(gateway.shown, isEmpty);
  });

  test('waits for quiet hours to end', () async {
    final gateway = _Gateway(native: true);

    await _partnerBecomesReady(gateway, now: DateTime(2026, 3, 10, 23));

    expect(gateway.shown, isEmpty);
    expect(gateway.scheduled.single.scheduledAt, DateTime(2026, 3, 11, 7));
  });

  test('keeps an in-app reminder where there are no notifications', () async {
    final gateway = _Gateway(native: false);

    final container = await _partnerBecomesReady(
      gateway,
      now: DateTime(2026, 3, 10, 12),
    );
    container.read(notificationCoordinatorProvider).refreshInAppReminder();

    expect(
      container.read(inAppReminderProvider)?.category,
      NotificationCategory.perspectivesReady,
    );
  });
}
