import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/auth_config.dart';
import 'package:lovely_app/core/auth_redirect.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/notifications/notification_coordinator.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/auth_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';

import 'auth_support.dart';
import 'test_support.dart';

String? _redirect(
  String path, {
  bool accounts = true,
  bool signedIn = false,
  bool recovering = false,
  bool needsCouple = false,
  bool welcomeSeen = true,
  bool hasNotice = false,
}) => authRedirect(
  path,
  accountsAvailable: accounts,
  signedIn: signedIn,
  recovering: recovering,
  needsCouple: needsCouple,
  welcomeSeen: welcomeSeen,
  hasNotice: hasNotice,
);

Finder _dismissOf(String message) => find.descendant(
  of: find.ancestor(
    of: find.textContaining(message),
    matching: find.byType(MaterialBanner),
  ),
  matching: find.text('Dismiss'),
);

Future<(ProviderContainer, AppDatabase)> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  bool welcomeSeen = true,
  String? owner,
  (String, String)? couple,
  bool recovering = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 1000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: welcomeSeen);
  final db = await openMemoryDatabase(seed: data);
  if (owner != null) await SyncAccount(db).claimUser(owner);
  if (couple case (final userId, final coupleId)) {
    await SyncAccount(
      db,
    ).claim(SyncSession(userId: userId, coupleId: coupleId));
  }
  if (auth.coupleId != null) {
    await SyncAccount(
      db,
    ).confirm(SyncSession(userId: testUser.id, coupleId: 'couple'));
  }
  if (recovering) await SyncAccount(db).startRecovery(testUser.id);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        authRepositoryProvider.overrideWithValue(auth),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LovelyApp)),
  );
  return (container, db);
}

