import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
import '../data/app_state.dart';
import 'date_ideas.dart';
import 'widgets.dart';

class DatesScreen extends ConsumerWidget {
  const DatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final milestones = ref.watch(milestoneProvider);
    final today = ref.watch(todayProvider);
    final sorted =
        milestones
            .map((m) => (entry: m, days: daysUntilNext(m, today)))
            .toList()
          ..sort((a, b) {
            final aUpcoming = a.days >= 0;
            final bUpcoming = b.days >= 0;
            if (aUpcoming != bUpcoming) return aUpcoming ? -1 : 1;
            return aUpcoming
                ? a.days.compareTo(b.days)
                : b.days.compareTo(a.days);
          });

    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.datesTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.settingsSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          if (sorted.isEmpty)
            EmptyState(l10n.enterMilestoneTitle)
          else
            ...sorted.map((item) {
              final m = item.entry;
              final countdown = item.days >= 0 && item.days <= 120
                  ? Chip(
                      label: Text(l10n.countdownDays(item.days)),
                      backgroundColor: scheme.primaryContainer,
                    )
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FocusableTap(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.go('/day/${m.day}'),
                  child: SoftCard(
                    color: m.recurrence == 'yearly'
                        ? scheme.secondaryContainer
                        : null,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          child: Icon(
                            Icons.star,
                            color: scheme.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                localizedTitle(m.title, m.titleKey, l10n),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatDay(m.day, l10n.localeName)}${m.recurrence == 'yearly'
                                    ? ' · ${l10n.yearly}'
                                    : m.recurrence == 'monthly'
                                    ? ' · ${l10n.monthly}'
                                    : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (largeText) ?countdown,
                            ],
                          ),
                        ),
                        if (!largeText) ?countdown,
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          const DateIdeasSection(),
        ],
      ),
    );
  }
}
