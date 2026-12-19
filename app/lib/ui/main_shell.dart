import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import 'add_sheet.dart';
import 'widgets.dart';

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  static const _paths = ['/', '/memories', '/dates', '/us'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final route = GoRouterState.of(context);
    final path = route.uri.path;
    var index = _paths.indexOf(path);
    if (path.startsWith('/day/')) index = 0;
    if (path == '/trash') index = 3;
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

    return Stack(
      children: [
        Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return Row(
                  children: [
                    NavigationRail(
                      selectedIndex: index,
                      onDestinationSelected: go,
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.only(top: 18, bottom: 24),
                        child: CircleAvatar(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          child: const Text(
                            'L',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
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
                    const VerticalDivider(width: 1),
                    Expanded(child: child),
                  ],
                );
              }
              return child;
            },
          ),
          floatingActionButton: fab,
          bottomNavigationBar: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) return const SizedBox.shrink();
              return NavigationBar(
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
            },
          ),
        ),
        if (!data.welcomeSeen) const Positioned.fill(child: WelcomeOverlay()),
      ],
    );
  }
}
