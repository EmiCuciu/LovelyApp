import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/privacy/app_lock.dart';
import 'package:lovely_app/core/privacy/device_auth_gateway.dart';
import 'package:lovely_app/core/privacy/screen_privacy_gateway.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/ui/app_lock_gate.dart';
import 'package:lovely_app/ui/app_lock_setting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

class _FakeAuth implements DeviceAuthGateway {
  _FakeAuth([this.result = DeviceAuthResult.failed]);

  DeviceAuthResult result;
  Completer<DeviceAuthResult>? pending;
  final List<DeviceAuthPrompt> prompts = [];

  @override
  bool isSupportedPlatform = true;

  @override
  Future<DeviceAuthResult> authenticate(DeviceAuthPrompt prompt) {
    prompts.add(prompt);
    return pending?.future ?? Future.value(result);
  }
}

class _RecordingPrivacy implements ScreenPrivacyGateway {
  final List<bool> calls = [];

  @override
  Future<void> setContentProtected(bool protected) async =>
      calls.add(protected);
}

class _FakeLocalAuthentication implements LocalAuthentication {
  bool verified = true;
  bool supported = true;
  Object? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #authenticate) {
      final failure = error;
      return failure == null
          ? Future<bool>.value(verified)
          : Future<bool>.error(failure);
    }
    if (invocation.memberName == #isDeviceSupported) {
      return Future<bool>.value(supported);
    }
    return super.noSuchMethod(invocation);
  }
}

const _prompt = (reason: 'r', title: 't', hint: 'h', cancel: 'c');

var _now = DateTime(2026, 12, 29, 12);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required _FakeAuth auth,
  AppLockTimeout? timeout,
  TargetPlatform platform = TargetPlatform.android,
  Widget child = const Scaffold(body: Text('private')),
  Locale locale = const Locale('en'),
}) async {
  SharedPreferences.setMockInitialValues({
    if (timeout != null) appLockKey: timeout.duration.inSeconds,
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceAuthGatewayProvider.overrideWithValue(auth),
        initialAppLockProvider.overrideWithValue(timeout),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, app) => AppLockGate(platform: platform, child: app!),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(AppLockGate)));
}

Future<void> _lifecycle(WidgetTester tester, AppLifecycleState state) async {
  tester.binding.handleAppLifecycleStateChanged(state);
  await tester.pumpAndSettle();
}

