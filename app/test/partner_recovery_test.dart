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
import 'package:lovely_app/data/repositories/couple_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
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

  void _record(String call) {
    if (failure case final code?) throw AppException(code);
    calls.add(call);
  }

  @override
  Future<String?> partnerName(String coupleId) async => partner;

  @override
  Future<PartnerReplacement?> replacement(String coupleId) async => open;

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
  _FakeCouples couples,
) async {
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
