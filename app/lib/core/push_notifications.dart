import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/repositories/push_token_repository.dart';
import 'auth_config.dart';
import 'notification_logic.dart';
import 'notifications/local_notification_gateway.dart';
import 'privacy/app_lock.dart';

/// What the Android host shows when a push arrives while the app is closed.
///
/// Equal [quietStart] and [quietEnd] mean there are no quiet hours.
typedef PushNotice = ({
  int id,
  String title,
  String body,
  String channelId,
  String channelName,
  String channelDescription,
  int quietStart,
  int quietEnd,
  bool hidden,
});

/// Whether this device should receive pushes: a null notice means it must not.
typedef PushState = ({PushNotice? notice});

/// Platform boundary for remote notifications.
abstract class PushGateway {
  bool get isSupportedPlatform;

  /// Stores [notice] and returns the device token, or null when this build has
  /// no Firebase configuration.
  Future<String?> enable(PushNotice notice);

  /// Stops showing pushes, invalidates the token and returns it.
  Future<String?> disable();
}

/// [PushGateway] over the Firebase Cloud Messaging code of the Android host.
class PlatformPushGateway implements PushGateway {
  PlatformPushGateway({MethodChannel? channel, bool? isAndroid})
    : _channel = channel ?? const MethodChannel(channelName),
      isSupportedPlatform = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  static const channelName = 'com.lovely.lovely_app/push';
  static const enableMethod = 'enable';
  static const disableMethod = 'disable';

  final MethodChannel _channel;

  @override
  final bool isSupportedPlatform;

  @override
  Future<String?> enable(PushNotice notice) => _invoke(enableMethod, {
    'id': notice.id,
    'title': notice.title,
    'body': notice.body,
    'channelId': notice.channelId,
    'channelName': notice.channelName,
    'channelDescription': notice.channelDescription,
    'quietStart': notice.quietStart,
    'quietEnd': notice.quietEnd,
    'hidden': notice.hidden,
  });

  @override
  Future<String?> disable() => _invoke(disableMethod);

  Future<String?> _invoke(String method, [Object? arguments]) async =>
      isSupportedPlatform
      ? await _channel.invokeMethod<String>(method, arguments)
      : null;
}

/// Keeps the server's copy of this device token in step with [PushState],
/// one change at a time. Failures are logged and retried on the next change
/// or app resume; they never block the caller.
class PushRegistration {
  PushRegistration(this._gateway, this._tokens, {required this.timeout});

  static const pendingRemovalKey = 'push_tokens_pending_removal';

  final PushGateway _gateway;
  final PushTokenRepository? _tokens;
  final Duration timeout;
  Future<void> _queue = Future<void>.value();

  Future<void> apply(PushState? state) {
    if (state == null) return Future<void>.value();
    final notice = state.notice;
    if (notice == null) return unregister();
    return _serial(() async {
      final token = await _gateway.enable(notice);
      if (token != null) await _tokens?.register(token);
      await _removePending(registered: token);
    });
  }

  Future<void> unregister() => _serial(() async {
    final token = await _gateway.disable();
    if (token != null) await _keepForRemoval(token);
    await _removePending();
  });

  Future<void> _keepForRemoval(String token) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(pendingRemovalKey, [
      ...?preferences.getStringList(pendingRemovalKey),
      token,
    ]);
  }

  Future<void> _removePending({String? registered}) async {
    final preferences = await SharedPreferences.getInstance();
    final pending = {...?preferences.getStringList(pendingRemovalKey)};
    for (final token in pending.toList()) {
      if (token != registered) {
        if (_tokens == null) continue;
        await _tokens.remove(token);
      }
      pending.remove(token);
      await preferences.setStringList(pendingRemovalKey, pending.toList());
    }
  }

  Future<void> _serial(Future<void> Function() action) =>
      _queue = _queue.then((_) async {
        if (!_gateway.isSupportedPlatform) return;
        try {
          await action().timeout(timeout);
        } catch (error) {
          debugPrint('Lovely: push registration failed: ${error.runtimeType}');
        }
      });
}

final pushGatewayProvider = Provider<PushGateway>(
  (ref) => PlatformPushGateway(),
);

final pushTokenRepositoryProvider = Provider<PushTokenRepository?>(
  (ref) => null,
);

final pushRegistrationProvider = Provider<PushRegistration>(
  (ref) => PushRegistration(
    ref.watch(pushGatewayProvider),
    ref.watch(pushTokenRepositoryProvider),
    timeout: ref.watch(authConfigProvider).requestTimeout,
  ),
);

/// Null while the couple membership is still being looked up.
final pushStateProvider = Provider<PushState?>((ref) {
  final (signedIn, couple) = ref.watch(
    authControllerProvider.select((auth) => (auth.signedIn, auth.couple)),
  );
  if (signedIn && couple == CoupleLink.unknown) return null;
  final data = ref.watch(appDataProvider);
  final settings = data.notificationSettings;
  if (!signedIn ||
      couple != CoupleLink.member ||
      !settings.isEnabled(NotificationCategory.perspectivesReady)) {
    return (notice: null);
  }
  final l10n = notificationsLocalizations(data.locale);
  final quiet = settings.quietHoursEnabled;
  return (
    notice: (
      id: partnerPerspectiveNotificationId,
      title: l10n.appTitle,
      body: l10n.notificationPartnerPerspectiveBody,
      channelId: PlatformNotificationGateway.channelId,
      channelName: l10n.notificationChannelName,
      channelDescription: l10n.notificationChannelDescription,
      quietStart: quiet ? settings.quietHoursStart : 0,
      quietEnd: quiet ? settings.quietHoursEnd : 0,
      hidden:
          data.discreet ||
          ref.watch(appLockProvider.select((lock) => lock.enabled)),
    ),
  );
});
