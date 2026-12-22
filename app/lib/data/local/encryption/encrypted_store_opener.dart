import 'dart:io';

import 'package:path/path.dart' as p;

import 'cipher_engine.dart';
import 'database_key.dart';
import 'database_key_store.dart';

/// A database file that is ready to be opened with [key].
class PreparedStore {
  const PreparedStore({
    required this.file,
    required this.key,
    this.keyLost = false,
    this.migrated = false,
  });

  final File file;
  final String key;
  final bool keyLost;
  final bool migrated;
}

/// Makes sure the database file is encrypted with the stored key before drift
/// opens it.
///
/// - A new install gets a fresh random key.
/// - An existing plaintext database is exported into an encrypted copy, the
///   copy is verified, and only then replaces the original, which is deleted.
///   A failure at any point leaves the plaintext file in place.
/// - An encrypted file whose key is gone cannot be read. It is set aside and
///   [PreparedStore.keyLost] is set: everything synced is rebuilt from the
///   server, only unsent outbox items are lost. The unreadable file is renamed to
///   `.keylost-<timestamp>`, not deleted, so it can still be recovered.
class EncryptedStoreOpener {
  EncryptedStoreOpener({
    required DatabaseKeyStore keyStore,
    required CipherEngine engine,
    required Directory directory,
    this.name = 'lovely',
  }) : _keyStore = keyStore,
       _engine = engine,
       _directory = directory;

  static const sqliteHeader = 'SQLite format 3\u0000';
  static const _sidecarSuffixes = ['-wal', '-shm', '-journal'];

  final DatabaseKeyStore _keyStore;
  final CipherEngine _engine;
  final Directory _directory;
  final String name;

  String get _path => p.join(_directory.path, '$name.sqlite');

  Future<PreparedStore> prepare() async {
    _engine.ensureAvailable();
    final file = File(_path);
    final stored = await _keyStore.read();
    final storedKey = DatabaseKey.isValid(stored) ? stored : null;
    await _recoverInterruptedMigration(file, storedKey);
    final state = await _inspect(file);

    switch (state) {
      case _FileState.missing:
        return PreparedStore(file: file, key: storedKey ?? await _createKey());
      case _FileState.plaintext:
        final key = storedKey ?? await _createKey();
        await _migratePlaintext(file, key);
        return PreparedStore(file: file, key: key, migrated: true);
      case _FileState.encrypted:
        if (storedKey != null &&
            _engine.canOpen(path: file.path, key: storedKey)) {
          return PreparedStore(file: file, key: storedKey);
        }
        await _setAsideUnreadable(file);
        return PreparedStore(
          file: file,
          key: await _createKey(),
          keyLost: true,
        );
    }
  }

  Future<void> _recoverInterruptedMigration(
    File file,
    String? storedKey,
  ) async {
    final backupFile = File('${file.path}.plaintext-backup');
    final encryptedFile = File('${file.path}.encrypting');
    if (await backupFile.exists()) {
      if (!await file.exists()) {
        await backupFile.rename(file.path);
      } else if (await _isUsable(file, storedKey)) {
        await backupFile.delete();
      }
    }
    if (await file.exists()) await _deleteIfExists(encryptedFile);
  }

  Future<bool> _isUsable(File file, String? storedKey) async {
    final header = await _readHeader(file);
    if (String.fromCharCodes(header) == sqliteHeader) return true;
    return storedKey != null &&
        _engine.canOpen(path: file.path, key: storedKey);
  }

  Future<void> _setAsideUnreadable(File file) async {
    final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final suffix = '.keylost-$stamp';
    await file.rename('${file.path}$suffix');
    for (final sidecar in _sidecarSuffixes) {
      final extra = File('${file.path}$sidecar');
      if (await extra.exists()) await extra.rename('${extra.path}$suffix');
    }
  }

  Future<String> _createKey() async {
    final key = DatabaseKey.generate();
    await _keyStore.write(key);
    return key;
  }

  Future<_FileState> _inspect(File file) async {
    if (!await file.exists()) return _FileState.missing;
    final header = await _readHeader(file);
    if (header.isEmpty) {
      await _deleteIfExists(file);
      return _FileState.missing;
    }
    return String.fromCharCodes(header) == sqliteHeader
        ? _FileState.plaintext
        : _FileState.encrypted;
  }

  Future<List<int>> _readHeader(File file) async {
    final handle = await file.open();
    try {
      return await handle.read(sqliteHeader.length);
    } finally {
      await handle.close();
    }
  }

  Future<void> _migratePlaintext(File file, String key) async {
    final encryptedFile = File('${file.path}.encrypting');
    final backupFile = File('${file.path}.plaintext-backup');
    await _deleteIfExists(encryptedFile);
    await _deleteIfExists(backupFile);
    try {
      _engine.exportToEncrypted(
        plainPath: file.path,
        encryptedPath: encryptedFile.path,
        key: key,
      );
      if (!_engine.canOpen(path: encryptedFile.path, key: key)) {
        throw FileSystemException(
          'Encrypted copy failed verification',
          encryptedFile.path,
        );
      }
    } catch (_) {
      await _deleteIfExists(encryptedFile);
      rethrow;
    }
    await _deleteSidecars(file);
    await file.rename(backupFile.path);
    try {
      await encryptedFile.rename(file.path);
    } catch (_) {
      await backupFile.rename(file.path);
      await _deleteIfExists(encryptedFile);
      rethrow;
    }
    await _deleteIfExists(backupFile);
  }

  Future<void> _deleteSidecars(File file) async {
    for (final suffix in _sidecarSuffixes) {
      await _deleteIfExists(File('${file.path}$suffix'));
    }
  }

  Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) await file.delete();
  }
}

enum _FileState { missing, plaintext, encrypted }
