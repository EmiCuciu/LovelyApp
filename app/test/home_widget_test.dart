import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/home_widget.dart';
import 'package:lovely_app/core/invite_links.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/privacy/app_lock.dart';
import 'package:lovely_app/core/privacy/device_auth_gateway.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/auth_repository.dart';
import 'package:lovely_app/ui/day_screen.dart';

import 'auth_support.dart';
import 'test_support.dart';

final _today = DateTime(2026, 12, 29);

class _RecordingWidget implements HomeWidgetGateway {
  final List<String> snapshots = [];

  @override
  bool get isSupportedPlatform => true;

  @override
  Future<void> publish(String snapshot) async => snapshots.add(snapshot);

  final List<List<HomeWidgetPhoto>> photos = [];

  @override
  Future<void> publishPhotos({
    required String locale,
    required String placeholder,
    required List<HomeWidgetPhoto> photos,
  }) async => this.photos.add(photos);

  Map<dynamic, dynamic> get lastDays =>
      (jsonDecode(snapshots.last) as Map<String, dynamic>)['days'] as Map;
}

class _FixedAccount extends AuthController {
  _FixedAccount(this.status);

  final AuthStatus status;

  @override
  AuthStatus build() => status;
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

  group('photo widget', () {
    MemoryEntry photo(
      String id, {
      String day = '2026-12-01',
      Visibility visibility = Visibility.shared,
      EntryKind kind = EntryKind.note,
      String authorId = 'me',
      String? revealDate,
      bool visibleToPartner = true,
      DateTime? deletedAt,
    }) => MemoryEntry(
      id: id,
      day: day,
      authorId: authorId,
      kind: kind,
      visibility: visibility,
      title: 'secret words',
      body: 'note body',
      revealDate: revealDate,
      capsuleVisibleToPartner: visibleToPartner,
      photos: [mediaRef(id)],
      deletedAt: deletedAt,
      createdAt: _today,
    );

    String build(AppData data, {bool hidden = false}) => buildHomeWidgetPhotos(
      data,
      today: _today,
      hidden: hidden,
      currentUserId: 'me',
      l10n: notificationsLocalizations('en'),
    );

    List<dynamic> picked(String snapshot) =>
        (jsonDecode(snapshot) as Map<String, dynamic>)['photos'] as List;

    test('names only shared, revealed photos of the current couple', () {
      final snapshot = build(
        AppData(
          profiles: const [Profile(id: 'ex', former: true)],
          entries: [
            photo('kept'),
            for (final visibility in Visibility.values)
              if (visibility != Visibility.shared)
                photo(
                  visibility.name,
                  day: '2026-12-02',
                  visibility: visibility,
                ),
            photo('deleted', day: '2026-12-03', deletedAt: _today),
            photo(
              'unrevealed',
              day: '2026-12-04',
              kind: EntryKind.capsule,
              revealDate: '2027-06-01',
            ),
            photo(
              'hidden-capsule',
              day: '2026-12-05',
              kind: EntryKind.capsule,
              revealDate: '2026-01-01',
              visibleToPartner: false,
            ),
            photo('former', day: '2026-12-06', authorId: 'ex'),
          ],
        ),
      );

      expect(picked(snapshot), [
        ['2026-12-01', 'kept'],
      ]);
      expect(snapshot, isNot(contains('secret words')));
      expect(snapshot, isNot(contains('note body')));
    });

    test('keeps one photo of a few days, and none when hidden', () {
      final data = AppData(
        entries: [
          for (var day = 1; day <= 20; day++)
            for (final copy in ['a', 'b'])
              photo(
                '$day$copy',
                day: '2026-11-${day.toString().padLeft(2, '0')}',
              ),
        ],
      );

      final photos = picked(build(data));

      expect(photos, hasLength(homeWidgetPhotoCount));
      expect({for (final item in photos) (item as List).first}, hasLength(12));
      expect(build(data), build(data));
      expect(picked(build(data, hidden: true)), isEmpty);
    });

    for (final (name, signedIn, couple, shown) in [
      ('a member', true, CoupleLink.member, true),
      ('a pending member', true, CoupleLink.pending, false),
      ('no couple', true, CoupleLink.none, false),
      ('signed out', false, CoupleLink.unknown, false),
      ('the couple still unknown', true, CoupleLink.unknown, null),
    ]) {
      test('with $name the photos are shown: $shown', () async {
        final data = AppData(entries: [photo('kept', authorId: '')]);
        final db = await openMemoryDatabase(seed: data);
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            clockProvider.overrideWithValue(() => _today),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            authControllerProvider.overrideWith(
              () => _FixedAccount(
                AuthStatus(
                  user: signedIn ? const AuthUser(id: 'me', email: 'e') : null,
                  couple: couple,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final snapshot = container.read(homeWidgetPhotosProvider);

        expect(snapshot == null ? null : picked(snapshot).isNotEmpty, shown);
      });
    }

    for (final current in [true, false]) {
      test(
        'clears the copies first, then sends current ones: $current',
        () async {
          final widget = _RecordingWidget();

          await publishHomeWidgetPhotos(
            build(
              AppData(
                entries: [
                  photo('kept'),
                  photo('broken', day: '2026-12-02'),
                  photo('missing', day: '2026-12-03'),
                ],
              ),
            ),
            gateway: widget,
            load: (id) async => switch (id) {
              'kept' => Uint8List.fromList([1]),
              'broken' => throw StateError('offline'),
              _ => null,
            },
            isCurrent: () => current,
          );

          expect(widget.photos.first, isEmpty);
          expect(widget.photos, hasLength(current ? 2 : 1));
          if (current) expect(widget.photos.last.single.day, '2026-12-01');
        },
      );
    }

    test('reads the day of a widget link only', () {
      Uri uri(String value) => Uri.parse(value);

      expect(
        homeWidgetDay(uri('com.lovely.lovelyapp://day/2026-12-01')),
        '2026-12-01',
      );
      expect(homeWidgetDay(uri('com.lovely.lovelyapp://day/x')), isNull);
      expect(homeWidgetDay(uri('com.lovely.lovelyapp://invite/1')), isNull);
      expect(homeWidgetDay(uri('https://day/2026-12-01')), isNull);
    });

    testWidgets('a widget link opens its day', (tester) async {
      await mockPreferences();
      final links = StreamController<Uri>();
      addTearDown(links.close);
      final data = AppData.seed().copyWith(welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            clockProvider.overrideWithValue(() => _today),
            incomingLinksProvider.overrideWithValue(links.stream),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();

      links.add(Uri.parse('com.lovely.lovelyapp://day/2026-12-01'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<DayScreen>(find.byType(DayScreen)).day,
        '2026-12-01',
      );
    });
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

    test('sends the photo copies', () async {
      handle((call) async {
        calls.add(call);
        return null;
      });

      await PlatformHomeWidgetGateway(isAndroid: true).publishPhotos(
        locale: 'ro',
        placeholder: 'none',
        photos: [(day: '2026-12-01', bytes: Uint8List(1))],
      );

      expect(
        calls.single.method,
        PlatformHomeWidgetGateway.publishPhotosMethod,
      );
      expect((calls.single.arguments as Map)['locale'], 'ro');
      expect((calls.single.arguments as Map)['photos'], hasLength(1));
    });

    test('a failing or missing host does not throw', () async {
      final gateway = PlatformHomeWidgetGateway(isAndroid: true);
      await expectLater(gateway.publish('a'), completes);

      handle((call) async => throw PlatformException(code: 'boom'));
      await expectLater(gateway.publish('a'), completes);
    });
  });
}
