import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/auth_config.dart';
import 'package:lovely_app/core/auth_redirect.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/auth/auth_controller.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/auth_repository.dart';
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

Future<(ProviderContainer, AppDatabase)> _pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  bool welcomeSeen = true,
  String? owner,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 1000);
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(welcomeSeen: welcomeSeen);
  final db = await openMemoryDatabase(seed: data);
  if (owner != null) await SyncAccount(db).claimUser(owner);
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
