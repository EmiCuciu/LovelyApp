abstract final class AuthRoutes {
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const enterCode = '/enter-code';
  static const newPassword = '/new-password';
  static const changeEmail = '/change-email';
  static const coupleSetup = '/couple-setup';

  static const signedOutOnly = {signIn, signUp, forgotPassword};
  static const signedOut = {welcome, ...signedOutOnly, enterCode};
}

String? authRedirect(
  String path, {
  required bool accountsAvailable,
  required bool signedIn,
  required bool recovering,
  required bool needsCouple,
  required bool welcomeSeen,
  required bool hasNotice,
}) {
  if (recovering) {
    return path == AuthRoutes.newPassword ? null : AuthRoutes.newPassword;
  }
  if (path == AuthRoutes.newPassword) return '/';
  if (!accountsAvailable) {
    final accountPath =
        path != AuthRoutes.welcome &&
        (AuthRoutes.signedOut.contains(path) ||
            path == AuthRoutes.changeEmail ||
            path == AuthRoutes.coupleSetup);
    if (accountPath) return '/';
  }
  if (signedIn) {
    if (needsCouple) {
      const allowed = {
        AuthRoutes.coupleSetup,
        AuthRoutes.changeEmail,
        AuthRoutes.enterCode,
      };
      return allowed.contains(path) ? null : AuthRoutes.coupleSetup;
    }
    return path == AuthRoutes.welcome || AuthRoutes.signedOutOnly.contains(path)
        ? '/'
        : null;
  }
  if (path == AuthRoutes.changeEmail || path == AuthRoutes.coupleSetup) {
    return '/';
  }
  if (AuthRoutes.signedOut.contains(path)) return null;
  if (hasNotice) return AuthRoutes.signIn;
  return welcomeSeen ? null : AuthRoutes.welcome;
}
