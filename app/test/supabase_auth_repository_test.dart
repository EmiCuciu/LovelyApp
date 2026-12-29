import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/auth_config.dart';
import 'package:lovely_app/data/remote/supabase_auth_repository.dart';
import 'package:lovely_app/data/remote/supabase_error_mapper.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:lovely_app/data/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

class _MemoryStorage extends GotrueAsyncStorage {
  final values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => values[key];

  @override
  Future<void> removeItem({required String key}) async => values.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async =>
      values[key] = value;
}

String _segment(Map<String, Object> value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

const _user = {
  'id': 'user-1',
  'aud': 'authenticated',
  'email': 'emi@example.com',
  'created_at': '2026-12-25T00:00:00Z',
  'app_metadata': <String, Object>{},
  'user_metadata': <String, Object>{},
};

final _session = {
  'access_token':
      '${_segment({'alg': 'HS256'})}.'
      '${_segment({'sub': 'user-1', 'exp': 4102444800})}.signature',
  'refresh_token': 'refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': _user,
};

class _StubAuth extends GoTrueClient {
  _StubAuth(this.states) : super(autoRefreshToken: false);

  final Stream<AuthState> states;

  @override
  Stream<AuthState> get onAuthStateChange => states;
}

class _StubGateway extends SupabaseGateway {
  _StubGateway(Stream<AuthState> states)
    : _auth = _StubAuth(states),
      super(SupabaseClient('https://test-ref.supabase.co', 'test-anon-key'));

  final GoTrueClient _auth;

  @override
  GoTrueClient get auth => _auth;
}

Future<List<Object>> _streamErrors(List<Object> raised) async {
  final states = StreamController<AuthState>();
  final errors = <Object>[];
  final subscription = SupabaseAuthRepository(
    _StubGateway(states.stream),
  ).events.listen((_) {}, onError: errors.add);
  addTearDown(subscription.cancel);
  for (final error in raised) {
    states.addError(error);
  }
  await states.close();
  await Future<void>.delayed(Duration.zero);
  return errors;
}

class _Server {
  final requests = <http.Request>[];
  final answers = <String, (int, Object)>{};

  Map<String, dynamic> body(int index) =>
      jsonDecode(requests[index].body) as Map<String, dynamic>;

  SupabaseAuthRepository connect() {
    final client = SupabaseClient(
      'https://test-ref.supabase.co',
      'test-anon-key',
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: _MemoryStorage(),
      ),
      httpClient: MockClient((request) async {
        requests.add(request);
        final (status, answer) =
            answers[request.url.pathSegments.last] ?? (200, <String, Object>{});
        return http.Response(
          jsonEncode(answer),
          status,
          headers: {
            'content-type': 'application/json',
            'x-supabase-api-version': '2024-01-01',
          },
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return SupabaseAuthRepository(SupabaseGateway(client));
  }
}

void main() {
  late _Server server;
  late SupabaseAuthRepository repository;
  late List<AuthEvent> events;

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    server = _Server();
    repository = server.connect();
    events = [];
    final subscription = repository.events.listen(events.add);
    addTearDown(subscription.cancel);
  });

  test('a password sign-in is reported as a plain session', () async {
    server.answers['token'] = (200, _session);

    await repository.signIn(email: 'emi@example.com', password: 'password');
    await settle();

    expect(events.last.user!.id, 'user-1');
    expect(events.last.user!.email, 'emi@example.com');
    expect(events.last.recovery, isFalse);
    expect(repository.currentUser!.id, 'user-1');
  });

  test('a recovery code is reported as a recovery', () async {
    server.answers['verify'] = (200, _session);

    final completed = await repository.verifyCode(
      email: 'emi@example.com',
      code: '12345678',
      purpose: AuthCodePurpose.recovery,
    );
    await settle();

    expect(completed, isTrue);
    expect(events.last.recovery, isTrue);
  });

  for (final (purpose, type) in const [
    (AuthCodePurpose.signUp, 'signup'),
    (AuthCodePurpose.recovery, 'recovery'),
    (AuthCodePurpose.emailChange, 'email_change'),
  ]) {
    test('${purpose.name} codes are verified as $type', () async {
      server.answers['verify'] = (200, _session);

      await repository.verifyCode(
        email: 'emi@example.com',
        code: '12345678',
        purpose: purpose,
      );

      expect(server.body(0)['type'], type);
      expect(server.body(0)['token'], '12345678');
    });
  }

  test('the first of two email change codes is not completion', () async {
    server.answers['verify'] = (200, {'msg': 'confirm the other', 'code': 200});

    final completed = await repository.verifyCode(
      email: 'emi@example.com',
      code: '12345678',
      purpose: AuthCodePurpose.emailChange,
    );

    expect(completed, isFalse);
    expect(repository.currentUser, isNull);
  });

  test('sign-up and reset links return to the app', () async {
    server.answers['signup'] = (200, _user);

    final signedIn = await repository.signUp(
      email: 'emi@example.com',
      password: 'long enough pw',
      displayName: 'Emi',
      locale: 'ro',
    );
    await repository.sendPasswordReset('emi@example.com');

    expect(signedIn, isFalse);
    expect(server.body(0)['data'], {'display_name': 'Emi', 'locale': 'ro'});
    for (final request in server.requests) {
      expect(
        request.url.queryParameters['redirect_to'],
        const AuthConfig().redirectUrl,
      );
    }
  });

  test('a rejected password becomes a typed error', () async {
    server.answers['token'] = (
      400,
      {'code': 'invalid_credentials', 'msg': 'Invalid login credentials'},
    );

    await expectLater(
      repository.signIn(email: 'emi@example.com', password: 'nope'),
      throwsA(
        isA<AppException>().having(
          (error) => error.code,
          'code',
          AppErrorCode.invalidCredentials,
        ),
      ),
    );
  });

  test('sign-out succeeds when only the server call fails', () async {
    server.answers['token'] = (200, _session);
    server.answers['logout'] = (500, {'msg': 'down'});
    await repository.signIn(email: 'emi@example.com', password: 'password');

    await repository.signOut();
    await settle();

    expect(repository.currentUser, isNull);
    expect(events.last.user, isNull);
  });

  test('account deletion sends the password to the function', () async {
    await repository.deleteAccount('secret-password');

    expect(server.requests.single.url.path, '/functions/v1/delete-account');
    expect(server.body(0), {'password': 'secret-password'});
  });

  test('a refused account deletion becomes a typed error', () async {
    server.answers['delete-account'] = (403, {'code': 'invalid_credentials'});

    await expectLater(
      repository.deleteAccount('nope'),
      throwsA(
        isA<AppException>().having(
          (error) => error.code,
          'code',
          AppErrorCode.invalidCredentials,
        ),
      ),
    );
  });

  test('a deleted account no longer exists', () async {
    server.answers['token'] = (200, _session);
    await repository.signIn(email: 'emi@example.com', password: 'password');

    server.answers['user'] = (200, _session['user'] as Object);
    expect(await repository.accountExists(), isTrue);

    server.answers['user'] = (
      403,
      {'code': 'user_not_found', 'msg': 'User does not exist'},
    );
    expect(await repository.accountExists(), isFalse);

    server.answers['user'] = (500, {'msg': 'down'});
    await expectLater(repository.accountExists(), throwsA(isA<AppException>()));
  });

  test('a failed link reaches the stream as linkInvalid', () async {
    final errors = await _streamErrors([
      const AuthException(
        'Email link is invalid or has expired',
        statusCode: 'otp_expired',
        code: 'access_denied',
      ),
      const AuthException('Code verifier could not be found in local storage.'),
    ]);

    expect(errors.map((error) => (error as AppException).code), [
      AppErrorCode.linkInvalid,
      AppErrorCode.linkInvalid,
    ]);
  });

  test('other stream errors are not reported as a bad link', () async {
    final errors = await _streamErrors([
      AuthRetryableFetchException(),
      const AuthException('Session expired.', code: 'session_expired'),
      StateError('refresh'),
    ]);

    expect(errors, isEmpty);
  });

  test('every auth error code has its own message', () {
    const codes = {
      'invalid_credentials': AppErrorCode.invalidCredentials,
      'email_not_confirmed': AppErrorCode.emailNotConfirmed,
      'email_exists': AppErrorCode.emailExists,
      'user_already_exists': AppErrorCode.emailExists,
      'weak_password': AppErrorCode.weakPassword,
      'same_password': AppErrorCode.samePassword,
      'otp_expired': AppErrorCode.codeInvalid,
      'over_request_rate_limit': AppErrorCode.rateLimited,
      'over_email_send_rate_limit': AppErrorCode.rateLimited,
      'validation_failed': AppErrorCode.invalidData,
    };

    for (final MapEntry(:key, :value) in codes.entries) {
      final error = AuthApiException(key, statusCode: '403', code: key);
      expect(mapSupabaseError(error).code, value, reason: key);
    }
  });
}
