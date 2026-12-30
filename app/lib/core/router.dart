import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/repositories/auth_repository.dart';
import '../ui/auth/auth_screens.dart';
import '../ui/calendar_screen.dart';
import '../ui/dates_screen.dart';
import '../ui/day_screen.dart';
import '../ui/journal_screen.dart';
import '../ui/main_shell.dart';
import '../ui/partner_recovery.dart';
import '../ui/memories_screen.dart';
import '../ui/settings_screen.dart';
import '../ui/sync_paused_notice.dart';
import '../ui/text_versions_screen.dart';
import '../ui/trash_screen.dart';
import '../ui/auth/couple_setup_screen.dart';
import 'auth_redirect.dart';
import 'home_widget.dart';
import 'invite_links.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.listen(
    appDataProvider.select((data) => data.welcomeSeen),
    (_, _) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);
  GoRoute authRoute(String path, Widget screen) => GoRoute(
    path: path,
    pageBuilder: (context, state) => NoTransitionPage(child: screen),
  );

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final status = ref.read(authControllerProvider);
      return authRedirect(
        state.uri.path,
        accountsAvailable: ref.read(authRepositoryProvider) != null,
        signedIn: status.signedIn,
        recovering: status.recovering,
        needsCouple: status.needsCouple,
        welcomeSeen: ref.read(appDataProvider).welcomeSeen,
        hasNotice: status.notice != null,
      );
    },
    onException: (context, state, router) => router.go('/'),
    routes: [
      authRoute(AuthRoutes.welcome, const WelcomeScreen()),
      authRoute(AuthRoutes.signIn, const SignInScreen()),
      authRoute(AuthRoutes.signUp, const SignUpScreen()),
      authRoute(AuthRoutes.forgotPassword, const ForgotPasswordScreen()),
      authRoute(AuthRoutes.newPassword, const NewPasswordScreen()),
      authRoute(AuthRoutes.changeEmail, const ChangeEmailScreen()),
      authRoute(AuthRoutes.coupleSetup, const CoupleSetupScreen()),
      GoRoute(
        path: AuthRoutes.enterCode,
        pageBuilder: (context, state) => NoTransitionPage(
          child: EnterCodeScreen(
            purpose:
                AuthCodePurpose.values
                    .asNameMap()[state.uri.queryParameters['purpose']] ??
                AuthCodePurpose.signUp,
            email: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => PartnerRemovalNotice(
          child: SyncPausedNotice(child: MainShell(child: child)),
        ),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CalendarScreen()),
          ),
          GoRoute(
            path: '/day/:date',
            pageBuilder: (context, state) => NoTransitionPage(
              child: DayScreen(day: state.pathParameters['date'] ?? ''),
            ),
          ),
          GoRoute(
            path: '/memories',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: MemoriesScreen()),
          ),
          GoRoute(
            path: '/dates',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DatesScreen()),
          ),
          GoRoute(
            path: '/us',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SettingsScreen()),
          ),
          GoRoute(
            path: '/journal',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: JournalScreen()),
          ),
          GoRoute(
            path: '/versions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TextVersionsScreen()),
          ),
          GoRoute(
            path: '/trash',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TrashScreen()),
          ),
        ],
      ),
    ],
  );
  ref.listen(pendingInviteProvider, (_, code) {
    if (code != null) router.go(AuthRoutes.coupleSetup);
  });
  final dayLinks = ref.watch(sharedLinksProvider).listen((uri) {
    final day = homeWidgetDay(uri);
    if (day != null) router.go('/day/$day');
  }, onError: (Object _) {});
  ref.onDispose(dayLinks.cancel);
  return router;
});
