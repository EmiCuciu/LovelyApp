import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/local/encryption/database_key.dart';

void main() {
  test('generates 256 bits as 64 lowercase hex characters', () {
    final key = DatabaseKey.generate();

    expect(key, hasLength(64));
    expect(DatabaseKey.isValid(key), isTrue);
  });

  test('two generated keys differ', () {
    expect(DatabaseKey.generate(), isNot(DatabaseKey.generate()));
  });

  test('a seeded random source is deterministic', () {
    expect(
      DatabaseKey.generate(random: Random(7)),
      DatabaseKey.generate(random: Random(7)),
    );
  });

  test('rejects null, short, uppercase and non-hex keys', () {
    expect(DatabaseKey.isValid(null), isFalse);
    expect(DatabaseKey.isValid('abc'), isFalse);
    expect(DatabaseKey.isValid('A' * 64), isFalse);
    expect(DatabaseKey.isValid('g' * 64), isFalse);
  });
}
