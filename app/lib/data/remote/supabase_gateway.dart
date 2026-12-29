import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_env.dart';
import '../../core/auth_config.dart';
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
        detectSessionInUriPredicate: const AuthConfig().isAuthCallback,
        localStorage: SecureSessionStorage(suffix: environment.storageSuffix),
        pkceAsyncStorage: SecureGotrueAsyncStorage(
          suffix: environment.storageSuffix,
        ),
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

  GoTrueClient get auth => _client.auth;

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

  Future<String?> partnerName(String coupleId) async {
    final userId = currentUserId;
    if (userId == null) return null;
    final partner = await _client
        .from('memberships')
        .select('user_id')
        .eq('couple_id', coupleId)
        .eq('status', 'active')
        .neq('user_id', userId)
        .maybeSingle();
    if (partner == null) return null;
    final profile = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', partner['user_id'] as Object)
        .maybeSingle();
    return profile?['display_name'] as String? ?? '';
  }

  Future<Map<String, dynamic>?> replacementRow(String coupleId) => _client
      .from('partner_replacements')
      .select('requested_by, ready_at, expires_at')
      .eq('couple_id', coupleId)
      .maybeSingle();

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
          'deleted_at, purged_at, revision',
        )
        .eq('couple_id', coupleId);
    if (afterId != null) query = query.gt('id', afterId);
    return await query.order('id', ascending: true).limit(limit);
  }

  Future<List<Map<String, dynamic>>> dayCoverRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async {
    var query = _client
        .from('day_pages')
        .select('id, local_date, cover_media_id')
        .eq('couple_id', coupleId)
        .not('cover_media_id', 'is', null);
    if (afterId != null) query = query.gt('id', afterId);
    return await query.order('id', ascending: true).limit(limit);
  }

  Future<void> updateDayCover(String dayId, String mediaId) => _client
      .from('day_pages')
      .update({'cover_media_id': mediaId})
      .eq('id', dayId);

  Future<void> uploadObject(String path, Uint8List bytes) async {
    try {
      await _client.storage
          .from(mediaBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    } on StorageException catch (error) {
      if (error.statusCode != '409') rethrow;
    }
  }

  Future<int?> objectSize(String path) async {
    final slash = path.lastIndexOf('/');
    final name = path.substring(slash + 1);
    final objects = await _client.storage
        .from(mediaBucket)
        .list(path: path.substring(0, slash));
    for (final object in objects) {
      if (object.name == name) return object.metadata?['size'] as int?;
    }
    return null;
  }

  Future<void> removeObjects(List<String> paths) async {
    await _client.storage.from(mediaBucket).remove(paths);
  }

  Future<Uint8List> downloadObject(String path, Duration ttl) async {
    final url = await _client.storage
        .from(mediaBucket)
        .createSignedUrl(path, ttl.inSeconds);
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw StorageException(
        'download_failed',
        statusCode: '${response.statusCode}',
      );
    }
    return response.bodyBytes;
  }

  Future<void> upsertMedia(Map<String, dynamic> values) =>
      _client.from('media_attachments').upsert(values);

  Future<void> deleteMediaRow(String id) =>
      _client.from('media_attachments').delete().eq('id', id);

  Future<bool> isEntryPurged(String id) async {
    final row = await _client
        .from('memory_entries')
        .select('purged_at')
        .eq('id', id)
        .maybeSingle();
    return row?['purged_at'] != null;
  }

  Future<List<Map<String, dynamic>>> mediaRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async {
    var query = _client
        .from('media_attachments')
        .select(
          'id, entry_id, owner_id, storage_path, thumb_path, width, height, '
          'checksum, taken_at, created_at, deleted_at, description, position, '
          'byte_size',
        )
        .eq('couple_id', coupleId);
    if (afterId != null) query = query.gt('id', afterId);
    return await query.order('id', ascending: true).limit(limit);
  }

  Future<List<Map<String, dynamic>>> dateIdeaRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) => _coupleRows(
    'date_ideas',
    'id, title, details, status, planned_date, created_at',
    coupleId,
    limit: limit,
    afterId: afterId,
  );

  Future<List<Map<String, dynamic>>> commentRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) => _coupleRows(
    'comments',
    'id, entry_id, author_id, body, created_at',
    coupleId,
    limit: limit,
    afterId: afterId,
  );

  Future<List<Map<String, dynamic>>> reactionRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) => _coupleRows(
    'reactions',
    'id, entry_id, author_id, created_at',
    coupleId,
    limit: limit,
    afterId: afterId,
  );

  Future<List<Map<String, dynamic>>> _coupleRows(
    String table,
    String columns,
    String coupleId, {
    required int limit,
    String? afterId,
  }) async {
    var query = _client.from(table).select(columns).eq('couple_id', coupleId);
    if (afterId != null) query = query.gt('id', afterId);
    return await query.order('id', ascending: true).limit(limit);
  }

  static const mediaBucket = 'memories';

  Future<List<Map<String, dynamic>>> profileRows() => _client
      .from('profiles')
      .select('id, display_name, locale, avatar_path, deleted_at');

  Future<Map<String, dynamic>?> coupleRow(String coupleId) async {
    final rows = await _client.rpc(
      'couple_details',
      params: {'p_couple_id': coupleId},
    );
    return (rows as List).cast<Map<String, dynamic>>().firstOrNull;
  }

  Future<String?> joinedAt(String userId, String coupleId) async {
    final own = await _client
        .from('memberships')
        .select('joined_at')
        .eq('couple_id', coupleId)
        .eq('user_id', userId)
        .eq('status', 'active')
        .maybeSingle();
    return own?['joined_at'] as String?;
  }

  Future<String?> pairing(String userId, String coupleId) async {
    final partner = await _client
        .from('memberships')
        .select('user_id, joined_at')
        .eq('couple_id', coupleId)
        .eq('status', 'active')
        .neq('user_id', userId)
        .maybeSingle();
    if (partner == null) return null;
    return '${partner['user_id']}@${partner['joined_at']}';
  }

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

  Future<void> invokeFunction(String name, Map<String, dynamic> body) =>
      _client.functions.invoke(name, body: body);

  /// Calls the Postgres function [name] and returns its result.
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) =>
      _client.rpc(name, params: params);
}