Future<void> _awayFor(WidgetTester tester, Duration duration) async {
  await _lifecycle(tester, AppLifecycleState.inactive);
  await _lifecycle(tester, AppLifecycleState.hidden);
  _now = _now.add(duration);
  await _lifecycle(tester, AppLifecycleState.inactive);
  await _lifecycle(tester, AppLifecycleState.resumed);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _now = DateTime(2026, 12, 29, 12));

  group('readAppLockTimeout', () {
    for (final (stored, expected) in [
      (null, null),
      (300, AppLockTimeout.fiveMinutes),
      (12345, AppLockTimeout.immediately),
    ]) {
      test('reads $stored as $expected', () async {
        final preferences = await mockPreferences({appLockKey: ?stored});
        expect(readAppLockTimeout(preferences), expected);
      });
    }
  });

  testWidgets('shows the content without a prompt when the lock is off', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await _pump(tester, auth: auth);
    await _awayFor(tester, const Duration(days: 1));
    expect(find.text('private'), findsOneWidget);
    expect(auth.prompts, isEmpty);
  });

  testWidgets('starts locked, prompts once and keeps a retry button', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await _pump(tester, auth: auth, timeout: AppLockTimeout.fifteenMinutes);
    expect(find.text('private'), findsNothing);
    expect(auth.prompts.length, 1);

    await _lifecycle(tester, AppLifecycleState.inactive);
    await _lifecycle(tester, AppLifecycleState.resumed);
    await _awayFor(tester, const Duration(hours: 1));
    expect(auth.prompts.length, 1);
    expect(find.text('private'), findsNothing);

    auth.result = DeviceAuthResult.success;
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('private'), findsOneWidget);
    expect(find.byType(AppLockScreen), findsNothing);
  });

  testWidgets('locks again only after the chosen time away', (tester) async {
    final auth = _FakeAuth(DeviceAuthResult.success);
    await _pump(tester, auth: auth, timeout: AppLockTimeout.fiveMinutes);

    await _awayFor(tester, const Duration(minutes: 4));
    expect(find.text('private'), findsOneWidget);
    expect(auth.prompts.length, 1);

    auth.result = DeviceAuthResult.failed;
    await _awayFor(tester, const Duration(minutes: 5));
    expect(find.text('private'), findsNothing);
    expect(auth.prompts.length, 2);
  });

  testWidgets('locks when the clock moved backwards', (tester) async {
    final auth = _FakeAuth(DeviceAuthResult.success);
    await _pump(tester, auth: auth, timeout: AppLockTimeout.fiveMinutes);
    auth.result = DeviceAuthResult.failed;
    await _awayFor(tester, const Duration(hours: -1));
    expect(find.text('private'), findsNothing);
  });

  testWidgets('locks while still in the background', (tester) async {
    final auth = _FakeAuth(DeviceAuthResult.success);
    await _pump(
      tester,
      auth: auth,
      timeout: AppLockTimeout.oneMinute,
      platform: TargetPlatform.windows,
    );
    await _lifecycle(tester, AppLifecycleState.inactive);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('private'), findsNothing);
    expect(auth.prompts.length, 1);
    await _lifecycle(tester, AppLifecycleState.resumed);
  });

  testWidgets('a lost focus locks on Windows but not on Android', (
    tester,
  ) async {
    for (final (platform, visible) in [
      (TargetPlatform.android, findsOneWidget),
      (TargetPlatform.windows, findsNothing),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      final auth = _FakeAuth(DeviceAuthResult.success);
      await _pump(
        tester,
        auth: auth,
        timeout: AppLockTimeout.immediately,
        platform: platform,
      );
      auth.result = DeviceAuthResult.failed;
      await _lifecycle(tester, AppLifecycleState.inactive);
      expect(find.text('private'), visible);
      await _lifecycle(tester, AppLifecycleState.resumed);
    }
  });

  testWidgets('the focus taken by the prompt does not lock again', (
    tester,
  ) async {
    final auth = _FakeAuth()..pending = Completer();
    await _pump(
      tester,
      auth: auth,
      timeout: AppLockTimeout.immediately,
      platform: TargetPlatform.windows,
    );
    await _lifecycle(tester, AppLifecycleState.inactive);
    auth.pending!.complete(DeviceAuthResult.success);
    await tester.pumpAndSettle();
    await _lifecycle(tester, AppLifecycleState.resumed);
    expect(find.text('private'), findsOneWidget);
    expect(auth.prompts.length, 1);
  });

  testWidgets('no second prompt after a confirmed change went away', (
    tester,
  ) async {
    final auth = _FakeAuth(DeviceAuthResult.success);
    final container = await _pump(
      tester,
      auth: auth,
      timeout: AppLockTimeout.immediately,
    );
    auth.pending = Completer();
    final change = container
        .read(appLockProvider.notifier)
        .change(AppLockTimeout.oneMinute, _prompt);
    await _lifecycle(tester, AppLifecycleState.inactive);
    await _lifecycle(tester, AppLifecycleState.hidden);
    auth.pending!.complete(DeviceAuthResult.success);
    await change;
    await _lifecycle(tester, AppLifecycleState.inactive);
    await _lifecycle(tester, AppLifecycleState.resumed);
    expect(find.text('private'), findsOneWidget);
    expect(auth.prompts.length, 2);
  });

  testWidgets('keeps unsaved input across a lock', (tester) async {
    final auth = _FakeAuth(DeviceAuthResult.success);
    await _pump(
      tester,
      auth: auth,
      timeout: AppLockTimeout.immediately,
      child: const Scaffold(body: TextField()),
    );
    await tester.enterText(find.byType(TextField), 'draft');
    await _awayFor(tester, Duration.zero);
    expect(find.text('draft'), findsOneWidget);
  });

  testWidgets('a device without a screen lock can continue and turn it off', (
    tester,
  ) async {
    final auth = _FakeAuth(DeviceAuthResult.unavailable);
    final container = await _pump(
      tester,
      auth: auth,
      timeout: AppLockTimeout.oneMinute,
    );
    expect(find.text('private'), findsNothing);

    await tester.tap(find.text('Turn off app lock and continue'));
    await tester.pumpAndSettle();
    expect(auth.prompts.length, 2);
    expect(find.text('private'), findsOneWidget);
    expect(container.read(appLockProvider).enabled, isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt(appLockKey), isNull);
  });

  for (final (answer, visible) in [
    (DeviceAuthResult.success, findsOneWidget),
    (DeviceAuthResult.failed, findsNothing),
  ]) {
    testWidgets('keeps the lock on when verification answers $answer again', (
      tester,
    ) async {
      final auth = _FakeAuth(DeviceAuthResult.unavailable);
      final container = await _pump(
        tester,
        auth: auth,
        timeout: AppLockTimeout.oneMinute,
      );
      auth.result = answer;
      await tester.tap(find.text('Turn off app lock and continue'));
      await tester.pumpAndSettle();
      expect(find.text('private'), visible);
      expect(container.read(appLockProvider).enabled, isTrue);
      expect(container.read(appLockProvider).cannotVerify, isFalse);
    });
  }

  for (final timeout in [
    AppLockTimeout.immediately,
    AppLockTimeout.oneMinute,
  ]) {
    testWidgets('locks $timeout if focus never returns after the prompt', (
      tester,
    ) async {
      final auth = _FakeAuth()..pending = Completer();
      await _pump(
        tester,
        auth: auth,
        timeout: timeout,
        platform: TargetPlatform.windows,
      );
      await _lifecycle(tester, AppLifecycleState.inactive);
      auth.pending!.complete(DeviceAuthResult.success);
      await tester.pumpAndSettle();
      expect(find.text('private'), findsOneWidget);

      await tester.pump(
        timeout.duration > focusReturnGrace
            ? timeout.duration
            : focusReturnGrace,
      );
      expect(find.text('private'), findsNothing);
      await _lifecycle(tester, AppLifecycleState.resumed);
    });
  }

  testWidgets('the lock screen is translated', (tester) async {
    await _pump(
      tester,
      auth: _FakeAuth(),
      timeout: AppLockTimeout.immediately,
      locale: const Locale('ro'),
    );
    expect(find.text('Deblochează'), findsOneWidget);
    expect(find.text('Blocat'), findsOneWidget);
  });

  group('setting', () {
    Future<void> choose(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const ValueKey('appLockTimeout')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    const screen = Scaffold(body: AppLockSetting());

    testWidgets('is saved only after the owner is verified', (tester) async {
      final auth = _FakeAuth();
      final container = await _pump(tester, auth: auth, child: screen);
      final preferences = await SharedPreferences.getInstance();

      await choose(tester, 'Lock after 5 minutes');
      expect(container.read(appLockProvider).timeout, isNull);

      auth.result = DeviceAuthResult.success;
      await choose(tester, 'Lock after 5 minutes');
      expect(preferences.getInt(appLockKey), 300);
      expect(container.read(appLockProvider).locked, isFalse);

      auth.result = DeviceAuthResult.failed;
      await choose(tester, 'Off');
      expect(preferences.getInt(appLockKey), 300);

      auth.result = DeviceAuthResult.success;
      await choose(tester, 'Off');
      expect(preferences.getInt(appLockKey), isNull);
    });

    testWidgets('explains why it cannot be turned on', (tester) async {
      final auth = _FakeAuth(DeviceAuthResult.unavailable);
      final container = await _pump(tester, auth: auth, child: screen);
      await choose(tester, 'Lock immediately');
      expect(container.read(appLockProvider).enabled, isFalse);
      expect(
        find.text(
          'Set up a screen lock or Windows Hello on this device first.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('is hidden where the platform cannot verify', (tester) async {
      await _pump(
        tester,
        auth: _FakeAuth()..isSupportedPlatform = false,
        child: screen,
      );
      expect(find.text('App lock'), findsNothing);
    });
  });

  testWidgets(
    'a deep link route stays behind the lock and recents stay blank',
    (tester) async {
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      final privacy = _RecordingPrivacy();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            initialAppLockProvider.overrideWithValue(AppLockTimeout.oneMinute),
            deviceAuthGatewayProvider.overrideWithValue(_FakeAuth()),
            screenPrivacyGatewayProvider.overrideWithValue(privacy),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LovelyApp)),
      );

      container.read(routerProvider).go('/journal');
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('Private journal'), findsNothing);
      expect(privacy.calls, [true]);
    },
  );

  group('the running app', () {
    late _FakeAuth auth;
    late _RecordingPrivacy privacy;

    Future<ProviderContainer> start(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({appLockKey: 60});
      auth = _FakeAuth(DeviceAuthResult.success);
      privacy = _RecordingPrivacy();
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            initialAppLockProvider.overrideWithValue(AppLockTimeout.oneMinute),
            clockProvider.overrideWithValue(() => _now),
            deviceAuthGatewayProvider.overrideWithValue(auth),
            screenPrivacyGatewayProvider.overrideWithValue(privacy),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();
      auth.result = DeviceAuthResult.failed;
      return ProviderScope.containerOf(tester.element(find.byType(LovelyApp)));
    }

    Future<void> unlock(WidgetTester tester) async {
      auth.result = DeviceAuthResult.success;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
    }

    Future<void> pressCtrlN(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testWidgets('system back cannot close a sheet behind the lock', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);
      await start(tester);
      await pressCtrlN(tester);
      expect(find.byType(AddSheet), findsOneWidget);
      await _awayFor(tester, const Duration(minutes: 1));
      expect(find.byType(AddSheet), findsNothing);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      await unlock(tester);
      expect(find.byType(AddSheet), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('keyboard shortcuts do nothing while locked', (tester) async {
      await start(tester);
      await _awayFor(tester, const Duration(minutes: 1));
      await pressCtrlN(tester);
      await unlock(tester);
      expect(find.byType(AddSheet), findsNothing);

      await pressCtrlN(tester);
      expect(find.byType(AddSheet), findsOneWidget);
    });

    testWidgets('keyboard shortcuts work again after a later lock', (
      tester,
    ) async {
      await start(tester);
      await _awayFor(tester, const Duration(minutes: 1));
      await unlock(tester);
      await pressCtrlN(tester);
      expect(find.byType(AddSheet), findsOneWidget);
    });

    testWidgets('an open dialog stays hidden and cannot be dismissed', (
      tester,
    ) async {
      await start(tester);
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(Scaffold).first),
          builder: (_) => const AlertDialog(content: Text('secret dialog')),
        ),
      );
      await tester.pumpAndSettle();
      await _awayFor(tester, const Duration(minutes: 1));
      expect(find.text('secret dialog'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await unlock(tester);
      expect(find.text('secret dialog'), findsOneWidget);
    });

    testWidgets('turning the lock off clears the secure flag', (tester) async {
      final container = await start(tester);
      expect(privacy.calls, [true]);
      auth.result = DeviceAuthResult.success;
      await container.read(appLockProvider.notifier).change(null, _prompt);
      await tester.pumpAndSettle();
      expect(privacy.calls, [true, false]);
    });
  });

  group('PlatformDeviceAuthGateway', () {
    Future<DeviceAuthResult> run(_FakeLocalAuthentication auth) =>
        PlatformDeviceAuthGateway(
          auth: auth,
          isSupported: true,
        ).authenticate(_prompt);

    test('maps the answer of the prompt', () async {
      final auth = _FakeLocalAuthentication();
      expect(await run(auth), DeviceAuthResult.success);
      auth.verified = false;
      expect(await run(auth), DeviceAuthResult.failed);
    });

    test('stays closed on a cancel or lockout', () async {
      for (final code in [
        LocalAuthExceptionCode.userCanceled,
        LocalAuthExceptionCode.temporaryLockout,
        LocalAuthExceptionCode.biometricLockout,
      ]) {
        final auth = _FakeLocalAuthentication()
          ..supported = false
          ..error = LocalAuthException(code: code);
        expect(await run(auth), DeviceAuthResult.failed);
      }
    });

    test('is unavailable only when nothing can verify', () async {
      final auth = _FakeLocalAuthentication()
        ..error = const LocalAuthException(
          code: LocalAuthExceptionCode.noCredentialsSet,
        );
      expect(await run(auth), DeviceAuthResult.failed);
      auth.supported = false;
      expect(await run(auth), DeviceAuthResult.unavailable);
    });
  });
}
