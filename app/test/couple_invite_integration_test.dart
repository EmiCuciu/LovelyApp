@Tags(['integration'])
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('LOCAL_SUPABASE_URL');
const _anonKey = String.fromEnvironment('LOCAL_SUPABASE_ANON_KEY');
const _serviceKey = String.fromEnvironment('LOCAL_SUPABASE_SERVICE_KEY');

SupabaseClient _client(String key) => SupabaseClient(
  _url,
  key,
  authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
);

Matcher _fails(AppErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  final local = const {'127.0.0.1', 'localhost'}.contains(Uri.parse(_url).host);

  test(
    'A creates, B joins and nobody else can',
    () async {
      final admin = _client(_serviceKey);
      final created = <String>[];
      final clients = <SupabaseClient>[admin];
      final gateways = <String, SupabaseGateway>{};
      addTearDown(() async {
        for (final id in created) {
          await admin.auth.admin.deleteUser(id);
        }
        for (final client in clients) {
          await client.dispose();
        }
      });
      final run = DateTime.now().microsecondsSinceEpoch;
      Future<(SupabaseClient, SupabaseCoupleRepository)> member(
        String name,
      ) async {
        final email = '$name-$run@example.test';
        final password = 'local only $run';
        final user = await admin.auth.admin.createUser(
          AdminUserAttributes(
            email: email,
            password: password,
            emailConfirm: true,
            userMetadata: {'display_name': name},
          ),
        );
        created.add(user.user!.id);
        final client = _client(_anonKey);
        clients.add(client);
        await client.auth.signInWithPassword(email: email, password: password);
        final gateway = gateways[name] = SupabaseGateway(client);
        return (client, SupabaseCoupleRepository(gateway));
      }

      final (_, a) = await member('A');
      final (_, b) = await member('B');
      final (_, c) = await member('C');

      final coupleId = await a.createCouple(timezone: 'Europe/Bucharest');
      final replaced = await a.createInvite(coupleId);
      final code = await a.createInvite(coupleId);
      expect(await a.partnerName(coupleId), isNull);
      await expectLater(
        c.acceptInvite(replaced),
        _fails(AppErrorCode.inviteExpired),
      );

      expect(await b.acceptInvite(code), coupleId);
      expect(await a.partnerName(coupleId), 'B');
      expect(await b.partnerName(coupleId), 'A');
      await expectLater(c.acceptInvite(code), _fails(AppErrorCode.inviteUsed));
      await expectLater(
        c.acceptInvite('0' * 32),
        _fails(AppErrorCode.inviteInvalid),
      );

      final leftover = 'f' * 32;
      await admin.from('invites').insert({
        'couple_id': coupleId,
        'code_hash': sha256.convert(utf8.encode('$leftover$run')).toString(),
        'created_by': created.first,
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toUtc()
            .toIso8601String(),
      });
      await expectLater(
        c.acceptInvite('$leftover$run'),
        _fails(AppErrorCode.coupleFull),
      );

      await b.leaveCouple(coupleId);
      expect(await a.partnerName(coupleId), isNull);
      expect(await b.acceptInvite(await a.createInvite(coupleId)), coupleId);

      await gateways['A']!.updateCouple(coupleId, {
        'name': 'Ours',
        'anniversary_date': '2020-02-02',
      });
      expect((await gateways['A']!.coupleRow(coupleId))!['name'], 'Ours');
      final withB = await gateways['A']!.pairing(created.first, coupleId);

      expect(await a.replacement(coupleId), isNull);
      await a.requestReplacement(coupleId);
      expect((await b.replacement(coupleId))!.requestedBy, created.first);
      await expectLater(
        a.confirmReplacement(coupleId),
        _fails(AppErrorCode.replacementNotReady),
      );
      await b.cancelReplacement(coupleId);
      expect(await a.replacement(coupleId), isNull);

      await a.requestReplacement(coupleId);
      final past = DateTime.now().subtract(const Duration(hours: 1));
      await admin
          .from('partner_replacements')
          .update({'ready_at': past.toUtc().toIso8601String()})
          .eq('couple_id', coupleId);
      await a.confirmReplacement(coupleId);
      expect(await a.partnerName(coupleId), isNull);
      expect(await c.acceptInvite(await a.createInvite(coupleId)), coupleId);
      expect(await a.partnerName(coupleId), 'C');
      final newcomer = (await gateways['C']!.coupleRow(coupleId))!;
      expect((newcomer['name'], newcomer['anniversary_date']), (null, null));
      expect(
        await gateways['A']!.pairing(created.first, coupleId),
        isNot(withB),
      );
    },
    skip: local ? false : 'needs the local Supabase stack, see app/README.md',
  );
}
