import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/auth_config.dart';
import 'package:lovely_app/core/device.dart';
import 'package:lovely_app/core/invite_links.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/repositories/couple_profile_repository.dart';
import 'package:lovely_app/data/repositories/couple_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

const _code = '0123456789abcdef0123456789abcdef';

class _FakeCouples implements CoupleRepository {
  _FakeCouples(this.auth);

  final FakeAuthRepository auth;
  final calls = <String>[];
  String? partner;
  AppErrorCode? failure;

  void _record(String call) {
    calls.add(call);
    if (failure case final code?) throw AppException(code);
  }

  @override
  Future<String> createCouple({String? name, String? timezone}) async {
    _record('create $name $timezone');
    return auth.coupleId = testCoupleId;
  }

  @override
  Future<String> createInvite(String coupleId) async {
    _record('invite');
    return _code;
  }

  @override
  Future<String> acceptInvite(String code) async {
    _record('accept $code');
    partner = 'Varvara';
    return auth.coupleId = testCoupleId;
  }

  @override
  Future<String?> partnerName(String coupleId) async => partner;

  @override
  Future<void> leaveCouple(String coupleId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _l10n = AppLocalizationsEn();

Future<(ProviderContainer, AppDatabase, _FakeCouples)> _pump(
  WidgetTester tester, {
  Stream<Uri>? links,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 1400);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: true);
  final db = await openMemoryDatabase(seed: data);
  final auth = FakeAuthRepository();
  final couples = _FakeCouples(auth);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        authRepositoryProvider.overrideWithValue(auth),
        coupleRepositoryProvider.overrideWithValue(couples),
        deviceTimezoneProvider.overrideWith((ref) => 'Europe/Bucharest'),
        if (links != null) incomingLinksProvider.overrideWithValue(links),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  auth.emit(testUser);
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LovelyApp)),
  );
  return (container, db, couples);
}

