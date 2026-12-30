import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error.dart';
import '../core/app_error_messages.dart';
import '../core/notifications/notification_coordinator.dart';
import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import 'auth/forget_account.dart';
import '../data/models.dart';
import '../data/sync/sync_providers.dart';
import 'add_sheet.dart';
import 'calendar_screen.dart';
import 'memories_screen.dart';
import 'text_versions_screen.dart';
import 'widgets.dart';

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  static const _paths = ['/', '/memories', '/dates', '/us'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final route = GoRouterState.of(context);
    final path = route.uri.path;
    var index = _paths.indexOf(path);
    if (path.startsWith('/day/')) index = 0;
    if (path == '/trash' || path == '/journal') index = 3;
    if (index < 0) index = 0;

    final labels = [
      l10n.navCalendar,
      l10n.navMemories,
      l10n.navDates,
      l10n.navUs,
    ];
    final icons = [
      Icons.calendar_month_outlined,
      Icons.favorite_border,
      Icons.star_border,
      Icons.people_outline,
    ];
    final activeIcons = [
      Icons.calendar_month,
      Icons.favorite,
      Icons.star,
      Icons.people,
    ];
    final data = ref.watch(appDataProvider);
    final reminder = ref.watch(inAppReminderProvider);
    final needsReview = ref.watch(
      textVersionsProvider.select(
        (versions) =>
            versions.value?.any((version) => version.kind != 'history') ??
            false,
      ),
    );
    final keyLost = ref.watch(keyLossNoticeProvider);
    final syncFailure = ref.watch(syncOverviewProvider).value?.failure;

    final cloudPaused = ref.watch(cloudPausedProvider);
    final notice = ref.watch(authControllerProvider.select((s) => s.notice));

    final wide = isWideLayout(context);

    void go(int target) => context.go(_paths[target]);

    final targetDay = path == '/'
        ? dayKey(DateTime(data.viewYear, data.viewMonth, data.selectedDay))
        : path.startsWith('/day/')
        ? route.pathParameters['date']
        : null;
    final fab = targetDay == null
        ? null
        : FloatingActionButton.extended(
            onPressed: () => showAddSheet(context, targetDay),
            icon: const Icon(Icons.add),
            label: Text(l10n.addMemory),
          );

    void openNote() {
      final memoryDay = path == '/memories'
          ? ref.read(shownMemoryDayProvider).value
          : null;
      showAddSheet(
        context,
        targetDay ?? memoryDay ?? dayKey(ref.read(todayProvider)),
        kind: EntryKind.note,
        journal: path == '/journal',
      );
    }

    void goToToday() {
      if (path == '/') {
        showToday(ref);
        return;
      }
      context.go('/');
      WidgetsBinding.instance.addPostFrameCallback((_) => showToday(ref));
    }

    void search() {
      context.go('/memories');
      ref.read(memorySearchFocusProvider).requestFocus();
    }

    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyN, control: true): openNote,
      const SingleActivator(LogicalKeyboardKey.keyT, control: true): goToToday,
      const SingleActivator(LogicalKeyboardKey.keyF, control: true): search,
      if (path == '/') ...{
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
            changeMonth(ref, -1),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
            changeMonth(ref, 1),
      },
      if (path.startsWith('/day/') || path == '/trash' || path == '/journal')
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            context.go(_parentPath(path)),
    };

    final navigation = wide
        ? null
        : NavigationBar(
            selectedIndex: index,
            onDestinationSelected: go,
            destinations: [
              for (var i = 0; i < 4; i++)
                NavigationDestination(
                  icon: Icon(icons[i]),
                  selectedIcon: Icon(activeIcons[i]),
                  label: labels[i],
                ),
            ],
          );
    final pausedBanner = cloudPaused && syncFailure == null && !keyLost
        ? MaterialBanner(
            backgroundColor: scheme.surfaceContainerHigh,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.cloudPausedBanner),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    ref.read(cloudPausedProvider.notifier).dismiss(),
                child: Text(l10n.dismiss),
              ),
            ],
          )
        : null;

    final shell = Stack(
      children: [
        Scaffold(
          body: SafeArea(
            child: wide
                ? Row(
                    children: [
                      FocusTraversalGroup(
                        child: NavigationRail(
                          selectedIndex: index,
                          onDestinationSelected: go,
                          labelType: NavigationRailLabelType.all,
                          leading: Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 24),
                            child: ExcludeSemantics(
                              child: CircleAvatar(
                                backgroundColor: scheme.primary,
                                child: Text(
                                  'L',
                                  style: TextStyle(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          destinations: [
                            for (var i = 0; i < 4; i++)
                              NavigationRailDestination(
                                icon: Icon(icons[i]),
                                selectedIcon: Icon(activeIcons[i]),
                                label: Text(labels[i]),
                              ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: FocusTraversalGroup(child: child)),
                    ],
                  )
                : child,
          ),
          floatingActionButton: fab,
          bottomNavigationBar: pausedBanner == null
              ? navigation
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    pausedBanner,
                    navigation ??
                        const SafeArea(top: false, child: SizedBox.shrink()),
                  ],
                ),
        ),
        if (reminder != null || notice != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 10,
            left: MediaQuery.paddingOf(context).left + 14,
            right: MediaQuery.paddingOf(context).right + 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                if (reminder != null)
                  MaterialBanner(
                    backgroundColor: scheme.surfaceContainerHigh,
                    content: Semantics(
                      liveRegion: true,
                      child: Text(reminder.body),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => ref
                            .read(notificationCoordinatorProvider)
                            .dismissInAppReminder(),
                        child: Text(l10n.dismiss),
                      ),
                    ],
                  ),
                if (notice != null)
                  MaterialBanner(
                    backgroundColor: scheme.errorContainer,
                    content: Semantics(
                      liveRegion: true,
                      child: Text(appErrorMessage(notice, l10n)),
                    ),
                    actions: [
                      if (notice == AppErrorCode.otherAccount)
                        const ForgetAccountButton(),
                      TextButton(
                        onPressed: () => ref
                            .read(authControllerProvider.notifier)
                            .clearNotice(),
                        child: Text(l10n.dismiss),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        if (syncFailure != null && !keyLost)
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 90,
            left: MediaQuery.paddingOf(context).left + 14,
            right: MediaQuery.paddingOf(context).right + 14,
            child: MaterialBanner(
              backgroundColor: scheme.errorContainer,
              content: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.syncFailedBanner(appErrorMessage(syncFailure, l10n)),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => ref.read(syncEngineProvider)?.retryFailed(),
                  child: Text(l10n.syncRetry),
                ),
              ],
            ),
          ),
        if (needsReview && path != '/versions')
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 160,
            left: MediaQuery.paddingOf(context).left + 14,
            right: MediaQuery.paddingOf(context).right + 14,
            child: MaterialBanner(
              backgroundColor: scheme.surfaceContainerHigh,
              content: Semantics(
                liveRegion: true,
                child: Text(l10n.conflictBanner),
              ),
              actions: [
                TextButton(
                  onPressed: () => context.go('/versions'),
                  child: Text(l10n.conflictReview),
                ),
              ],
            ),
          ),
        if (keyLost)
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 90,
            left: MediaQuery.paddingOf(context).left + 14,
            right: MediaQuery.paddingOf(context).right + 14,
            child: MaterialBanner(
              backgroundColor: scheme.errorContainer,
              content: Semantics(
                liveRegion: true,
                child: Text(l10n.keyLossWarning),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      ref.read(keyLossNoticeProvider.notifier).dismiss(),
                  child: Text(l10n.dismiss),
                ),
              ],
            ),
          ),
      ],
    );

    return _BackHandler(
      path: path,
      child: CallbackShortcuts(
        bindings: shortcuts,
        child: FocusScope(autofocus: true, child: shell),
      ),
    );
  }
}

String _parentPath(String path) =>
    const {'/trash', '/versions', '/journal'}.contains(path) ? '/us' : '/';

/// Makes the system back button mirror the in-app arrows, and leaves the app
/// only after two consecutive presses on the home page.
class _BackHandler extends ConsumerStatefulWidget {
  final String path;
  final Widget child;

  const _BackHandler({required this.path, required this.child});

  @override
  ConsumerState<_BackHandler> createState() => _BackHandlerState();
}

class _BackHandlerState extends ConsumerState<_BackHandler> {
  static const _exitWindow = Duration(seconds: 2);

  DateTime? _lastBack;

  void _onBack() {
    final messenger = ScaffoldMessenger.of(context);
    if (widget.path != '/') {
      _lastBack = null;
      messenger.hideCurrentSnackBar();
      context.go(_parentPath(widget.path));
      return;
    }
    final now = ref.read(clockProvider)();
    final last = _lastBack;
    if (last != null && now.difference(last) <= _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    messenger.showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).pressBackAgainToExit),
        duration: _exitWindow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _onBack();
    },
    child: widget.child,
  );
}
