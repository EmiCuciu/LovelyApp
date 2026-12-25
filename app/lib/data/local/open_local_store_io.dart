import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'encryption/database_key_store.dart';
import 'encryption/encrypted_store_opener.dart';
import 'encryption/sqlcipher_engine.dart';
import 'local_store.dart';

/// Opens the encrypted SQLCipher database in the application documents
/// directory, keyed by the platform key store.
///
/// Encrypts an existing plaintext database on first start after the update.
Future<LocalStore> openLocalStore({String suffix = ''}) async {
  final stopwatch = Stopwatch()..start();
  await configureSqlCipher();
  sqlite3.tempDirectory = (await getTemporaryDirectory()).path;
  final prepared = await EncryptedStoreOpener(
    keyStore: SecureDatabaseKeyStore(suffix: suffix),
    engine: const SqlCipherEngine(),
    directory: await getApplicationDocumentsDirectory(),
    name: 'lovely$suffix',
  ).prepare();
  final key = prepared.key;
  final executor = NativeDatabase.createInBackground(
    prepared.file,
    isolateSetup: configureSqlCipher,
    setup: (database) => database.execute(rawKeyPragma(key)),
  );
  debugPrint(
    'Encrypted store ready in ${stopwatch.elapsedMilliseconds} ms '
    '(migrated: ${prepared.migrated}, keyLost: ${prepared.keyLost})',
  );
  return LocalStore(executor: executor, keyLost: prepared.keyLost);
}
