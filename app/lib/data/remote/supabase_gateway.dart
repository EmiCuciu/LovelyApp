import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_env.dart';
import 'secure_session_storage.dart';

/// The single place the app creates and exposes its Supabase client.
///
/// Only the data layer may use it; the UI talks to repository interfaces and
/// never imports `supabase_flutter`.
class SupabaseGateway {
  SupabaseGateway(this._client);

  final SupabaseClient _client;

  /// Initialises Supabase from the build configuration with a secure session
  /// store. The [environment] must have a usable configuration.
  static Future<SupabaseGateway> initialize(AppEnvironment environment) async {
    final url = environment.supabaseUrl;
    final anonKey = environment.supabaseAnonKey;
    if (!environment.hasConfig || url == null || anonKey == null) {
      throw StateError('Supabase configuration is missing');
    }
    final supabase = await Supabase.initialize(
      url: url,
      publishableKey: anonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureSessionStorage(),
        pkceAsyncStorage: SecureGotrueAsyncStorage(),
      ),
    );
    return SupabaseGateway(supabase.client);
  }

  /// Like [initialize] but returns null when the backend cannot be set up, for
  /// example because the secure storage is unreadable, so the app can still
  /// start offline.
  static Future<SupabaseGateway?> tryInitialize(
    AppEnvironment environment, {
    Future<SupabaseGateway> Function(AppEnvironment environment) initializer =
        initialize,
  }) async {
    try {
      return await initializer(environment);
    } catch (error) {
      debugPrint('Supabase initialisation failed: ${error.runtimeType}');
      return null;
    }
  }

  String? get currentUserId => _client.auth.currentUser?.id;

  Stream<void> get sessionChanges => _client.auth.onAuthStateChange.map((_) {});

  Future<String?> activeCoupleId(String userId) async {
    final row = await _client
        .from('memberships')
        .select('couple_id')
        .eq('user_id', userId)
        .eq('status', 'active')
        .maybeSingle();
    return row?['couple_id'] as String?;
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> values) =>
      _client.from('profiles').update(values).eq('id', userId);

  Future<void> updateCouple(String coupleId, Map<String, dynamic> values) =>
      _client.from('couples').update(values).eq('id', coupleId);

  /// Calls the Postgres function [name] and returns its result.
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) =>
      _client.rpc(name, params: params);
}
