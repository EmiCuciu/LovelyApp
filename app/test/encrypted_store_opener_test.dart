import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/local/encryption/cipher_engine.dart';
import 'package:lovely_app/data/local/encryption/database_key.dart';
import 'package:lovely_app/data/local/encryption/database_key_store.dart';
import 'package:lovely_app/data/local/encryption/encrypted_store_opener.dart';
import 'package:path/path.dart' as p;

class FakeKeyStore implements DatabaseKeyStore {
  FakeKeyStore([this.value]);

  String? value;
  int writes = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String key) async {
    writes++;
    value = key;
  }

  @override
  Future<void> delete() async => value = null;
}

class FakeCipherEngine implements CipherEngine {
  FakeCipherEngine({this.available = true, this.failExport = false});

  static const encryptedMarker = 'ENCRYPTED:';

  final bool available;
  final bool failExport;
  int exports = 0;

  @override
  void ensureAvailable() {
    if (!available) throw const LocalEncryptionUnavailableException();
  }

  @override
  void exportToEncrypted({
    required String plainPath,
    required String encryptedPath,
    required String key,
  }) {
    exports++;
    if (failExport) throw const FileSystemException('export failed');
    final plain = File(plainPath).readAsStringSync();
    File(encryptedPath).writeAsStringSync('$encryptedMarker$key:$plain');
  }

  @override
  bool canOpen({required String path, required String key}) =>
      File(path).readAsStringSync().startsWith('$encryptedMarker$key:');
}

void main() {
  late Directory directory;
  late File database;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('lovely_store_test');
    database = File(p.join(directory.path, 'lovely.sqlite'));
    addTearDown(() => directory.deleteSync(recursive: true));
  });

  EncryptedStoreOpener opener(DatabaseKeyStore keys, CipherEngine engine) =>
      EncryptedStoreOpener(
        keyStore: keys,
        engine: engine,
        directory: directory,
      );

  void writePlaintext(String content) => database.writeAsStringSync(
    '${EncryptedStoreOpener.sqliteHeader}$content',
  );

  test('a new install generates and stores a random key', () async {
    final keys = FakeKeyStore();
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    expect(DatabaseKey.isValid(prepared.key), isTrue);
    expect(keys.value, prepared.key);
    expect(prepared.keyLost, isFalse);
    expect(prepared.migrated, isFalse);
  });

  test('a new install reuses an existing valid key', () async {
    final existing = DatabaseKey.generate(random: Random(1));
    final keys = FakeKeyStore(existing);
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    expect(prepared.key, existing);
    expect(keys.writes, 0);
  });

  test('an invalid stored key is replaced', () async {
    final keys = FakeKeyStore('not-a-key');
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    expect(DatabaseKey.isValid(prepared.key), isTrue);
    expect(keys.value, prepared.key);
  });

  test('an empty database file is treated as a new install', () async {
    database.writeAsBytesSync(const []);
    final prepared = await opener(FakeKeyStore(), FakeCipherEngine()).prepare();

    expect(prepared.keyLost, isFalse);
    expect(database.existsSync(), isFalse);
  });

  test('a plaintext database is migrated and the plaintext removed', () async {
    writePlaintext('secret memories');
    final keys = FakeKeyStore();
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    final content = database.readAsStringSync();
    expect(prepared.migrated, isTrue);
    expect(content, startsWith('ENCRYPTED:${prepared.key}:'));
    expect(content, contains('secret memories'));
    expect(File('${database.path}.plaintext-backup').existsSync(), isFalse);
    expect(File('${database.path}.encrypting').existsSync(), isFalse);
  });

  test('a failed export keeps the plaintext database intact', () async {
    writePlaintext('secret memories');
    final engine = FakeCipherEngine(failExport: true);

    await expectLater(
      opener(FakeKeyStore(), engine).prepare(),
      throwsA(isA<FileSystemException>()),
    );

    expect(
      database.readAsStringSync(),
      '${EncryptedStoreOpener.sqliteHeader}secret memories',
    );
    expect(File('${database.path}.encrypting').existsSync(), isFalse);
  });

  test('a migrated database is not migrated again', () async {
    writePlaintext('secret memories');
    final keys = FakeKeyStore();
    final engine = FakeCipherEngine();
    await opener(keys, engine).prepare();
    final second = await opener(keys, engine).prepare();

    expect(engine.exports, 1);
    expect(second.migrated, isFalse);
    expect(second.keyLost, isFalse);
  });

  test('an encrypted database opens with its stored key', () async {
    final key = DatabaseKey.generate(random: Random(2));
    database.writeAsStringSync('ENCRYPTED:$key:data');
    final prepared = await opener(
      FakeKeyStore(key),
      FakeCipherEngine(),
    ).prepare();

    expect(prepared.keyLost, isFalse);
    expect(prepared.key, key);
    expect(database.existsSync(), isTrue);
  });

  test('a missing key discards the encrypted database and warns', () async {
    database.writeAsStringSync('ENCRYPTED:${'a' * 64}:data');
    final keys = FakeKeyStore();
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    expect(prepared.keyLost, isTrue);
    expect(database.existsSync(), isFalse);
    expect(keys.value, prepared.key);
  });

  test('a key that cannot open the database counts as lost', () async {
    database.writeAsStringSync('ENCRYPTED:${'a' * 64}:data');
    final keys = FakeKeyStore('b' * 64);
    final prepared = await opener(keys, FakeCipherEngine()).prepare();

    expect(prepared.keyLost, isTrue);
    expect(prepared.key, isNot('b' * 64));
    expect(database.existsSync(), isFalse);
  });

  test('without SQLCipher the store refuses to open', () async {
    writePlaintext('secret memories');

    await expectLater(
      opener(FakeKeyStore(), FakeCipherEngine(available: false)).prepare(),
      throwsA(isA<LocalEncryptionUnavailableException>()),
    );

    expect(
      database.readAsStringSync(),
      '${EncryptedStoreOpener.sqliteHeader}secret memories',
    );
  });
}
