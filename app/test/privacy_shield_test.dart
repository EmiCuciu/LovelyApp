import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/privacy/privacy_shield.dart';
import 'package:lovely_app/core/privacy/screen_privacy_gateway.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';

import 'test_support.dart';

class _RecordingGateway implements ScreenPrivacyGateway {
  final List<bool> calls = [];

  @override
  Future<void> setContentProtected(bool protected) async =>
      calls.add(protected);
}

const _shieldKey = ValueKey('privacy-shield');

Future<ProviderContainer> _pumpShield(
  WidgetTester tester, {
  required bool discreet,
  required _RecordingGateway gateway,
  required TargetPlatform platform,
}) async {
  final data = AppData.seed().copyWith(discreet: discreet);
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        screenPrivacyGatewayProvider.overrideWithValue(gateway),
      ],
      child: MaterialApp(
        home: PrivacyShield(platform: platform, child: const Text('private')),
      ),
    ),
  );
  return ProviderScope.containerOf(tester.element(find.byType(PrivacyShield)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('shouldShieldContent', () {
    for (final lifecycle in AppLifecycleState.values) {
      test('desktop discreet $lifecycle', () {
        expect(
          shouldShieldContent(
            discreet: true,
            lifecycle: lifecycle,
            platform: TargetPlatform.windows,
          ),
          lifecycle != AppLifecycleState.resumed,
        );
      });
    }

    test('never shields when discreet is off', () {
      expect(
        shouldShieldContent(
          discreet: false,
          lifecycle: AppLifecycleState.inactive,
          platform: TargetPlatform.windows,
        ),
        isFalse,
      );
    });

    test('never shields on Android, which uses the secure flag', () {
      expect(
        shouldShieldContent(
          discreet: true,
          lifecycle: AppLifecycleState.inactive,
          platform: TargetPlatform.android,
        ),
        isFalse,
      );
    });
  });

  group('PrivacyShield', () {
    testWidgets('blurs the content on Windows when focus is lost', (
      tester,
    ) async {
      final gateway = _RecordingGateway();
      await _pumpShield(
        tester,
        discreet: true,
        gateway: gateway,
        platform: TargetPlatform.windows,
      );
      expect(find.byKey(_shieldKey), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(_shieldKey), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(_shieldKey), findsNothing);
    });

    testWidgets('does not blur when discreet mode is off', (tester) async {
      final gateway = _RecordingGateway();
      await _pumpShield(
        tester,
        discreet: false,
        gateway: gateway,
        platform: TargetPlatform.windows,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(_shieldKey), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('applies the secure flag at start and when the mode changes', (
      tester,
    ) async {
      final gateway = _RecordingGateway();
      final container = await _pumpShield(
        tester,
        discreet: true,
        gateway: gateway,
        platform: TargetPlatform.android,
      );
      expect(gateway.calls, [true]);

      container.read(appDataProvider.notifier).setDiscreet(false);
      await tester.pump();
      expect(gateway.calls, [true, false]);

      container.read(appDataProvider.notifier).setDiscreet(true);
      await tester.pump();
      expect(gateway.calls, [true, false, true]);
    });
  });

  group('PlatformScreenPrivacyGateway', () {
    const channel = MethodChannel(PlatformScreenPrivacyGateway.channelName);
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('sends the secure flag to the Android channel', () async {
      final gateway = PlatformScreenPrivacyGateway(
        channel: channel,
        isAndroid: true,
      );
      await gateway.setContentProtected(true);
      await gateway.setContentProtected(false);
      expect(calls.map((call) => call.method), [
        PlatformScreenPrivacyGateway.setSecureMethod,
        PlatformScreenPrivacyGateway.setSecureMethod,
      ]);
      expect(calls.map((call) => call.arguments), [true, false]);
    });

    test('swallows platform and missing plugin errors', () async {
      for (final error in <Exception>[
        PlatformException(code: 'failed'),
        MissingPluginException(),
      ]) {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async => throw error);
        final gateway = PlatformScreenPrivacyGateway(
          channel: channel,
          isAndroid: true,
        );
        await gateway.setContentProtected(true);
      }
    });

    test('does nothing outside Android', () async {
      final gateway = PlatformScreenPrivacyGateway(
        channel: channel,
        isAndroid: false,
      );
      await gateway.setContentProtected(true);
      expect(calls, isEmpty);
    });
  });
}