Future<void> _tap(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _addEntry(AppDatabase db) => SyncQueueRepository(
  db,
).enqueue(entityType: 'memory_entry', entityId: 'old', operation: 'upsert');

void main() {
  test('only well-formed codes and invite links are read', () {
    const config = AuthConfig();
    expect(config.inviteCode(' ${_code.toUpperCase()} '), _code);
    expect(config.inviteCode(config.inviteLink(_code)), _code);
    expect(config.inviteCode('https://invite?code=$_code'), isNull);
    expect(config.inviteCode('1234'), isNull);
  });

  testWidgets('creating shows the code and nothing is confirmed alone', (
    tester,
  ) async {
    final (container, db, couples) = await _pump(tester);

    await _tap(tester, _l10n.coupleCreate);

    expect(couples.calls, ['create null Europe/Bucharest', 'invite']);
    expect(find.text(_code), findsOneWidget);
    expect(find.text(_l10n.coupleConfirm), findsNothing);
    expect(container.read(authControllerProvider).couple, CoupleLink.pending);
    expect(await SyncAccount(db).isConfirmed(testCoupleId), isFalse);
  });

  testWidgets('joining asks to confirm before sharing', (tester) async {
    final (container, db, couples) = await _pump(tester);

    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);
    await _tap(tester, _l10n.coupleJoin);
    expect(await SyncAccount(db).isConfirmed(testCoupleId), isFalse);
    await _tap(tester, _l10n.coupleKeepUpload);

    expect(couples.calls, ['accept $_code']);
    expect(container.read(authControllerProvider).couple, CoupleLink.member);
    expect(await SyncAccount(db).isConfirmed(testCoupleId), isTrue);
  });

  testWidgets('earlier memories can stay on the device', (tester) async {
    final (container, db, _) = await _pump(tester);
    await _addEntry(db);

    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);
    await _tap(tester, _l10n.coupleJoin);
    await _tap(tester, _l10n.coupleKeepLocal);

    final queue = SyncQueueRepository(db);
    await queue.resetRetries(includeFailed: true);
    expect(keptOnDeviceIds(await queue.pending()), contains('old'));
    expect(
      await container.read(authControllerProvider.notifier).hasLocalContent(),
      isFalse,
    );
  });

  testWidgets('earlier memories are queued for upload when kept', (
    tester,
  ) async {
    final (_, db, _) = await _pump(tester);
    await _addEntry(db);

    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);
    await _tap(tester, _l10n.coupleJoin);
    await _tap(tester, _l10n.coupleKeepUpload);

    final operation = (await SyncQueueRepository(
      db,
    ).pending()).singleWhere((operation) => operation.entityId == 'old');
    expect(operation.failure, isNull);
    expect(operation.coupleId, testCoupleId);
  });

  testWidgets('every invite error is explained', (tester) async {
    final (_, _, couples) = await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);

    for (final (code, message) in [
      (AppErrorCode.coupleFull, _l10n.errorCoupleFull),
      (AppErrorCode.inviteUsed, _l10n.errorInviteUsed),
      (AppErrorCode.inviteExpired, _l10n.errorInviteExpired),
      (AppErrorCode.inviteInvalid, _l10n.errorInviteInvalid),
    ]) {
      couples.failure = code;
      await _tap(tester, _l10n.coupleJoin);
      expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('an invite link opens setup with the code', (tester) async {
    const config = AuthConfig();
    final (_, _, couples) = await _pump(
      tester,
      links: Stream.value(Uri.parse(config.inviteLink(_code))),
    );

    expect(find.text(_code), findsOneWidget);
    expect(couples.calls, isEmpty);
  });

  Future<FakeRemote> sync(AppDatabase db, {String? serverDate}) async {
    final remote = FakeRemote()
      ..remoteCouple = RemoteCouple(
        timezone: 'Europe/Bucharest',
        anniversaryDate: serverDate,
      );
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: FakeConnectivity(),
    );
    await engine.pull();
    engine.dispose();
    return remote;
  }

  testWidgets('the date chosen at setup is stored and pushed', (tester) async {
    final (_, db, _) = await _pump(tester);

    await tester.tap(find.text(_l10n.coupleAnniversary));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _tap(tester, _l10n.coupleCreate);
    final date = await CoupleProfileRepository(db).anniversaryDate();
    await SyncAccount(
      db,
    ).confirm(const SyncSession(userId: testUserId, coupleId: testCoupleId));
    final remote = (await tester.runAsync(() => sync(db)))!;

    expect(date, isNotNull);
    expect(
      remote.attempts.whereType<CoupleUpsert>().single.anniversaryDate,
      date,
    );
  });

  testWidgets('the date of the joined couple wins', (tester) async {
    final (_, db, _) = await _pump(tester);
    await CoupleProfileRepository(db).saveAnniversaryDate('2020-01-01');

    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);
    await _tap(tester, _l10n.coupleJoin);
    await _tap(tester, _l10n.coupleKeepUpload);
    final remote = (await tester.runAsync(
      () => sync(db, serverDate: '2021-02-02'),
    ))!;

    expect(remote.attempts.whereType<CoupleUpsert>(), isEmpty);
    expect(await CoupleProfileRepository(db).anniversaryDate(), '2021-02-02');
  });

  testWidgets('a kept local date survives a couple without one', (
    tester,
  ) async {
    final (_, db, _) = await _pump(tester);
    await CoupleProfileRepository(db).saveAnniversaryDate('2020-01-01');

    await tester.enterText(find.byKey(const ValueKey('inviteCode')), _code);
    await _tap(tester, _l10n.coupleJoin);
    await _tap(tester, _l10n.coupleKeepLocal);
    await tester.runAsync(() => sync(db));
    await tester.pumpAndSettle();
    final remote = (await tester.runAsync(() => sync(db)))!;

    expect(remote.attempts.whereType<CoupleUpsert>(), isEmpty);
    expect(await CoupleProfileRepository(db).anniversaryDate(), '2020-01-01');
  });

  test('nothing is pushed or pulled before confirmation', () async {
    final db = await openMemoryDatabase();
    final remote = FakeRemote();
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: FakeConnectivity(),
    );
    addTearDown(() async {
      engine.dispose();
      await db.close();
    });
    await _addEntry(db);

    await engine.pull();

    expect(remote.attempts, isEmpty);
    expect(remote.cursors, isEmpty);
    expect(await SyncQueueRepository(db).pending(), hasLength(1));
  });
}
