import 'dart:math';

/// Generates the random key that encrypts the local database.
///
/// The key is 256 random bits written as 64 hex characters, which SQLCipher
/// accepts as a raw key (`x'...'`) so no password derivation slows startup.
class DatabaseKey {
  const DatabaseKey._();

  static const byteLength = 32;
  static final _pattern = RegExp(r'^[0-9a-f]{64}$');

  static String generate({Random? random}) {
    final source = random ?? Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < byteLength; i++) {
      buffer.write(source.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static bool isValid(String? key) => key != null && _pattern.hasMatch(key);
}
