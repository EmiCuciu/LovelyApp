import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/sync/sync_providers.dart';

import 'sync_support.dart';
import 'test_support.dart';

void main() {
  for (final (locale, saved, attention, synced, retry) in [
    ('en', 'Saved on this device', 'Needs attention', 'Synced', 'Try again'),
    (
      'ro',
      'Salvat pe acest dispozitiv',
      'Necesită atenție',
      'Sincronizat',
      'Încearcă din nou',
    ),
  ]) {
    testWidgets('shows the sync state and retries in $locale', (tester) async {
      final data = AppData(
        locale: locale,
        welcomeSeen: true,
        entries: [
          MemoryEntry(
            id: 'eeeeeeee-0000-4000-8000-000000000001',
            day: '2026-12-12',
            authorId: localProfileId,
            body: 'hello',
            createdAt: DateTime.utc(2026, 12, 12),
          ),
        ],
      );
      final db = await openMemoryDatabase(seed: data);
      await confirmPairing(db);
      final remote = FakeRemote()..currentSession = null;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(data),
            syncRemoteProvider.overrideWithValue(remote),
            connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
          ],
          child: const LovelyApp(),
        ),
      );
      ProviderScope.containerOf(
        tester.element(find.byType(LovelyApp)),
      ).read(routerProvider).go('/day/2026-12-12');
      await tester.pumpAndSettle();
      expect(find.text(saved), findsOneWidget);

      remote.currentSession = FakeRemote().currentSession;
      remote.before = (_) async =>
          throw const AppException(AppErrorCode.permissionDenied);
      remote.sessions.add(null);
      await tester.pumpAndSettle();
      expect(find.text(attention), findsOneWidget);
      expect(find.text(retry), findsOneWidget);

      remote.before = null;
      await tester.tap(find.text(retry));
      await tester.pumpAndSettle();
      expect(find.text(synced), findsOneWidget);
      expect(find.text(retry), findsNothing);
    });
  }
}
