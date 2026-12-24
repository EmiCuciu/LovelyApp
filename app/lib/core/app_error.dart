/// Business errors the backend can raise, as typed values the UI can localise.
enum AppErrorCode {
  coupleFull('couple_full'),
  inviteUsed('invite_used'),
  inviteExpired('invite_expired'),
  inviteInvalid('invite_invalid'),
  alreadyInCouple('already_in_couple'),
  notAMember('not_a_member'),
  notAuthenticated('not_authenticated'),
  permissionDenied('permission_denied'),
  invalidData('invalid_data'),
  entryPurged('entry_purged'),
  backendUnreachable('backend_unreachable'),
  storageFull('storage_full'),
  unknown('unknown');

  const AppErrorCode(this.backendCode);

  /// The exact message the Postgres RPC raises for this error.
  final String backendCode;

  static AppErrorCode fromBackendCode(String? raw) {
    final trimmed = raw?.trim();
    for (final code in values) {
      if (code != unknown && code.backendCode == trimmed) {
        return code;
      }
    }
    return unknown;
  }
}

/// A backend failure translated into an [AppErrorCode].
class AppException implements Exception {
  const AppException(this.code, {this.cause});

  final AppErrorCode code;
  final Object? cause;

  @override
  String toString() => 'AppException(${code.backendCode})';
}
