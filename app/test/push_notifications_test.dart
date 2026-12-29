import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/push_notifications.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:lovely_app/data/remote/supabase_push_token_repository.dart';
import 'package:lovely_app/data/repositories/push_token_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_support.dart';
import 'test_support.dart';

class _Gateway implements PushGateway {
  _Gateway(this.log);

  final List<String> log;
  String? token = 'device';
  String? registered;
  Object? failure;
  Duration delay = Duration.zero;

  @override
  bool get isSupportedPlatform => true;

  @override
  Future<String?> enable(PushNotice notice) async {
    await Future<void>.delayed(delay);
    if (failure case final error?) throw error;
    log.add('enable');
    return registered = token;
  }

  @override
  Future<String?> disable() async {
    log.add('disable');
    final previous = registered;
    registered = null;
    return previous;
  }
}

class _Tokens implements PushTokenRepository {
  _Tokens(this.log);

  final List<String> log;
  Object? failure;

  @override
  Future<void> register(String token) async => log.add('register $token');

  @override
  Future<void> remove(String token) async {
    if (failure case final error?) throw error;
    log.add('remove $token');
  }
}

class _Supabase extends SupabaseGateway {
  _Supabase()
    : super(SupabaseClient('https://test-ref.supabase.co', 'test-anon-key'));

  final calls = <(String, Map<String, dynamic>?)>[];
  Object? failure;

  @override
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) async {
    if (failure case final error?) throw error;
    calls.add((name, params));
    return null;
  }
}

class _Auth extends AuthController {
  _Auth(this.status);

  final AuthStatus status;

  @override
  AuthStatus build() => status;
}

const PushNotice _notice = (
  id: 1,
  title: 'title',
  body: 'body',
  channelId: 'channel',
  channelName: 'name',
  channelDescription: 'description',
  quietStart: 0,
  quietEnd: 0,
  hidden: false,
);

const _member = AuthStatus(user: testUser, couple: CoupleLink.member);

