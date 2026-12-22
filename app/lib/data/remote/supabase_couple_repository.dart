import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/couple_repository.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

/// [CoupleRepository] over the `create_couple`, `create_invite`,
/// `accept_invite` and `leave_couple` RPCs.
class SupabaseCoupleRepository implements CoupleRepository {
  SupabaseCoupleRepository(this._gateway);

  final SupabaseGateway _gateway;

  @override
  Future<String> createCouple({String? name}) => guardSupabase(
    () async =>
        await _gateway.rpc('create_couple', params: {'p_name': name}) as String,
  );

  @override
  Future<String> createInvite(String coupleId) => guardSupabase(
    () async =>
        await _gateway.rpc('create_invite', params: {'p_couple_id': coupleId})
            as String,
  );

  @override
  Future<String> acceptInvite(String code) => guardSupabase(
    () async =>
        await _gateway.rpc('accept_invite', params: {'p_code': code}) as String,
  );

  @override
  Future<void> leaveCouple(String coupleId) => guardSupabase(
    () => _gateway.rpc('leave_couple', params: {'p_couple_id': coupleId}),
  );
}

/// Overridden in `main` once Supabase is initialised; absent in offline-only
/// widget tests.
final supabaseGatewayProvider = Provider<SupabaseGateway>(
  (ref) => throw StateError('SupabaseGateway has not been initialised'),
);

final coupleRepositoryProvider = Provider<CoupleRepository>(
  (ref) => SupabaseCoupleRepository(ref.watch(supabaseGatewayProvider)),
);