String _path(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String key, String value) =>
    tester.enterText(find.byKey(ValueKey(key)), value);

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byType(FilledButton));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('redirects', () {
    test('a new signed-out user starts on welcome', () {
      expect(_redirect('/', welcomeSeen: false), AuthRoutes.welcome);
      expect(_redirect(AuthRoutes.signUp, welcomeSeen: false), isNull);
    });

    test('the app stays usable without an account', () {
      expect(_redirect('/'), isNull);
      expect(_redirect('/us'), isNull);
      expect(_redirect(AuthRoutes.signIn, accounts: false), '/');
      expect(
        _redirect(AuthRoutes.welcome, accounts: false, welcomeSeen: false),
        isNull,
      );
    });

    test('a signed-in user leaves the signed-out screens', () {
      expect(_redirect(AuthRoutes.signIn, signedIn: true), '/');
      expect(_redirect(AuthRoutes.welcome, signedIn: true), '/');
      expect(_redirect(AuthRoutes.enterCode, signedIn: true), isNull);
    });

    test('a user without a couple is sent to couple setup', () {
      expect(
        _redirect('/', signedIn: true, needsCouple: true),
        AuthRoutes.coupleSetup,
      );
      expect(
        _redirect(AuthRoutes.coupleSetup, signedIn: true, needsCouple: true),
        isNull,
      );
    });

    test('recovery forces a new password', () {
      expect(
        _redirect('/', signedIn: true, recovering: true),
        AuthRoutes.newPassword,
      );
      expect(_redirect(AuthRoutes.newPassword), '/');
    });

    test('a failed link is shown on sign-in', () {
      expect(_redirect('/', hasNotice: true), AuthRoutes.signIn);
    });
  });

  test('only code links on our scheme are accepted', () {
    const config = AuthConfig();
    bool accepts(String uri) => config.isAuthCallback(Uri.parse(uri));

    expect(accepts('${config.redirectUrl}?code=abc'), isTrue);
    expect(accepts('${config.redirectUrl}#error_code=otp_expired'), isTrue);
    expect(accepts('${config.redirectUrl}?access_token=a&code=b'), isFalse);
    expect(accepts('${config.redirectUrl}#access_token=a'), isFalse);
    expect(accepts('other://auth-callback?code=abc'), isFalse);
  });

  testWidgets('welcome offers sign-in and can be skipped', (tester) async {
    final (container, _) = await _pumpApp(
      tester,
      FakeAuthRepository(),
      welcomeSeen: false,
    );
    expect(_path(container), AuthRoutes.welcome);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);

    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();

    expect(_path(container), '/');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('sign-up validates every field', (tester) async {
    final auth = FakeAuthRepository();
    final (container, _) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.signUp);

    await _fill(tester, 'email', 'nope');
    await _fill(tester, 'newPassword', 'short');
    await _submit(tester);

    expect(find.text('This field is required.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use at least 10 characters.'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await _fill(tester, 'displayName', 'Emi');
    await _fill(tester, 'email', 'emi@example.com');
    await _fill(tester, 'newPassword', 'long enough pw');
    await _submit(tester);

    expect(auth.calls, ['signUp emi@example.com Emi en']);
    expect(_path(container), AuthRoutes.enterCode);
  });

  testWidgets('the code must have 8 digits', (tester) async {
    final auth = FakeAuthRepository()..coupleId = 'couple';
    final (container, _) = await _pumpApp(tester, auth);
    await _go(
      tester,
      container,
      '${AuthRoutes.enterCode}?purpose=recovery&email=emi@example.com',
    );

    await _fill(tester, 'code', '123456');
    await _submit(tester);
    expect(find.text('Enter the 8-digit code.'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await _fill(tester, 'code', '1234 5678');
    await _submit(tester);

    expect(auth.calls, ['verify recovery emi@example.com 12345678']);
    expect(_path(container), AuthRoutes.newPassword);

    await _fill(tester, 'newPassword', 'another long pw');
    await _submit(tester);

    expect(auth.calls.last, 'password');
    expect(_path(container), '/');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('confirming the email leaves the code screen', (tester) async {
    final auth = FakeAuthRepository()..coupleId = 'couple';
    final (container, _) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.enterCode);

    auth.emit(testUser);
    await tester.pumpAndSettle();

    expect(_path(container), '/');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('a wrong password shows a friendly message', (tester) async {
    final auth = FakeAuthRepository()
      ..failure = const AppException(AppErrorCode.invalidCredentials);
    final (container, _) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.signIn);

    await _fill(tester, 'email', 'emi@example.com');
    await _fill(tester, 'password', 'wrong password');
    await _submit(tester);

    expect(find.text('The email or password is not correct.'), findsOneWidget);
    expect(_path(container), AuthRoutes.signIn);
  });

  testWidgets('signing in without a couple can be continued', (tester) async {
    final auth = FakeAuthRepository();
    final (container, db) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.signIn);

    await _fill(tester, 'email', 'emi@example.com');
    await _fill(tester, 'password', 'long enough pw');
    await _submit(tester);
    expect(_path(container), AuthRoutes.coupleSetup);

    await tester.tap(find.text('Continue for now'));
    await tester.pumpAndSettle();

    expect(_path(container), '/');
    await container.read(appDataProvider.notifier).pendingWrites;
    final owner = await db.select(db.syncAccounts).getSingle();
    expect(owner.userId, testUser.id);
    final queued = await db.select(db.syncOperations).get();
    expect(queued.map((row) => row.accountId).toSet(), {testUser.id});
  });

  testWidgets('an existing session opens the app offline', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser)
      ..coupleFailure = const AppException(AppErrorCode.backendUnreachable);
    final (container, _) = await _pumpApp(tester, auth);

    expect(_path(container), '/');
    expect(container.read(authControllerProvider).signedIn, isTrue);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('another account is refused and nothing changes', (tester) async {
    final auth = FakeAuthRepository();
    final (container, db) = await _pumpApp(tester, auth, owner: 'first');
    final before = await db.select(db.memoryEntries).get();
    await _go(tester, container, AuthRoutes.signIn);

    auth.emit(const AuthUser(id: 'second'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['signOut']);
    expect(container.read(authControllerProvider).signedIn, isFalse);
    expect(find.textContaining('belong to another account'), findsOneWidget);
    expect((await db.select(db.syncAccounts).getSingle()).userId, 'first');
    expect(await db.select(db.memoryEntries).get(), before);
  });

  testWidgets('the previous account can be forgotten after confirming', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final (container, db) = await _pumpApp(tester, auth, owner: 'first');
    await _go(tester, container, AuthRoutes.signIn);
    auth.emit(const AuthUser(id: 'second'));
    await tester.pumpAndSettle();
    final forget = find.widgetWithText(TextButton, 'Forget previous account');

    await tester.tap(forget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await db.select(db.syncAccounts).getSingle()).userId, 'first');

    await tester.tap(forget);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirmForget')));
    await tester.pumpAndSettle();

    expect(forget, findsNothing);
    expect(await db.select(db.syncAccounts).get(), isEmpty);
    final entries = await db.select(db.memoryEntries).get();
    final queued = await SyncQueueRepository(db).pending();
    expect(entries, isNotEmpty);
    expect(keptOnDeviceIds(queued), containsAll(entries.map((e) => e.id)));

    auth.emit(const AuthUser(id: 'second'));
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).signedIn, isTrue);
  });

  testWidgets('forgot password asks for the email and then the code', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final (container, _) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.forgotPassword);

    await _fill(tester, 'email', 'emi@example.com');
    await _submit(tester);

    expect(auth.calls, ['reset emi@example.com']);
    expect(_path(container), AuthRoutes.enterCode);
    expect(find.text('emi@example.com'), findsOneWidget);
  });

  testWidgets('a two-code email change can be completed', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser)
      ..coupleId = 'couple'
      ..secondCodeNeeded = true;
    final (container, _) = await _pumpApp(tester, auth);
    await _go(tester, container, AuthRoutes.changeEmail);
    await _fill(tester, 'email', 'new@example.com');
    await _submit(tester);

    await _fill(tester, 'code', '11111111');
    await _submit(tester);

    expect(
      find.text('Code accepted. Now enter the code sent to emi@example.com.'),
      findsOneWidget,
    );
    expect(find.text('11111111'), findsNothing);

    auth.secondCodeNeeded = false;
    await _fill(tester, 'code', '22222222');
    await _submit(tester);

    expect(auth.calls, [
      'change new@example.com',
      'verify emailChange new@example.com 11111111',
      'verify emailChange emi@example.com 22222222',
    ]);
    expect(_path(container), '/us');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('a failed link is shown to a signed-in user', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, _) = await _pumpApp(tester, auth);

    auth.controller.addError(const AppException(AppErrorCode.linkInvalid));
    await tester.pumpAndSettle();

    expect(find.textContaining('no longer valid'), findsOneWidget);
    await tester.tap(_dismissOf('no longer valid'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no longer valid'), findsNothing);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('a reminder and a failed link do not cover each other', (
    tester,
  ) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, _) = await _pumpApp(tester, auth);

    auth.controller.addError(const AppException(AppErrorCode.linkInvalid));
    await tester.pumpAndSettle();

    container
        .read(inAppReminderProvider.notifier)
        .set(
          ScheduledNotification(
            id: 1,
            category: NotificationCategory.capsuleReady,
            title: 'title',
            body: 'reminder body',
            scheduledAt: DateTime(2027),
            payload: '/',
          ),
        );
    await tester.pump();

    Rect banner(String message) => tester.getRect(
      find.ancestor(
        of: find.textContaining(message),
        matching: find.byType(MaterialBanner),
      ),
    );
    expect(
      banner('reminder body').overlaps(banner('no longer valid')),
      isFalse,
    );
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('a later launch does not force couple setup', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser);
    final (container, _) = await _pumpApp(tester, auth);

    expect(_path(container), '/');
    expect(container.read(authControllerProvider).couple, CoupleLink.none);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('the couple is stored after the lookup', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, db) = await _pumpApp(tester, auth);

    expect(await SyncAccount(db).coupleId(), 'couple');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('leaving a couple forgets the stored couple', (tester) async {
    final auth = FakeAuthRepository(currentUser: testUser);
    final (container, db) = await _pumpApp(
      tester,
      auth,
      couple: (testUser.id, 'old'),
    );

    expect(await SyncAccount(db).coupleId(), isNull);
    await SyncQueueRepository(
      db,
    ).enqueue(entityType: 'memory_entry', entityId: 'x', operation: 'upsert');
    final queued = await SyncQueueRepository(db).pending();
    expect(queued.last.coupleId, isNull);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('an interrupted recovery asks for the password again', (
    tester,
  ) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, db) = await _pumpApp(tester, auth, recovering: true);

    expect(_path(container), AuthRoutes.newPassword);
    await _fill(tester, 'newPassword', 'another long pw');
    await _submit(tester);

    expect(_path(container), '/');
    expect(await SyncAccount(db).isRecovering(testUser.id), isFalse);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('system back leaves the account screens', (tester) async {
    final auth = FakeAuthRepository();
    final (container, db) = await _pumpApp(tester, auth);
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await _go(tester, container, AuthRoutes.signIn);
    await back();
    expect(_path(container), '/');

    auth.coupleId = 'couple';
    await SyncAccount(
      db,
    ).confirm(SyncSession(userId: testUser.id, coupleId: 'couple'));
    auth.emit(testUser);
    await tester.pumpAndSettle();
    await _go(tester, container, AuthRoutes.changeEmail);
    await back();
    expect(_path(container), '/us');
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('sign-out removes cached photos and keeps originals', (
    tester,
  ) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, db) = await _pumpApp(tester, auth);
    final stamp = DateTime.utc(2026, 12, 25);
    await db
        .into(db.mediaAttachments)
        .insert(
          MediaAttachmentsCompanion.insert(
            id: 'photo',
            createdAt: stamp,
            updatedAt: stamp,
            coupleId: 'couple',
            storagePath: const Value('a/photo.jpg'),
          ),
        );
    for (final variant in const ['original', 'display', 'thumb']) {
      await db
          .into(db.mediaBlobs)
          .insert(
            MediaBlobsCompanion.insert(
              mediaId: 'photo',
              variant: variant,
              bytes: Uint8List(1),
              byteSize: 1,
              lastUsedAt: stamp,
            ),
          );
    }

    await container.read(authControllerProvider.notifier).signOut();
    await tester.pumpAndSettle();

    final left = await db.select(db.mediaBlobs).get();
    expect(left.map((row) => row.variant), ['original']);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('sign-out warns about unsynced changes and keeps them', (
    tester,
  ) async {
    final auth = FakeAuthRepository(currentUser: testUser)..coupleId = 'couple';
    final (container, db) = await _pumpApp(tester, auth);
    final entries = (await db.select(db.memoryEntries).get()).length;
    await _go(tester, container, '/us');

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not in your account yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['signOut']);
    expect(_path(container), AuthRoutes.welcome);
    expect(await db.select(db.memoryEntries).get(), hasLength(entries));
    expect(await db.select(db.syncOperations).get(), isNotEmpty);
    await container.read(appDataProvider.notifier).pendingWrites;
  });
}
