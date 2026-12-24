import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_error.dart';

const _expiredTokenPostgrestCode = 'PGRST301';
const _rejectedSessionStatusCodes = {'401', '403'};
const _insufficientPrivilegeCode = '42501';
const _invalidDataCodeClasses = {'22', '23'};
final _serverErrorStatus = RegExp(r'^5\d\d$');

/// Translates a failure from the Supabase client into an [AppException].
///
/// Business errors are matched on the exact message the RPCs raise, because
/// several of them share one SQLSTATE. A transport failure or a 5xx answer,
/// which is what a paused project gives, becomes
/// [AppErrorCode.backendUnreachable]. Anything else unrecognised becomes
/// [AppErrorCode.unknown] and keeps the original error as its cause.
AppException mapSupabaseError(Object error) {
  if (error is AppException) {
    return error;
  }
  if (_isUnreachable(error)) {
    return AppException(AppErrorCode.backendUnreachable, cause: error);
  }
  if (error is PostgrestException) {
    if (error.code == _expiredTokenPostgrestCode) {
      return AppException(AppErrorCode.notAuthenticated, cause: error);
    }
    final code = AppErrorCode.fromBackendCode(error.message);
    return AppException(
      code == AppErrorCode.unknown ? _codeFromSqlState(error.code) : code,
      cause: error,
    );
  }
  if (error is AuthException && _isRejectedSession(error)) {
    return AppException(AppErrorCode.notAuthenticated, cause: error);
  }
  return AppException(AppErrorCode.unknown, cause: error);
}

bool _isUnreachable(Object error) => switch (error) {
  PostgrestException(:final code) => _serverErrorStatus.hasMatch(code ?? ''),
  AuthRetryableFetchException() => true,
  AuthException() || FormatException() => false,
  _ => error is Exception,
};

AppErrorCode _codeFromSqlState(String? sqlState) {
  if (sqlState == _insufficientPrivilegeCode) {
    return AppErrorCode.permissionDenied;
  }
  final isInvalidData =
      sqlState != null &&
      sqlState.length == 5 &&
      _invalidDataCodeClasses.contains(sqlState.substring(0, 2));
  return isInvalidData ? AppErrorCode.invalidData : AppErrorCode.unknown;
}

bool _isRejectedSession(AuthException error) =>
    error is AuthSessionMissingException ||
    _rejectedSessionStatusCodes.contains(error.statusCode);

/// Runs [action] and rethrows any failure as an [AppException].
Future<T> guardSupabase<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (error) {
    throw mapSupabaseError(error);
  }
}
