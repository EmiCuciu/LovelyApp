import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../core/app_error.dart';
import '../../core/auth_config.dart';
import '../repositories/auth_repository.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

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
        if (error is AuthRetryableFetchException) return;
        sink.addError(AppException(AppErrorCode.linkInvalid, cause: error));
      },
    ),
  );

  @override
  Future<String?> activeCoupleId(String userId) =>
      guardSupabase(() => _gateway.activeCoupleId(userId));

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

  AuthUser? _toUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);
}
