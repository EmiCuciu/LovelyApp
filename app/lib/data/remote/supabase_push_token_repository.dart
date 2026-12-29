import '../repositories/push_token_repository.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

/// [PushTokenRepository] over the push token RPCs.
class SupabasePushTokenRepository implements PushTokenRepository {
  SupabasePushTokenRepository(this._gateway);

  final SupabaseGateway _gateway;

  @override
  Future<void> register(String token) => _rpc('register_push_token', token);

  @override
  Future<void> remove(String token) => _rpc('remove_push_token', token);

  Future<void> _rpc(String name, String token) =>
      guardSupabase(() => _gateway.rpc(name, params: {'p_token': token}));
}
