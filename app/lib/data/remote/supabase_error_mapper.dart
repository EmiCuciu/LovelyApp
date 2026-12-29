import 'dart:async';
import 'dart:io' show SocketException, TlsException;

import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_error.dart';

const _expiredTokenPostgrestCode = 'PGRST301';
const _rejectedSessionStatusCodes = {'401', '403'};
const _insufficientPrivilegeCode = '42501';
const _invalidDataCodeClasses = {'22', '23'};
const _storageFullStatusCodes = {'402', '507'};
final _unreachableCodes = RegExp(r'^(5\d\d|PGRST00[0-3])$');

const _authCodes = {
  'invalid_credentials': AppErrorCode.invalidCredentials,
  'email_not_confirmed': AppErrorCode.emailNotConfirmed,
  'email_exists': AppErrorCode.emailExists,
  'user_already_exists': AppErrorCode.emailExists,
  'weak_password': AppErrorCode.weakPassword,
  'same_password': AppErrorCode.samePassword,
  'otp_expired': AppErrorCode.codeInvalid,
  'over_request_rate_limit': AppErrorCode.rateLimited,
  'over_email_send_rate_limit': AppErrorCode.rateLimited,
  'validation_failed': AppErrorCode.invalidData,
};

/// Translates a failure from the Supabase client into an [AppException].
///
/// Business errors are matched on the exact message the RPCs raise, because
/// several of them share one SQLSTATE. A transport failure, a 5xx answer
/// (a paused project) or PostgREST losing its database becomes
/// [AppErrorCode.backendUnreachable]. Anything else unrecognised becomes
/// [AppErrorCode.unknown] and keeps the original error as its cause.
AppException mapSupabaseError(Object error) {
  if (error is AppException) {
    return error;
  }
  if (error is StorageException &&
      _storageFullStatusCodes.contains(error.statusCode)) {
    return AppException(AppErrorCode.storageFull, cause: error);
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
  if (error is FunctionException) {
    final details = error.details;
    final code = details is Map ? details['code'] as String? : null;
    return AppException(AppErrorCode.fromBackendCode(code), cause: error);
  }
  if (error is AuthException) {
    final code = _authCodes[error.code];
    if (code != null) return AppException(code, cause: error);
  }
  if (error is AuthException && _isRejectedSession(error)) {
    return AppException(AppErrorCode.notAuthenticated, cause: error);
  }
  return AppException(AppErrorCode.unknown, cause: error);
}

bool _isUnreachable(Object error) => switch (error) {
  PostgrestException(:final code) => _unreachableCodes.hasMatch(code ?? ''),
  StorageException(:final statusCode) => _unreachableCodes.hasMatch(
    statusCode ?? '',
  ),
  FunctionException(:final status) => _unreachableCodes.hasMatch('$status'),
  AuthRetryableFetchException() ||
  ClientException() ||
  SocketException() ||
  TlsException() ||
  TimeoutException() => true,
  _ => false,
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
