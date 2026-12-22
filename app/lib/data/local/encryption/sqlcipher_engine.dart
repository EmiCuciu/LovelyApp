import 'dart:io';

import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart';

import 'cipher_engine.dart';

/// Points `package:sqlite3` at SQLCipher.
///
/// Android loads `libsqlcipher.so` from `sqlcipher_flutter_libs`. Windows needs
/// no override: the plugin builds a SQLCipher `sqlite3.dll` that
/// `package:sqlite3` already loads (see `docs/DECISIONS.md`). Runs in the main
/// isolate and, through `isolateSetup`, in the database isolate.
Future<void> configureSqlCipher() async {
  if (Platform.isAndroid) {
    await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
}

const sqliteNotADatabase = 26;

String rawKeyPragma(final String key) => "PRAGMA key = \"x'$key'\"";

class SqlCipherEngine implements CipherEngine {
  const SqlCipherEngine();

  @override
  void ensureAvailable() {
    final Database database;
    try {
      database = sqlite3.openInMemory();
    } on ArgumentError {
      throw const LocalEncryptionUnavailableException();
    } on UnsupportedError {
      throw const LocalEncryptionUnavailableException();
    }
    try {
      if (database.select('PRAGMA cipher_version').isEmpty) {
        throw const LocalEncryptionUnavailableException();
      }
    } finally {
      database.dispose();
    }
  }

  @override
  void exportToEncrypted({
    required String plainPath,
    required String encryptedPath,
    required String key,
  }) {
    final database = sqlite3.open(plainPath);
    try {
      final version = database.select('PRAGMA user_version').first.columnAt(0);
      final target = encryptedPath.replaceAll("'", "''");
      database.execute(
        "ATTACH DATABASE '$target' AS encrypted KEY \"x'$key'\"",
      );
      database.select("SELECT sqlcipher_export('encrypted')");
      database.execute('PRAGMA encrypted.user_version = $version');
      database.execute('DETACH DATABASE encrypted');
    } finally {
      database.dispose();
    }
  }

  @override
  bool canOpen({required String path, required String key}) {
    final database = sqlite3.open(path);
    try {
      database.execute(rawKeyPragma(key));
      database.select('SELECT count(*) FROM sqlite_master');
      return true;
    } on SqliteException catch (error) {
      if (error.resultCode == sqliteNotADatabase) return false;
      rethrow;
    } finally {
      database.dispose();
    }
  }
}
