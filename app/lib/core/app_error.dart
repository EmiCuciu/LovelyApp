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
  revisionConflict('revision_conflict'),
  backendUnreachable('backend_unreachable'),
  storageFull('storage_full'),
  invalidCredentials('invalid_credentials'),
  emailNotConfirmed('email_not_confirmed'),
  emailExists('email_exists'),
  weakPassword('weak_password'),
  samePassword('same_password'),
  codeInvalid('otp_expired'),
  rateLimited('over_request_rate_limit'),
  reauthenticationRequired('reauthentication_required'),
  noPartner('no_partner'),
  replacementPending('replacement_pending'),
  replacementNotReady('replacement_not_ready'),
  replacementNotFound('replacement_not_found'),
  linkInvalid('link_invalid'),
  otherAccount('other_account'),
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
