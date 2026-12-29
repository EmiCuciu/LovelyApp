class AuthUser {
  const AuthUser({required this.id, this.email});

  final String id;
  final String? email;
}

class AuthEvent {
  const AuthEvent(this.user, {this.recovery = false});

  final AuthUser? user;
  final bool recovery;
}

enum AuthCodePurpose { signUp, recovery, emailChange }

/// Account operations of the signed-in member.
///
/// Every method throws an `AppException` with a typed error code on failure.
abstract class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthEvent> get events;

  Future<String?> activeCoupleId(String userId);

  /// When this member last joined [coupleId].
  Future<String?> joinedAt(String userId, String coupleId);

  /// Identifies the current partner and when they joined, or null while alone.
  Future<String?> pairing(String userId, String coupleId);

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    required String locale,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<bool> verifyCode({
    required String email,
    required String code,
    required AuthCodePurpose purpose,
  });

  Future<void> updatePassword(String password);

  Future<void> changeEmail(String email);

  Future<void> signOut();

  Future<void> deleteAccount(String password);

  Future<bool> accountExists();
}
