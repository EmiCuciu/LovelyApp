@Tags(['integration'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/remote/supabase_auth_repository.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:lovely_app/data/remote/supabase_sync_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('LOCAL_SUPABASE_URL');
const _anonKey = String.fromEnvironment('LOCAL_SUPABASE_ANON_KEY');
const _serviceKey = String.fromEnvironment('LOCAL_SUPABASE_SERVICE_KEY');
const _password = 'deletion-test-password';
const _day = '2026-12-12';

SupabaseClient _client(String key) => SupabaseClient(
  _url,
  key,
  authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
);

void main() {
  final skip = _url.isEmpty || _anonKey.isEmpty || _serviceKey.isEmpty
      ? 'needs the local Supabase stack'
      : false;

  test(
    'deleting an account through the function',
    () async {
      final admin = _client(_serviceKey);
      final run = DateTime.now().microsecondsSinceEpoch;

      Future<(SupabaseClient, String, String)> member(String name) async {
        final email = '$name-$run@example.test';
        final created = await admin.auth.admin.createUser(
          AdminUserAttributes(
            email: email,
            password: _password,
            emailConfirm: true,
            userMetadata: {'display_name': name},
          ),
        );
        final client = _client(_anonKey);
        await client.auth.signInWithPassword(email: email, password: _password);
        return (client, created.user!.id, email);
      }

      final (emi, emiId, emiEmail) = await member('emi');
      final (mia, _, _) = await member('mia');
      final couples = SupabaseCoupleRepository(SupabaseGateway(emi));
      final coupleId = await couples.createCouple();
      await SupabaseCoupleRepository(
        SupabaseGateway(mia),
      ).acceptInvite(await couples.createInvite(coupleId));

      final shared = '${emiId.substring(0, 24)}000000000001';
      final private = '${emiId.substring(0, 24)}000000000002';
      for (final (id, visibility) in [
        (shared, 'shared'),
        (private, 'private'),
      ]) {
        await emi.rpc(
          'push_entry',
          params: {
            'p_id': id,
            'p_couple_id': coupleId,
            'p_local_date': _day,
            'p_kind': 'memory',
            'p_visibility': visibility,
            'p_reveal_date': null,
            'p_created_at': '${_day}T10:00:00Z',
            'p_deleted_at': null,
            'p_body': visibility,
            'p_title': '',
            'p_recurrence': 'none',
            'p_is_milestone': false,
          },
        );
      }
      final photo = '$coupleId/$emiId/$private/display.jpg';
      await emi.storage
          .from(SupabaseGateway.mediaBucket)
          .uploadBinary(
            photo,
            Uint8List.fromList([1, 2, 3]),
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      const mediaId = '00000000-0000-4000-8000-000000000013';
      final kept = '$coupleId/$emiId/$mediaId/display.jpg';
      await emi.storage
          .from(SupabaseGateway.mediaBucket)
          .uploadBinary(
            kept,
            Uint8List.fromList([4, 5, 6]),
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      await emi.from('media_attachments').insert({
        'id': mediaId,
        'couple_id': coupleId,
        'entry_id': shared,
        'owner_id': emiId,
        'storage_path': kept,
      });

      final account = SupabaseAuthRepository(SupabaseGateway(emi));
      await expectLater(
        account.deleteAccount('not-the-password'),
        throwsA(
          isA<AppException>().having(
            (error) => error.code,
            'code',
            AppErrorCode.invalidCredentials,
          ),
        ),
      );
      expect(await account.accountExists(), isTrue);
      await account.deleteAccount(_password);
      expect(await account.accountExists(), isFalse);
      expect(
        await mia.storage.from(SupabaseGateway.mediaBucket).download(kept),
        [4, 5, 6],
      );

      await expectLater(
        _client(
          _anonKey,
        ).auth.signInWithPassword(email: emiEmail, password: _password),
        throwsA(isA<AuthException>()),
      );
      final visible = await mia.from('memory_entries').select('id');
      expect([for (final row in visible) row['id']], [shared]);
      final profile = (await SupabaseSyncRemote(
        SupabaseGateway(mia),
      ).profiles()).singleWhere((p) => p.id == emiId);
      expect((profile.displayName, profile.former), ('', true));
      await expectLater(
        admin.storage.from(SupabaseGateway.mediaBucket).download(photo),
        throwsA(isA<StorageException>()),
      );

      await emi.dispose();
      await mia.dispose();
      await admin.dispose();
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
