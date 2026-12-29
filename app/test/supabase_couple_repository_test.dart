import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_env.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/remote/secure_session_storage.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGateway extends SupabaseGateway {
  _FakeGateway(this._handler)
    : super(SupabaseClient('https://test-ref.supabase.co', 'test-anon-key'));

  final Object? Function(String name, Map<String, dynamic>? params) _handler;
  final calls = <String>[];

  @override
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) async {
    calls.add(name);
    return _handler(name, params);
  }
}

void main() {
  group('SupabaseCoupleRepository', () {
    test('createCouple passes the name and returns the id', () async {
      final gateway = _FakeGateway((name, params) {
        expect(params, {'p_name': 'Us', 'p_timezone': 'Europe/Bucharest'});
        return 'couple-1';
      });

      final id = await SupabaseCoupleRepository(
        gateway,
      ).createCouple(name: 'Us', timezone: 'Europe/Bucharest');

      expect(id, 'couple-1');
      expect(gateway.calls, ['create_couple']);
    });

    test('createInvite returns the code', () async {
      final gateway = _FakeGateway((name, params) {
        expect(params, {'p_couple_id': 'couple-1'});
        return 'ABC123';
      });

      expect(
        await SupabaseCoupleRepository(gateway).createInvite('couple-1'),
        'ABC123',
      );
    });

    test('acceptInvite returns the couple id', () async {
      final gateway = _FakeGateway((name, params) {
        expect(params, {'p_code': 'ABC123'});
        return 'couple-1';
      });

      expect(
        await SupabaseCoupleRepository(gateway).acceptInvite('ABC123'),
        'couple-1',
      );
    });

    test('leaveCouple calls the RPC', () async {
      final gateway = _FakeGateway((name, params) {
        expect(params, {'p_couple_id': 'couple-1'});
        return null;
      });

      await SupabaseCoupleRepository(gateway).leaveCouple('couple-1');

      expect(gateway.calls, ['leave_couple']);
    });

    test('replacement actions call their RPCs', () async {
      final gateway = _FakeGateway((name, params) {
        expect(params, {'p_couple_id': 'couple-1'});
        return null;
      });
      final repository = SupabaseCoupleRepository(gateway);

      await repository.requestReplacement('couple-1');
      await repository.cancelReplacement('couple-1');
      await repository.confirmReplacement('couple-1');

      expect(gateway.calls, [
        'request_partner_replacement',
        'cancel_partner_replacement',
        'confirm_partner_replacement',
      ]);
    });

    test('RPC failures surface as typed app errors', () async {
      final gateway = _FakeGateway(
        (name, params) =>
            throw const PostgrestException(message: 'invite_invalid'),
      );

      await expectLater(
        SupabaseCoupleRepository(gateway).acceptInvite('nope'),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.inviteInvalid,
          ),
        ),
      );
    });
  });

  group('SupabaseCoupleRepository unexpected results', () {
    for (final result in <Object?>[null, 42]) {
      test('reports $result as an unknown app error', () async {
        final repository = SupabaseCoupleRepository(
          _FakeGateway((name, params) => result),
        );

        for (final call in [
          () => repository.createCouple(),
          () => repository.createInvite('couple-1'),
          () => repository.acceptInvite('ABC123'),
        ]) {
          await expectLater(
            call(),
            throwsA(
              isA<AppException>().having(
                (e) => e.code,
                'code',
                AppErrorCode.unknown,
              ),
            ),
          );
        }
      });
    }
  });

  group('SupabaseGateway.tryInitialize', () {
    final environment = AppEnvironment.fromDefines(
      url: 'https://test-ref.supabase.co',
      anonKey: 'test-anon-key',
    );

    test('returns null when initialisation throws', () async {
      final gateway = await SupabaseGateway.tryInitialize(
        environment,
        initializer: (_) async => throw StateError('storage unreadable'),
      );

      expect(gateway, isNull);
    });

    test('returns the gateway when initialisation succeeds', () async {
      final expected = _FakeGateway((name, params) => null);

      final gateway = await SupabaseGateway.tryInitialize(
        environment,
        initializer: (_) async => expected,
      );

      expect(gateway, same(expected));
    });
  });

  group('SupabaseGateway.initialize', () {
    test('refuses to start without configuration', () async {
      final missing = AppEnvironment.fromDefines(url: '', anonKey: '');

      await expectLater(
        SupabaseGateway.initialize(missing),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('SecureSessionStorage', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('persists, reads and removes the session', () async {
      final storage = SecureSessionStorage();
      await storage.initialize();

      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);

      await storage.persistSession('session-json');

      expect(await storage.hasAccessToken(), isTrue);
      expect(await storage.accessToken(), 'session-json');

      await storage.removePersistedSession();

      expect(await storage.hasAccessToken(), isFalse);
    });

    test('test and production sessions are kept apart', () async {
      await SecureSessionStorage(suffix: '-test').persistSession('test');
      await SecureGotrueAsyncStorage(
        suffix: '-test',
      ).setItem(key: 'verifier', value: 'v');

      expect(await SecureSessionStorage().accessToken(), isNull);
      expect(await SecureGotrueAsyncStorage().getItem(key: 'verifier'), isNull);
    });

    test('stores the PKCE verifier in secure storage', () async {
      final storage = SecureGotrueAsyncStorage();

      await storage.setItem(key: 'verifier', value: 'v');
      expect(await storage.getItem(key: 'verifier'), 'v');

      await storage.removeItem(key: 'verifier');
      expect(await storage.getItem(key: 'verifier'), isNull);
    });
  });
}
