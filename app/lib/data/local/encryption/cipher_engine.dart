/// Thrown when the SQLite library in use is not SQLCipher.
///
/// The app refuses to open the store instead of silently writing plaintext.
class LocalEncryptionUnavailableException implements Exception {
  const LocalEncryptionUnavailableException();

  @override
  String toString() =>
      'LocalEncryptionUnavailableException: the SQLite library is not SQLCipher';
}

/// The SQLCipher operations the opener needs, so its file logic is testable
/// without the native library.
abstract class CipherEngine {
  void ensureAvailable();

  void exportToEncrypted({
    required String plainPath,
    required String encryptedPath,
    required String key,
  });

  bool canOpen({required String path, required String key});
}
