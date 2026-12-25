import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _sessionStorageKey = 'lovely.supabase.session';

/// Persists the Supabase session in the platform keystore instead of plain
/// SharedPreferences.
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({FlutterSecureStorage? storage, String suffix = ''})
    : _storage = storage ?? const FlutterSecureStorage(),
      _key = '$_sessionStorageKey$suffix';

  final FlutterSecureStorage _storage;
  final String _key;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _key);

  @override
  Future<String?> accessToken() => _storage.read(key: _key);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _key, value: persistSessionString);
}

/// Keeps the PKCE code verifier in the platform keystore too.
class SecureGotrueAsyncStorage extends GotrueAsyncStorage {
  SecureGotrueAsyncStorage({FlutterSecureStorage? storage, this.suffix = ''})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final String suffix;

  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: '$key$suffix');

  @override
  Future<void> removeItem({required String key}) =>
      _storage.delete(key: '$key$suffix');

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: '$key$suffix', value: value);
}
