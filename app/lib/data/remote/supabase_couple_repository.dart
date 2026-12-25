import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_error.dart';
import '../repositories/couple_repository.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

/// [CoupleRepository] over the `create_couple`, `create_invite`,
/// `accept_invite` and `leave_couple` RPCs.
class SupabaseCoupleRepository implements CoupleRepository {
  SupabaseCoupleRepository(this._gateway);

  final SupabaseGateway _gateway;

  @override
  Future<String> createCouple({String? name, String? timezone}) =>
      _stringRpc('create_couple', {'p_name': name, 'p_timezone': ?timezone});

  @override
  Future<String?> partnerName(String coupleId) =>
      guardSupabase(() => _gateway.partnerName(coupleId));

  @override
  Future<String> createInvite(String coupleId) =>
      _stringRpc('create_invite', {'p_couple_id': coupleId});

  @override
  Future<String> acceptInvite(String code) =>
      _stringRpc('accept_invite', {'p_code': code});

  @override
  Future<void> leaveCouple(String coupleId) => guardSupabase(
    () => _gateway.rpc('leave_couple', params: {'p_couple_id': coupleId}),
  );

  Future<String> _stringRpc(String name, Map<String, dynamic> params) =>
      guardSupabase(() async {
        final result = await _gateway.rpc(name, params: params);
        if (result is! String) {
          throw AppException(AppErrorCode.unknown, cause: result);
        }
        return result;
      });
}

/// Overridden in `main` once Supabase is initialised; absent in offline-only
/// widget tests and when initialisation fails.
final supabaseGatewayProvider = Provider<SupabaseGateway>(
  (ref) => throw StateError('SupabaseGateway has not been initialised'),
);

final coupleRepositoryProvider = Provider<CoupleRepository>(
  (ref) => SupabaseCoupleRepository(ref.watch(supabaseGatewayProvider)),
);
