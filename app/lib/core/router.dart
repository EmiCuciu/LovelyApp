import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../ui/calendar_screen.dart';
import '../ui/dates_screen.dart';
import '../ui/day_screen.dart';
import '../ui/main_shell.dart';
import '../ui/memories_screen.dart';
import '../ui/settings_screen.dart';
import '../ui/trash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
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
            path: '/trash',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TrashScreen()),
          ),
        ],
      ),
    ],
  );
});
