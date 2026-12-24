import 'dart:async';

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

  Future<List<Map<String, dynamic>>> entryRows(
    String coupleId, {
    required String columns,
    required List<String> orderBy,
    int? limit,
    String? anyOf,
    List<String>? ids,
    bool withoutPurged = false,
  }) async {
    var filter = _client
        .from('memory_entries')
        .select(columns)
        .eq('couple_id', coupleId);
    if (anyOf != null) filter = filter.or(anyOf);
    if (ids != null) filter = filter.inFilter('id', ids);
    if (withoutPurged) filter = filter.isFilter('purged_at', null);
    var query = filter.order(orderBy.first, ascending: true);
    for (final column in orderBy.skip(1)) {
      query = query.order(column, ascending: true);
    }
    return limit == null ? await query : await query.limit(limit);
  }

  Future<List<Map<String, dynamic>>> milestoneRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async {
    var query = _client
        .from('milestones')
        .select(
          'id, title, local_date, recurrence, created_at, updated_at, '
          'deleted_at, purged_at',
        )
        .eq('couple_id', coupleId);
    if (afterId != null) query = query.gt('id', afterId);
    return await query.order('id', ascending: true).limit(limit);
  }

  Future<List<Map<String, dynamic>>> profileRows() =>
      _client.from('profiles').select('id, display_name, locale');

  Future<Map<String, dynamic>?> coupleRow(String coupleId) => _client
      .from('couples')
      .select('name, anniversary_date, timezone')
      .eq('id', coupleId)
      .maybeSingle();

  Stream<void> coupleChanges(String coupleId) {
    RealtimeChannel? channel;
    late final StreamController<void> controller;
    void notify() {
      if (!controller.isClosed) controller.add(null);
    }

    controller = StreamController<void>(
      onListen: () {
        final subscribed = _client.channel('couple:$coupleId');
        for (final MapEntry(key: table, value: column)
            in realtimeTables.entries) {
          subscribed.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: column,
              value: coupleId,
            ),
            callback: (_) => notify(),
          );
        }
        channel = subscribed.subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) notify();
        });
      },
      onCancel: () async {
        if (channel case final active?) await _client.removeChannel(active);
      },
    );
    return controller.stream;
  }

  static const realtimeTables = {
    'memory_entries': 'couple_id',
    'day_pages': 'couple_id',
    'milestones': 'couple_id',
    'memberships': 'couple_id',
    'couples': 'id',
  };

  Future<void> updateCouple(String coupleId, Map<String, dynamic> values) =>
      _client.from('couples').update(values).eq('id', coupleId);

  /// Calls the Postgres function [name] and returns its result.
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) =>
      _client.rpc(name, params: params);
}
