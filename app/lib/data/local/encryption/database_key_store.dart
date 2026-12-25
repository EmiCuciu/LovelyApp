import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Platform boundary for the key that encrypts the local database.
///
/// Android keeps it behind the Android Keystore and Windows behind DPAPI, both
/// through `flutter_secure_storage`. Android never resets the storage on a
/// decrypt error: the error propagates so a transient Keystore failure cannot
/// destroy the key; tests use an in-memory fake.
abstract class DatabaseKeyStore {
  Future<String?> read();

  Future<void> write(String key);

  Future<void> delete();
}

class SecureDatabaseKeyStore implements DatabaseKeyStore {
  const SecureDatabaseKeyStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(resetOnError: false),
    ),
    this.suffix = '',
  }) : _storage = storage;

  static const storageKey = 'lovely_local_database_key_v1';

  final FlutterSecureStorage _storage;
  final String suffix;

  String get _key => '$storageKey$suffix';

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String key) => _storage.write(key: _key, value: key);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}
