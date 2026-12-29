import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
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
import 'package:lovely_app/data/sync/sync_providers.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';
import 'package:lovely_app/l10n/app_localizations_ro.dart';
import 'package:lovely_app/ui/settings_screen.dart';

import 'auth_support.dart';
import 'sync_support.dart';
import 'test_support.dart';

final _l10n = AppLocalizationsEn();

Future<(ProviderContainer, AppDatabase, FakeAuthRepository, List<String>)>
_pump(
  WidgetTester tester, {
  String locale = 'en',
  FakeAuthRepository? repository,
  FakeRemote? remote,
  Future<void> Function(AppDatabase db)? prepare,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: true, locale: locale);
  final db = await openMemoryDatabase(seed: data);
  final auth = repository ?? (FakeAuthRepository()..coupleId = testCoupleId);
  final exports = <String>[];
  await SyncAccount(
    db,
  ).confirm(const SyncSession(userId: testUserId, coupleId: testCoupleId));
  await prepare?.call(db);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        authRepositoryProvider.overrideWithValue(auth),
        if (remote != null) ...[
          syncRemoteProvider.overrideWithValue(remote),
          connectivityMonitorProvider.overrideWithValue(FakeConnectivity()),
        ],
        exportSaverProvider.overrideWithValue((content, data, onMissing) async {
          exports.add(content);
          return null;
        }),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (repository == null) auth.emit(testUser);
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

final _start = find.text(_l10n.deleteAccount);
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

Future<void> _delete(WidgetTester tester) async {
  await _tap(tester, _start);
  await _tap(tester, _continue);
  await _fill(tester, _l10n.deleteAccountWord, 'secret');
  await _tap(tester, _confirm);
}

Future<void> _cachePhoto(AppDatabase db) async {
  final entry = (await EntriesRepository(db).all()).first;
  final now = DateTime.utc(2026, 12, 12);
  await db
      .into(db.mediaAttachments)
      .insert(
        MediaAttachmentsCompanion.insert(
          id: 'photo',
          createdAt: now,
          updatedAt: now,
          coupleId: localCoupleId,
          entryId: Value(entry.id),
          storagePath: const Value('old/display.jpg'),
        ),
      );
  await db
      .into(db.mediaBlobs)
      .insert(
        MediaBlobsCompanion.insert(
          mediaId: 'photo',
          variant: MediaVariant.display.name,
          bytes: Uint8List(1),
          byteSize: 1,
          lastUsedAt: now,
        ),
      );
}

Future<Set<String>> _kept(AppDatabase db) async =>
    keptOnDeviceIds(await SyncQueueRepository(db).pending());

Future<List<String>> _bindings(AppDatabase db) async => [
  for (final row in await db.select(db.syncAccounts).get()) row.id,
];

const _lost = AppException(AppErrorCode.backendUnreachable);

void main() {
  testWidgets('a pull while deletion is pending keeps the cached photos', (
    tester,
  ) async {
    final remote = FakeRemote();
    final (container, db, auth, _) = await _pump(tester, remote: remote);
    await _cachePhoto(db);
    auth.deleteGate = Completer();

    await _delete(tester);
    remote.currentSession = null;
    unawaited(container.read(syncEngineProvider)!.pull());
    await tester.pumpAndSettle();
    expect(await db.select(db.mediaBlobs).get(), hasLength(1));

    auth.deleteGate!.complete();
    await tester.pumpAndSettle();
    expect(await db.select(db.mediaBlobs).get(), hasLength(1));
    expect(await _kept(db), contains('photo'));
  });

  testWidgets('a lost response finishes the cleanup', (tester) async {
    final (container, db, auth, _) = await _pump(tester);
    await _cachePhoto(db);
    auth
      ..deleteFailure = _lost
      ..exists = false;

    await _delete(tester);

    expect(find.text(_l10n.accountDeleted), findsOneWidget);
    expect(container.read(authControllerProvider).signedIn, isFalse);
    expect(await _bindings(db), isEmpty);
    expect(await _kept(db), contains('photo'));
    expect(await db.select(db.mediaBlobs).get(), hasLength(1));
  });

  testWidgets('a failed deletion of a live account changes nothing', (
    tester,
  ) async {
    final (container, db, auth, _) = await _pump(tester);
    final queued = (await SyncQueueRepository(db).pending()).length;
    auth.deleteFailure = _lost;

    await _delete(tester);

    expect(find.text(_l10n.errorBackendUnreachable), findsOneWidget);
    expect(container.read(authControllerProvider).couple, CoupleLink.member);
    expect(await SyncAccount(db).pendingDeletion(), isNull);
    expect(await SyncQueueRepository(db).pending(), hasLength(queued));
  });

  testWidgets('a half finished deletion keeps the content on the device', (
    tester,
  ) async {
    final (container, db, auth, _) = await _pump(tester);
    await _cachePhoto(db);
    auth
      ..deleteFailure = _lost
      ..coupleId = null;

    await _delete(tester);

    expect(container.read(authControllerProvider).signedIn, isTrue);
    expect(container.read(authControllerProvider).couple, CoupleLink.none);
    expect(await SyncAccount(db).pendingDeletion(), isNull);
    expect(await _kept(db), contains('photo'));
  });

  Future<void> pending(AppDatabase db) async {
    await SyncAccount(db).startDeletion(testUserId);
  }

  testWidgets('an unverified deletion is finished at the next start', (
    tester,
  ) async {
    final (container, db, _, _) = await _pump(
      tester,
      repository: FakeAuthRepository(currentUser: testUser)..exists = false,
      prepare: pending,
    );

    expect(container.read(authControllerProvider).signedIn, isFalse);
    expect(await _bindings(db), isEmpty);
    expect(await _kept(db), isNotEmpty);
  });

  testWidgets('a start without a session finishes a pending deletion', (
    tester,
  ) async {
    final (_, db, _, _) = await _pump(
      tester,
      repository: FakeAuthRepository(),
      prepare: pending,
    );

    expect(await _bindings(db), isEmpty);
    expect(await _kept(db), isNotEmpty);
  });

  testWidgets('an unreachable server leaves the deletion pending', (
    tester,
  ) async {
    final (_, db, auth, _) = await _pump(tester);
    auth
      ..deleteFailure = _lost
      ..existsFailure = _lost;

    await _delete(tester);

    expect(await SyncAccount(db).pendingDeletion(), isNotNull);
  });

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
    await _tap(tester, find.text(ro.deleteAccount));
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
