import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/home_widget.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/privacy/app_lock.dart';
import 'package:lovely_app/core/privacy/device_auth_gateway.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';

import 'test_support.dart';

final _today = DateTime(2026, 12, 29);

class _RecordingWidget implements HomeWidgetGateway {
  final List<String> snapshots = [];

  @override
  bool get isSupportedPlatform => true;

  @override
  Future<void> publish(String snapshot) async => snapshots.add(snapshot);

  Map<dynamic, dynamic> get lastDays =>
      (jsonDecode(snapshots.last) as Map<String, dynamic>)['days'] as Map;
}

class _VerifiedOwner implements DeviceAuthGateway {
  @override
  bool get isSupportedPlatform => true;

  @override
  Future<DeviceAuthResult> authenticate(DeviceAuthPrompt prompt) async =>
      DeviceAuthResult.success;
}

MemoryEntry _entry(
  String day, {
  String title = 'secret words',
  String? titleKey,
  EntryKind kind = EntryKind.milestone,
  Visibility visibility = Visibility.shared,
  String recurrence = 'none',
  DateTime? deletedAt,
}) => MemoryEntry(
  id: '$day-${kind.name}-${visibility.name}',
  day: day,
  kind: kind,
  title: title,
  titleKey: titleKey,
  body: 'note body',
  visibility: visibility,
  recurrence: recurrence,
  deletedAt: deletedAt,
  createdAt: _today,
);

Map<String, dynamic> _snapshot(
  AppData data, {
  bool hidden = false,
  String locale = 'en',
}) =>
    jsonDecode(
          buildHomeWidgetSnapshot(
            data,
            today: _today,
            hidden: hidden,
            currentUserId: 'me',
            l10n: notificationsLocalizations(locale),
          ),
        )
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('counts down to the nearest milestone without its typed title', () {
    final snapshot = _snapshot(
      AppData(entries: [_entry('2027-01-10'), _entry('2027-01-01')]),
    );
    final days = snapshot['days'] as Map<String, dynamic>;

    expect(days, hasLength(homeWidgetHorizonDays));
    expect(days['2026-12-29'], ['3 days', 'A special date']);
    expect(days['2027-01-01'], ['Today', 'A special date']);
    expect(days['2027-01-02'], ['8 days', 'A special date']);
    expect(days['2027-01-11'], ['Lovely', 'No upcoming dates']);
    expect(jsonEncode(snapshot), isNot(contains('secret words')));
    expect(jsonEncode(snapshot), isNot(contains('note body')));
  });

  test('names the anniversary and speaks Romanian', () {
    final days =
        _snapshot(
              const AppData(anniversaryDate: '2020-12-31'),
              locale: 'ro',
            )['days']
            as Map<String, dynamic>;

    expect(days['2026-12-29'], ['2 zile', 'Aniversarea noastră']);
  });

  test('ignores everything that is not a shared milestone', () {
    final days =
        _snapshot(
              AppData(
                entries: [
                  for (final visibility in Visibility.values)
                    if (visibility != Visibility.shared)
                      _entry('2027-01-01', visibility: visibility),
                  _entry('2027-01-02', kind: EntryKind.capsule),
                  _entry('2027-01-03', kind: EntryKind.note),
                  _entry('2027-01-04', deletedAt: _today),
                ],
              ),
            )['days']
            as Map<String, dynamic>;

    expect(days['2026-12-29'], ['Lovely', 'No upcoming dates']);
  });

  test('a hidden snapshot holds no dates', () {
    final snapshot = _snapshot(
      const AppData(anniversaryDate: '2020-12-31'),
      hidden: true,
    );

    expect(snapshot['days'], isEmpty);
    expect(snapshot['fallback'], ['Lovely', 'Hidden for privacy']);
  });

  for (final (name, discreet, lock, hidden) in [
    ('neither', false, null, false),
    ('discreet mode', true, null, true),
    ('the app lock', false, AppLockTimeout.fiveMinutes, true),
  ]) {
    test('with $name the published dates are hidden: $hidden', () async {
      final data = AppData(anniversaryDate: '2020-12-31', discreet: discreet);
      final db = await openMemoryDatabase(seed: data);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          initialAppLockProvider.overrideWithValue(lock),
          clockProvider.overrideWithValue(() => _today),
        ],
      );
      addTearDown(container.dispose);

      final snapshot =
          jsonDecode(container.read(homeWidgetSnapshotProvider))
              as Map<String, dynamic>;

      expect((snapshot['days'] as Map).isEmpty, hidden);
    });
  }

  testWidgets('the running app hides the dates once privacy is turned on', (
    tester,
  ) async {
    await mockPreferences();
    final widget = _RecordingWidget();
    final data = AppData.seed().copyWith(welcomeSeen: true);
    final db = await openMemoryDatabase(seed: data);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          clockProvider.overrideWithValue(() => _today),
          homeWidgetGatewayProvider.overrideWithValue(widget),
          deviceAuthGatewayProvider.overrideWithValue(_VerifiedOwner()),
        ],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LovelyApp)),
    );
    final appData = container.read(appDataProvider.notifier);
    expect(widget.lastDays, isNotEmpty);

    appData.setDiscreet(true);
    await tester.pumpAndSettle();
    expect(widget.lastDays, isEmpty);

    appData.setDiscreet(false);
    await tester.pumpAndSettle();
    expect(widget.lastDays, isNotEmpty);

    await container.read(appLockProvider.notifier).change(
      AppLockTimeout.oneMinute,
      (reason: 'r', title: 't', hint: 'h', cancel: 'c'),
    );
    await tester.pumpAndSettle();
    expect(widget.lastDays, isEmpty);
  });

  group('PlatformHomeWidgetGateway', () {
    const channel = MethodChannel(PlatformHomeWidgetGateway.channelName);
    final calls = <MethodCall>[];

    void handle(Future<Object?> Function(MethodCall call)? handler) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, handler);

    setUp(calls.clear);
    tearDown(() => handle(null));

    test('sends the snapshot on Android only', () async {
      handle((call) async {
        calls.add(call);
        return null;
      });

      await PlatformHomeWidgetGateway(isAndroid: false).publish('a');
      await PlatformHomeWidgetGateway(isAndroid: true).publish('b');

      expect(calls.single.method, PlatformHomeWidgetGateway.publishMethod);
      expect(calls.single.arguments, 'b');
    });

    test('a failing or missing host does not throw', () async {
      final gateway = PlatformHomeWidgetGateway(isAndroid: true);
      await expectLater(gateway.publish('a'), completes);

      handle((call) async => throw PlatformException(code: 'boom'));
      await expectLater(gateway.publish('a'), completes);
    });
  });
}
