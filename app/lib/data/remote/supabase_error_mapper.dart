import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_error.dart';

const _expiredTokenPostgrestCode = 'PGRST301';
const _rejectedSessionStatusCodes = {'401', '403'};

/// Translates a failure from the Supabase client into an [AppException].
///
/// Business errors are matched on the exact message the RPCs raise, because
/// several of them share one SQLSTATE. Anything unrecognised becomes
/// [AppErrorCode.unknown] and keeps the original error as its cause.
AppException mapSupabaseError(Object error) {
  if (error is AppException) {
    return error;
  }
  if (error is PostgrestException) {
    if (error.code == _expiredTokenPostgrestCode) {
      return AppException(AppErrorCode.notAuthenticated, cause: error);
    }
    return AppException(
      AppErrorCode.fromBackendCode(error.message),
      cause: error,
    );
  }
  if (error is AuthException && _isRejectedSession(error)) {
    return AppException(AppErrorCode.notAuthenticated, cause: error);
  }
  return AppException(AppErrorCode.unknown, cause: error);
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
