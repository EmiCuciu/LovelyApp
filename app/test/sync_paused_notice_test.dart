import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/repositories/couple_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_providers.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

const _pairing = 'partner@monday';

class _Couples implements CoupleRepository {
  @override
  Future<String?> partnerName(String coupleId) async => 'Varvara';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final (locale, notice, open, confirm) in const [
    (
      'en',
      'Sync is paused until your partner is confirmed. What you write stays '
          'on this device.',
      'Confirm partner',
      'Confirm and upload them',
    ),
    (
      'ro',
      'Sincronizarea este în pauză până când partenerul este confirmat. Ce '
          'scrii rămâne pe acest dispozitiv.',
      'Confirmă partenerul',
      'Confirmă și încarcă-le',
    ),
  ]) {
    testWidgets('an update that asks to confirm again says so in $locale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 1000);
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      final data = AppData(locale: locale, welcomeSeen: true);
      final db = await openMemoryDatabase(seed: data);
      await confirmPairing(db);
      await EntriesRepository(db).savePerspective(
        const Perspective(
          day: '2026-12-12',
          authorId: testUserId,
          body: 'my side',
          ready: true,
        ),
      );
      final auth = FakeAuthRepository(currentUser: testUser)
        ..coupleId = testCoupleId
        ..pairingKey = _pairing;
      final remote = FakeRemote()
        ..currentSession = const SyncSession(
          userId: testUserId,
          coupleId: testCoupleId,
          pairing: _pairing,
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            authRepositoryProvider.overrideWithValue(auth),
            coupleRepositoryProvider.overrideWithValue(_Couples()),
            syncRemoteProvider.overrideWithValue(remote),
            connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
          ],
          child: const LovelyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(notice), findsOneWidget);
      expect(remote.attempts, isEmpty);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.tap(find.text(open));
      await tester.pumpAndSettle();
      await tester.tap(find.text(confirm));
      await tester.pumpAndSettle();

      expect(find.text(notice), findsNothing);
      expect(remote.attempts.whereType<PerspectiveUpsert>(), hasLength(1));
      expect(await SyncQueueRepository(db).pending(), isEmpty);
      semantics.dispose();
    });
  }

  testWidgets('a confirmed member sees no paused notice', (tester) async {
    final data = AppData(welcomeSeen: true);
    final db = await openMemoryDatabase(seed: data);
    await confirmPairing(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(currentUser: testUser)..coupleId = testCoupleId,
          ),
          syncRemoteProvider.overrideWithValue(FakeRemote()),
          connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
        ],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Confirm partner'), findsNothing);
  });
}
