import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/repositories/couple_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/data/sync/sync_providers.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

final _l10n = AppLocalizationsEn();
final _now = DateTime.utc(2026, 6, 15, 12);

PartnerReplacement _requestBy(String userId, Duration readyIn) {
  final ready = _now.add(readyIn);
  return PartnerReplacement(
    requestedBy: userId,
    readyAt: ready,
    expiresAt: ready.add(const Duration(days: 7)),
  );
}

class _FakeCouples implements CoupleRepository {
  final calls = <String>[];
  String? partner = 'B';
  PartnerReplacement? open;
  AppErrorCode? failure;
  bool unreadable = false;

  void _record(String call) {
    if (failure case final code?) throw AppException(code);
    calls.add(call);
  }

  @override
  Future<String?> partnerName(String coupleId) async => partner;

  @override
  Future<PartnerReplacement?> replacement(String coupleId) async {
    if (unreadable) {
      throw const AppException(AppErrorCode.backendUnreachable);
    }
    return open;
  }

  @override
  Future<void> requestReplacement(String coupleId) async {
    _record('request');
    open = _requestBy(testUserId, const Duration(days: 14));
  }

  @override
  Future<void> cancelReplacement(String coupleId) async {
    _record('cancel');
    open = null;
  }

  @override
  Future<void> confirmReplacement(String coupleId) async {
    _record('confirm');
    open = null;
    partner = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<(ProviderContainer, AppDatabase, FakeAuthRepository)> _pump(
  WidgetTester tester,
  _FakeCouples couples, {
  List<Override> overrides = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: true);
  final db = await openMemoryDatabase(seed: data);
  final auth = FakeAuthRepository()..coupleId = testCoupleId;
  await SyncAccount(
    db,
  ).confirm(const SyncSession(userId: testUserId, coupleId: testCoupleId));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _now),
        authRepositoryProvider.overrideWithValue(auth),
        coupleRepositoryProvider.overrideWithValue(couples),
        ...overrides,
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
  return (container, db, auth);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterPassword(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('partnerPassword')),
    'secret',
  );
  await tester.pump();
  await _tap(tester, find.byKey(const ValueKey('confirmPartner')));
}

