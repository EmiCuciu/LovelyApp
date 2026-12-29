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
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';
import 'package:lovely_app/l10n/app_localizations_ro.dart';
import 'package:lovely_app/ui/settings_screen.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

final _l10n = AppLocalizationsEn();

Future<(ProviderContainer, AppDatabase, FakeAuthRepository, List<String>)>
_pump(WidgetTester tester, {String locale = 'en'}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: true, locale: locale);
  final db = await openMemoryDatabase(seed: data);
  final auth = FakeAuthRepository()..coupleId = testCoupleId;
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
  return (container, db, auth, exports);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _start = find.widgetWithText(TextButton, _l10n.deleteAccount);
final _continue = find.byKey(const ValueKey('continueDelete'));
final _confirm = find.byKey(const ValueKey('confirmDelete'));

Future<void> _fill(WidgetTester tester, String word, String password) async {
  await tester.enterText(find.byKey(const ValueKey('deleteWord')), word);
  await tester.enterText(
    find.byKey(const ValueKey('deletePassword')),
    password,
  );
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_confirm).onPressed != null;

Iterable<String> _deletions(FakeAuthRepository auth) =>
    auth.calls.where((call) => call.startsWith('delete'));

void main() {
  testWidgets('cancelling or exporting first deletes nothing', (tester) async {
    final (_, _, auth, exports) = await _pump(tester);

    await _tap(tester, _start);
    await _tap(tester, find.text(_l10n.cancel));
    await _tap(tester, _start);
    await _tap(tester, find.text(_l10n.exportFirst));
    expect(exports, hasLength(1));
    await _tap(tester, _start);
    await _tap(tester, _continue);
    await _tap(tester, find.text(_l10n.cancel));

    expect(_deletions(auth), isEmpty);
  });

  testWidgets('confirming needs the typed word and the password', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, _start);
    await _tap(tester, _continue);

    expect(_enabled(tester), isFalse);
    await _fill(tester, 'delet', 'secret');
    expect(_enabled(tester), isFalse);
    await _fill(tester, _l10n.deleteAccountWord, '');
    expect(_enabled(tester), isFalse);
    await _fill(tester, ' delete ', 'secret');
    expect(_enabled(tester), isTrue);
  });

  testWidgets('the Romanian word is accepted without diacritics', (
    tester,
  ) async {
    final ro = AppLocalizationsRo();
    await _pump(tester, locale: 'ro');
    await _tap(tester, find.widgetWithText(TextButton, ro.deleteAccount));
    await _tap(tester, _continue);
    await _fill(tester, 'sterge', 'secret');

    expect(_enabled(tester), isTrue);
  });

  testWidgets('a refused deletion keeps the account and explains why', (
    tester,
  ) async {
    final (container, db, auth, _) = await _pump(tester);
    auth.failure = const AppException(AppErrorCode.invalidCredentials);

    await _tap(tester, _start);
    await _tap(tester, _continue);
    await _fill(tester, _l10n.deleteAccountWord, 'wrong');
    await _tap(tester, _confirm);

    expect(find.text(_l10n.errorInvalidCredentials), findsOneWidget);
    expect(container.read(authControllerProvider).signedIn, isTrue);
    expect(await SyncAccount(db).coupleId(), testCoupleId);
  });

  testWidgets('deleting signs out, frees the device and keeps memories', (
    tester,
  ) async {
    final (container, db, auth, _) = await _pump(tester);
    final before = (await EntriesRepository(db).all()).length;

    await _tap(tester, _start);
    await _tap(tester, _continue);
    await _fill(tester, _l10n.deleteAccountWord, 'secret');
    await _tap(tester, _confirm);

    expect(_deletions(auth), ['delete secret']);
    expect(auth.calls, contains('signOut'));
    expect(container.read(authControllerProvider).signedIn, isFalse);
    expect(await db.select(db.syncAccounts).get(), isEmpty);
    expect((await EntriesRepository(db).all()).length, before);
    final queued = await SyncQueueRepository(db).pending();
    expect(
      keptOnDeviceIds(queued),
      containsAll((await EntriesRepository(db).all()).map((e) => e.id)),
    );
    expect(await SyncAccount(db).claimUser('another-user'), isTrue);
    expect(_start, findsNothing);
  });
}