Future<ProviderContainer> _container(
  AuthStatus auth, {
  AppData data = const AppData(),
}) async {
  final db = await openMemoryDatabase(seed: data);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(data),
      authControllerProvider.overrideWith(() => _Auth(auth)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> log;
  late _Gateway gateway;
  late _Tokens tokens;
  late PushRegistration registration;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    log = [];
    gateway = _Gateway(log);
    tokens = _Tokens(log);
    registration = PushRegistration(
      gateway,
      tokens,
      timeout: const Duration(milliseconds: 50),
    );
  });

  group('PushRegistration', () {
    test('registers, then removes the token when turned off', () async {
      await registration.apply((notice: _notice));
      await registration.apply((notice: null));

      expect(log, ['enable', 'register device', 'disable', 'remove device']);
    });

    test('keeps a token until the server removal succeeds', () async {
      await registration.apply((notice: _notice));
      tokens.failure = StateError('offline');
      await registration.unregister();
      await registration.unregister();
      tokens.failure = null;
      log.clear();

      final restarted = PushRegistration(
        gateway,
        tokens,
        timeout: const Duration(seconds: 1),
      );
      await restarted.unregister();
      await restarted.unregister();

      expect(log, ['disable', 'remove device', 'disable']);
    });

    test('a pending token that is registered again is kept', () async {
      await registration.apply((notice: _notice));
      tokens.failure = StateError('offline');
      await registration.unregister();
      tokens.failure = null;
      log.clear();

      await registration.apply((notice: _notice));
      await registration.apply((notice: _notice));

      expect(log, ['enable', 'register device', 'enable', 'register device']);
    });

    test('does nothing while the membership is unknown', () async {
      await registration.apply(null);

      expect(log, isEmpty);
    });

    test('registers nothing without a Firebase configuration', () async {
      gateway.token = null;

      await registration.apply((notice: _notice));
      await registration.unregister();

      expect(log, ['enable', 'disable']);
    });

    test('a failure or a hang never blocks later changes', () async {
      gateway.failure = PlatformException(code: 'boom');
      await registration.apply((notice: _notice));
      gateway.failure = null;
      gateway.delay = const Duration(minutes: 1);
      await registration.apply((notice: _notice));
      await registration.unregister();

      expect(log, ['disable']);
    });
  });

  group('PlatformPushGateway', () {
    const channel = MethodChannel(PlatformPushGateway.channelName);
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return 'device';
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('talks to the host on Android only', () async {
      final other = PlatformPushGateway(isAndroid: false);
      expect(await other.enable(_notice), isNull);
      expect(await other.disable(), isNull);
      expect(calls, isEmpty);

      final android = PlatformPushGateway(isAndroid: true);
      expect(await android.enable(_notice), 'device');
      expect(await android.disable(), 'device');
      expect(calls.map((call) => call.method), [
        PlatformPushGateway.enableMethod,
        PlatformPushGateway.disableMethod,
      ]);
      expect(calls.first.arguments, containsPair('body', 'body'));
    });
  });

  group('pushStateProvider', () {
    test('a member gets a notice with no content, in their language', () async {
      for (final (locale, body) in [
        ('en', 'Something is waiting for you in Lovely'),
        ('ro', 'Ceva te așteaptă în Lovely'),
      ]) {
        final container = await _container(
          _member,
          data: AppData(locale: locale),
        );
        final notice = container.read(pushStateProvider)!.notice!;

        expect(notice.body, body);
        expect(notice.id, partnerPerspectiveNotificationId);
        expect((notice.quietStart, notice.quietEnd), (22 * 60, 7 * 60));
        expect(notice.hidden, isFalse);
      }
    });

    test('discreet mode hides it from the lock screen', () async {
      final container = await _container(
        _member,
        data: const AppData(discreet: true),
      );

      expect(container.read(pushStateProvider)!.notice!.hidden, isTrue);
    });

    test('switching quiet hours or the category off is respected', () async {
      final container = await _container(_member);
      final notifier = container.read(appDataProvider.notifier);

      notifier.setQuietHoursEnabled(false);
      final notice = container.read(pushStateProvider)!.notice!;
      expect(notice.quietStart, notice.quietEnd);

      notifier.setNotificationCategory(
        NotificationCategory.perspectivesReady,
        false,
      );
      expect(container.read(pushStateProvider)!.notice, isNull);
      await notifier.pendingWrites;
    });

    test('is off when signed out or without a partner space', () async {
      for (final auth in const [
        AuthStatus(),
        AuthStatus(user: testUser, couple: CoupleLink.none),
        AuthStatus(user: testUser, couple: CoupleLink.pending),
      ]) {
        final container = await _container(auth);

        expect(container.read(pushStateProvider)!.notice, isNull);
      }
    });

    test('is undecided while the membership is looked up', () async {
      final container = await _container(const AuthStatus(user: testUser));

      expect(container.read(pushStateProvider), isNull);
    });
  });

  test('sign-out removes the token while the session still exists', () async {
    final db = await openMemoryDatabase(seed: const AppData());
    final auth = _LoggingAuth(log);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(const AppData()),
        authRepositoryProvider.overrideWithValue(auth),
        pushGatewayProvider.overrideWithValue(gateway),
        pushTokenRepositoryProvider.overrideWithValue(_Tokens(log)),
      ],
    );
    addTearDown(container.dispose);
    gateway.registered = 'device';

    await container.read(authControllerProvider.notifier).signOut();

    expect(log, ['disable', 'remove device', 'signOut']);
  });

  test('the token repository uses the token functions', () async {
    final supabase = _Supabase();
    final repository = SupabasePushTokenRepository(supabase);

    await repository.register('device');
    await repository.remove('device');

    expect(supabase.calls.map((call) => call.$1), [
      'register_push_token',
      'remove_push_token',
    ]);
    expect(supabase.calls.first.$2, {'p_token': 'device'});

    supabase.failure = const PostgrestException(message: 'no', code: '42501');
    await expectLater(
      repository.register('device'),
      throwsA(isA<AppException>()),
    );
  });
}

class _LoggingAuth extends FakeAuthRepository {
  _LoggingAuth(this.log);

  final List<String> log;

  @override
  Future<void> signOut() async => log.add('signOut');
}
