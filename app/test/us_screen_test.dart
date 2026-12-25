import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/repositories/couple_profile_repository.dart';
import 'package:lovely_app/data/repositories/couple_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:lovely_app/ui/us_cards.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

final _l10n = AppLocalizationsEn();

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpx'
  'mwAAAABJRU5ErkJggg==',
);

class _FakeCouples implements CoupleRepository {
  final left = <String>[];
  AppErrorCode? failure;

  @override
  Future<void> leaveCouple(String coupleId) async {
    if (failure case final code?) throw AppException(code);
    left.add(coupleId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<(ProviderContainer, AppDatabase, _FakeCouples, List<String>)> _pump(
  WidgetTester tester,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: true);
  final db = await openMemoryDatabase(seed: data);
  final auth = FakeAuthRepository()..coupleId = testCoupleId;
  final couples = _FakeCouples();
  final exports = <String>[];
  await SyncAccount(
    db,
  ).confirm(const SyncSession(userId: testUserId, coupleId: testCoupleId));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        authRepositoryProvider.overrideWithValue(auth),
        coupleRepositoryProvider.overrideWithValue(couples),
        avatarPickerProvider.overrideWithValue(() async => _png),
        appVersionProvider.overrideWith((ref) => '9.9.9'),
        exportSaverProvider.overrideWithValue((content, data, onMissing) async {
          exports.add(content);
          return null;
        }),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  auth.emit(testUser);
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/us');
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LovelyApp)),
  );
  return (container, db, couples, exports);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<Set<String>> _queuedTypes(
  ProviderContainer container,
  AppDatabase db,
) async {
  await container.read(appDataProvider.notifier).pendingWrites;
  return {
    for (final operation in await SyncQueueRepository(db).pending())
      operation.entityType,
  };
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('the profile form saves name, photo and language', (
    tester,
  ) async {
    final (container, db, _, _) = await _pump(tester);

    await _tap(tester, find.byKey(const ValueKey('saveProfile')));
    expect(find.text(_l10n.profileNameRequired), findsOneWidget);

    await tester.enterText(_field(_l10n.profileName), ' Emi ');
    await _tap(tester, find.byKey(const ValueKey('saveProfile')));
    await _tap(tester, find.text(_l10n.changeAvatar));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'RO'));

    final profile = container.read(currentProfileProvider)!;
    expect(profile.displayName, 'Emi');
    expect(profile.avatar, base64Encode(_png));
    expect(profile.locale, 'ro');
    expect(container.read(localeProvider), const Locale('ro'));
    expect(await _queuedTypes(container, db), contains('profile'));
  });

  testWidgets('the couple form validates the timezone and saves', (
    tester,
  ) async {
    final (container, db, _, _) = await _pump(tester);

    await tester.enterText(_field(_l10n.coupleTimezone), 'Mars/Base');
    await _tap(tester, find.byKey(const ValueKey('saveCouple')));
    expect(find.text(_l10n.timezoneInvalid), findsOneWidget);

    await tester.enterText(_field(_l10n.coupleName), 'Us two');
    await tester.enterText(_field(_l10n.coupleTimezone), 'Europe/Bucharest');
    await _tap(tester, find.byKey(const ValueKey('saveCouple')));

    expect(await _queuedTypes(container, db), contains('couple'));
    final repository = CoupleProfileRepository(db);
    expect(await repository.name(), 'Us two');
    expect(await repository.timezone(), 'Europe/Bucharest');
  });

  testWidgets('leaving needs confirmation and keeps memories', (tester) async {
    final (container, db, couples, exports) = await _pump(tester);
    container.read(appDataProvider.notifier).setAnniversaryDate('2020-01-02');
    final before = (await EntriesRepository(db).all()).length;
    final leave = find.widgetWithText(OutlinedButton, _l10n.leaveSpace);

    await _tap(tester, leave);
    await _tap(tester, find.text(_l10n.cancel));
    await _tap(tester, leave);
    await _tap(tester, find.text(_l10n.exportFirst));
    expect(couples.left, isEmpty);
    expect(exports, hasLength(1));

    couples.failure = AppErrorCode.backendUnreachable;
    await _tap(tester, leave);
    await _tap(tester, find.byKey(const ValueKey('confirmLeave')));
    expect(container.read(authControllerProvider).couple, CoupleLink.member);

    couples.failure = null;
    await _tap(tester, leave);
    await _tap(tester, find.byKey(const ValueKey('confirmLeave')));

    expect(couples.left, [testCoupleId]);
    expect(container.read(authControllerProvider).couple, CoupleLink.none);
    expect(await SyncAccount(db).coupleId(), isNull);
    expect((await EntriesRepository(db).all()).length, before);
    expect(container.read(appDataProvider).anniversaryDate, isNull);
    final queued = await SyncQueueRepository(db).pending();
    expect(
      keptOnDeviceIds(queued),
      containsAll((await EntriesRepository(db).all()).map((e) => e.id)),
    );
    expect(leave, findsNothing);
  });

  testWidgets('about shows the version and licences', (tester) async {
    await _pump(tester);

    expect(find.text(_l10n.aboutVersion('9.9.9')), findsOneWidget);
    await _tap(tester, find.text(_l10n.licences));
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