void main() {
  testWidgets('starting the waiting period asks for the password', (
    tester,
  ) async {
    final couples = _FakeCouples();
    final (_, _, auth) = await _pump(tester, couples);

    await _tap(tester, find.text(_l10n.partnerLost));
    await _tap(tester, find.text(_l10n.cancel));
    expect(couples.calls, isEmpty);

    await _tap(tester, find.text(_l10n.partnerLost));
    await _enterPassword(tester);

    expect(auth.calls, contains('signIn ${testUser.email}'));
    expect(couples.calls, ['request']);
    expect(find.text(_l10n.partnerRemove), findsNothing);

    await _tap(tester, find.text(_l10n.partnerRemovalCancel));
    expect(couples.calls, ['request', 'cancel']);
    expect(find.text(_l10n.partnerLost), findsOneWidget);
  });

  testWidgets('a wrong password or refusal changes nothing', (tester) async {
    final couples = _FakeCouples();
    final (_, _, auth) = await _pump(tester, couples);
    auth.failure = const AppException(AppErrorCode.invalidCredentials);

    await _tap(tester, find.text(_l10n.partnerLost));
    await _enterPassword(tester);
    expect(couples.calls, isEmpty);
    expect(find.text(_l10n.errorInvalidCredentials), findsOneWidget);
  });

  testWidgets('removing the partner reopens pairing', (tester) async {
    final couples = _FakeCouples()
      ..open = _requestBy(testUserId, const Duration(days: -1));
    final (container, db, _) = await _pump(tester, couples);

    await _tap(tester, find.widgetWithText(FilledButton, _l10n.partnerRemove));
    await _enterPassword(tester);

    expect(couples.calls, ['confirm']);
    expect(container.read(authControllerProvider).couple, CoupleLink.pending);
    expect(await SyncAccount(db).isConfirmed(testCoupleId), isFalse);
    expect(find.text(_l10n.inviteWaiting), findsOneWidget);
  });

  testWidgets('a lone member can invite a new partner', (tester) async {
    final couples = _FakeCouples()..partner = null;
    final (container, _, _) = await _pump(tester, couples);

    await _tap(tester, find.text(_l10n.partnerInvite));

    expect(container.read(authControllerProvider).couple, CoupleLink.pending);
    expect(find.text(_l10n.inviteWaiting), findsOneWidget);
  });

  testWidgets('the other partner is warned everywhere and can stop it', (
    tester,
  ) async {
    final couples = _FakeCouples()
      ..open = _requestBy('other', const Duration(days: 3));
    await _pump(tester, couples);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/');
    await tester.pumpAndSettle();

    await _tap(tester, find.text(_l10n.partnerRemovalKeep));

    expect(couples.calls, ['cancel']);
    expect(find.text(_l10n.partnerRemovalKeep), findsNothing);
  });

  testWidgets('a warning that failed to load appears after a reconnect', (
    tester,
  ) async {
    final couples = _FakeCouples()
      ..unreadable = true
      ..open = _requestBy('other', const Duration(days: 3));
    final connectivity = FakeConnectivity();
    await _pump(
      tester,
      couples,
      overrides: [connectivityMonitorProvider.overrideWithValue(connectivity)],
    );
    expect(find.text(_l10n.partnerRemovalKeep), findsNothing);

    couples.unreadable = false;
    connectivity.set(true);
    await tester.pumpAndSettle();

    expect(find.text(_l10n.partnerRemovalKeep), findsOneWidget);
  });

  testWidgets('a pull reloads the warning and keeps it through a failure', (
    tester,
  ) async {
    final couples = _FakeCouples();
    final (container, _, _) = await _pump(tester, couples);
    couples.open = _requestBy('other', const Duration(days: 3));

    container.read(pullCountProvider.notifier).increment();
    await tester.pumpAndSettle();
    expect(find.text(_l10n.partnerRemovalKeep), findsOneWidget);

    couples.unreadable = true;
    container.read(pullCountProvider.notifier).increment();
    await tester.pumpAndSettle();
    expect(find.text(_l10n.partnerRemovalKeep), findsOneWidget);
  });

  testWidgets('the warning sits above the page instead of covering it', (
    tester,
  ) async {
    final couples = _FakeCouples()
      ..open = _requestBy('other', const Duration(days: 3));
    await _pump(tester, couples);

    final banner = tester.getRect(find.byType(MaterialBanner));
    final header = tester.getRect(find.text(_l10n.settingsTitle).first);

    expect(header.top, greaterThanOrEqualTo(banner.bottom));
  });

  testWidgets('a new partner has to be confirmed again on this device', (
    tester,
  ) async {
    final (container, db, auth) = await _pump(tester, _FakeCouples());
    await SyncAccount(db).confirm(
      const SyncSession(
        userId: testUserId,
        coupleId: testCoupleId,
        pairing: 'b@monday',
      ),
    );
    auth.pairingKey = 'b@monday';
    await container.read(authControllerProvider.notifier).refreshCouple();
    expect(container.read(authControllerProvider).couple, CoupleLink.member);

    auth.pairingKey = 'c@friday';
    await container.read(authControllerProvider.notifier).refreshCouple();
    await tester.pumpAndSettle();

    expect(container.read(authControllerProvider).couple, CoupleLink.pending);
  });

  test('a removal seen by the running engine keeps partner photos', () async {
    const entry = 'eeeeeeee-0000-4000-8000-000000000001';
    const photo = 'ffffffff-0000-4000-8000-000000000001';
    const partner = '22222222-2222-4222-8222-222222222222';
    final db = await openMemoryDatabase();
    await confirmPairing(db);
    final remote = FakeRemote();
    remote.rows[entry] = RemoteEntry(
      id: entry,
      authorId: partner,
      localDate: '2026-06-01',
      createdAt: _now,
      updatedAt: _now,
      body: 'from B',
    );
    remote.remoteMedia[photo] = RemoteMedia(
      id: photo,
      entryId: entry,
      ownerId: partner,
      storagePath: 'b/display.jpg',
      thumbPath: 'b/thumb.jpg',
      createdAt: _now,
    );
    remote.objects['b/thumb.jpg'] = Uint8List.fromList([1, 2, 3]);
    final auth = FakeAuthRepository(currentUser: testUser)
      ..coupleId = testCoupleId;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(AppData.seed()),
        authRepositoryProvider.overrideWithValue(auth),
        syncRemoteProvider.overrideWithValue(remote),
        connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    Future<int> cached() async => (await db.select(db.mediaBlobs).get()).length;
    container.listen(authControllerProvider, (_, _) {});
    await eventually(
      () => container.read(authControllerProvider).couple == CoupleLink.member,
    );
    final engine = container.read(syncEngineProvider)!;
    await engine.start();
    await eventually(() async => await cached() == 1);

    auth.coupleId = null;
    remote
      ..currentSession = null
      ..signedInWithoutSpace = true;
    remote.realtime.add(null);
    await eventually(
      () => container.read(authControllerProvider).couple == CoupleLink.none,
    );
    await engine.settled();

    expect(await cached(), 1);
    expect(
      keptOnDeviceIds(await SyncQueueRepository(db).pending()),
      containsAll([entry, photo]),
    );
  });

  test('a rejoin from another device keeps the old memories here', () async {
    const entry = 'eeeeeeee-0000-4000-8000-000000000001';
    const before = SyncSession(
      userId: testUserId,
      coupleId: testCoupleId,
      pairing: 'a@monday',
      joinedAt: 'monday',
    );
    const after = SyncSession(
      userId: testUserId,
      coupleId: testCoupleId,
      pairing: 'a@monday',
      joinedAt: 'friday',
    );
    final db = await openMemoryDatabase();
    await SyncAccount(db).confirm(before);
    final remote = FakeRemote()..currentSession = before;
    remote.rows[entry] = RemoteEntry(
      id: entry,
      authorId: '22222222-2222-4222-8222-222222222222',
      localDate: '2026-06-01',
      createdAt: _now,
      updatedAt: _now,
      body: 'from A',
    );
    final auth = FakeAuthRepository(currentUser: testUser)
      ..coupleId = testCoupleId
      ..pairingKey = 'a@monday'
      ..joined = 'monday';
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(AppData.seed()),
        authRepositoryProvider.overrideWithValue(auth),
        syncRemoteProvider.overrideWithValue(remote),
        connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    CoupleLink link() => container.read(authControllerProvider).couple;
    Future<bool> hasEntry() async =>
        (await EntriesRepository(db).all()).any((e) => e.id == entry);
    container.listen(authControllerProvider, (_, _) {});
    await eventually(() => link() == CoupleLink.member);
    final engine = container.read(syncEngineProvider)!;
    await engine.start();
    await eventually(hasEntry);

    auth.joined = 'friday';
    remote
      ..currentSession = after
      ..rows.clear();
    remote.realtime.add(null);
    await eventually(() => link() == CoupleLink.pending);
    await engine.settled();
    await container
        .read(authControllerProvider.notifier)
        .confirmCouple(uploadLocal: true, pairing: 'a@monday');
    await engine.pull();
    await engine.settled();

    expect(await hasEntry(), isTrue);
    expect(
      keptOnDeviceIds(await SyncQueueRepository(db).pending()),
      contains(entry),
    );
  });

  testWidgets('a removed partner keeps their content on the device only', (
    tester,
  ) async {
    final (container, db, auth) = await _pump(tester, _FakeCouples());
    container.read(appDataProvider.notifier).setAnniversaryDate('2020-01-02');
    await container.read(appDataProvider.notifier).pendingWrites;
    auth.coupleId = null;

    await container.read(authControllerProvider.notifier).refreshCouple();
    await tester.pumpAndSettle();

    expect(container.read(authControllerProvider).couple, CoupleLink.none);
    expect(await SyncAccount(db).coupleId(), isNull);
    expect(container.read(appDataProvider).anniversaryDate, isNull);
    expect(
      keptOnDeviceIds(await SyncQueueRepository(db).pending()),
      isNotEmpty,
    );
  });
}
