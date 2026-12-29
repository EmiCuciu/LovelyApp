import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../core/app_error.dart';
import '../../core/auth_config.dart';
import '../repositories/auth_repository.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

const _linkErrorCodes = {
  'access_denied',
  'otp_expired',
  'flow_state_not_found',
  'flow_state_expired',
  'bad_code_verifier',
};

bool _isLinkError(Object error) =>
    error is AuthPKCEGrantCodeExchangeError ||
    error is AuthException &&
        (_linkErrorCodes.contains(error.code) ||
            _linkErrorCodes.contains(error.statusCode) ||
            error.message.contains('Code verifier'));

/// [AuthRepository] over Supabase Auth, sending every email link back to the
/// app's own URI scheme.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._gateway, {this.config = const AuthConfig()});

  final SupabaseGateway _gateway;
  final AuthConfig config;

  GoTrueClient get _auth => _gateway.auth;

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthEvent> get events => _auth.onAuthStateChange.transform(
    StreamTransformer.fromHandlers(
      handleData: (state, sink) => sink.add(
        AuthEvent(
          _toUser(state.session?.user),
          recovery: state.event == AuthChangeEvent.passwordRecovery,
        ),
      ),
      handleError: (error, stack, sink) {
        if (!_isLinkError(error)) {
          debugPrint('Lovely: account stream failed: ${error.runtimeType}');
          return;
        }
        sink.addError(AppException(AppErrorCode.linkInvalid, cause: error));
      },
    ),
  );

  @override
  Future<String?> activeCoupleId(String userId) =>
      guardSupabase(() => _gateway.activeCoupleId(userId));

  @override
  Future<String?> joinedAt(String userId, String coupleId) =>
      guardSupabase(() => _gateway.joinedAt(userId, coupleId));

  @override
  Future<String?> pairing(String userId, String coupleId) =>
      guardSupabase(() => _gateway.pairing(userId, coupleId));

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    required String locale,
  }) => guardSupabase(() async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: config.redirectUrl,
      data: {'display_name': displayName, 'locale': locale},
    );
    return response.session != null;
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      guardSupabase(
        () => _auth.signInWithPassword(email: email, password: password),
      );

  @override
  Future<void> sendPasswordReset(String email) => guardSupabase(
    () => _auth.resetPasswordForEmail(email, redirectTo: config.redirectUrl),
  );

  @override
  Future<bool> verifyCode({
    required String email,
    required String code,
    required AuthCodePurpose purpose,
  }) => guardSupabase(() async {
    final response = await _auth.verifyOTP(
      email: email,
      token: code,
      type: switch (purpose) {
        AuthCodePurpose.signUp => OtpType.signup,
        AuthCodePurpose.recovery => OtpType.recovery,
        AuthCodePurpose.emailChange => OtpType.emailChange,
      },
    );
    return response.session != null;
  });

  @override
  Future<void> updatePassword(String password) =>
      guardSupabase(() => _auth.updateUser(UserAttributes(password: password)));

  @override
  Future<void> changeEmail(String email) => guardSupabase(
    () => _auth.updateUser(
      UserAttributes(email: email),
      emailRedirectTo: config.redirectUrl,
    ),
  );

  @override
  Future<void> signOut() => guardSupabase(() async {
    try {
      await _auth.signOut();
    } catch (_) {
      if (_auth.currentSession != null) rethrow;
    }
  });

  @override
  Future<void> deleteAccount(String password) => guardSupabase(
    () => _gateway.invokeFunction('delete-account', {'password': password}),
  );

  @override
  Future<bool> accountExists() => guardSupabase(() async {
    try {
      await _auth.getUser();
      return true;
    } on AuthException catch (error) {
      if (error.code != 'user_not_found') rethrow;
      return false;
    }
  });

  AuthUser? _toUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);
}
