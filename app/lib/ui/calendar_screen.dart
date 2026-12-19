import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'day_screen.dart';
import 'widgets.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(appDataProvider);
    final entries = ref.watch(liveEntriesProvider);
    final milestones = ref.watch(milestoneProvider);
    final selectedDayKey = dayKey(
      DateTime(data.viewYear, data.viewMonth, data.selectedDay),
    );

    final first = DateTime(data.viewYear, data.viewMonth, 1);
    final daysInMonth = DateTime(data.viewYear, data.viewMonth + 1, 0).day;
    final offset = first.weekday - 1;
    final today = ref.watch(todayProvider);
    final todayKey = dayKey(today);
    final photoEntries = entries
        .where((entry) => isCapsuleRevealed(entry, data.openedCapsules, today))
        .toList();

    final upcoming =
        milestones
            .map((m) => (entry: m, days: daysUntilNext(m, today)))
            .where((x) => x.days >= 0)
            .toList()
          ..sort((a, b) => a.days.compareTo(b.days));

    final monthName = _monthName(data.viewMonth, l10n);

    void changeMonth(int delta) {
      final target = DateTime(data.viewYear, data.viewMonth + delta, 1);
      ref
          .read(appDataProvider.notifier)
          .setViewMonth(target.year, target.month);
      ref.read(appDataProvider.notifier).setSelectedDay(1);
    }

    final calendar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$monthName ${data.viewYear}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data.viewMonth == 1 ? l10n.monthHintJan : l10n.monthHintDec,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.prevMonth,
              onPressed: () => changeMonth(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: l10n.nextMonth,
              onPressed: () => changeMonth(1),
              icon: const Icon(Icons.chevron_right),
            ),
            TextButton(
              onPressed: () {
                ref
                    .read(appDataProvider.notifier)
                    .setViewMonth(today.year, today.month);
                ref.read(appDataProvider.notifier).setSelectedDay(today.day);
              },
              child: Text(l10n.today),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [1, 2, 3, 4, 5, 6, 7]
              .map(
                (w) => Expanded(
                  child: Center(
                    child: Text(
                      _weekday(w, l10n),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (var day = 1; day <= daysInMonth; day++) ...[
              _DayCell(
                day: day,
                keyString: dayKey(DateTime(data.viewYear, data.viewMonth, day)),
                selected: day == data.selectedDay,
                isToday:
                    dayKey(DateTime(data.viewYear, data.viewMonth, day)) ==
                    todayKey,
                entries: entries,
                photoEntries: photoEntries,
                onTap: () {
                  ref.read(appDataProvider.notifier).setSelectedDay(day);
                  if (MediaQuery.sizeOf(context).width < 900) {
                    context.go(
                      '/day/${dayKey(DateTime(data.viewYear, data.viewMonth, day))}',
                    );
                  }
                },
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        if (upcoming.isNotEmpty)
          SoftCard(
            color: scheme.secondaryContainer,
            child: Row(
              children: [
                const Icon(Icons.event_available_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.nextUp,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        localizedTitle(
                          upcoming.first.entry.title,
                          upcoming.first.entry.titleKey,
                          l10n,
                        ),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  l10n.countdownDays(upcoming.first.days),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
          child: calendar,
        );
        if (constraints.maxWidth < 900) return content;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 480, child: content),
            const VerticalDivider(width: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                child: DayDetail(
                  key: ValueKey(selectedDayKey),
                  day: selectedDayKey,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _monthName(int month, AppLocalizations l10n) {
  final namesEn = [
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final namesRo = [
    '',
    'Ianuarie',
    'Februarie',
    'Martie',
    'Aprilie',
    'Mai',
    'Iunie',
    'Iulie',
    'August',
    'Septembrie',
    'Octombrie',
    'Noiembrie',
    'Decembrie',
  ];
  return (l10n.localeName.startsWith('ro') ? namesRo : namesEn)[month];
}

String _weekday(int weekday, AppLocalizations l10n) {
  final en = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final ro = ['', 'Lun', 'Mar', 'Mie', 'Joi', 'Vin', 'Sâm', 'Dum'];
  return (l10n.localeName.startsWith('ro') ? ro : en)[weekday];
}

class _DayCell extends StatelessWidget {
  final int day;
  final String keyString;
  final bool selected;
  final bool isToday;
  final List<MemoryEntry> entries;
  final List<MemoryEntry> photoEntries;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.keyString,
    required this.selected,
    required this.isToday,
    required this.entries,
    required this.photoEntries,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dayEntries = entries.where((e) => e.day == keyString).toList();
    final hasPhoto = photoEntries.any(
      (e) =>
          e.day == keyString && (e.photos.isNotEmpty || e.photoUrls.isNotEmpty),
    );
    final hasMilestone = dayEntries.any((e) => e.kind == EntryKind.milestone);
    final hasCapsule = dayEntries.any((e) => e.kind == EntryKind.capsule);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isToday ? scheme.primary : scheme.outline,
            width: isToday ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            Positioned(
              bottom: 7,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasPhoto)
                    Icon(Icons.photo, size: 10, color: scheme.primary),
                  if (hasMilestone)
                    Icon(Icons.star, size: 10, color: scheme.secondary),
                  if (hasCapsule)
                    Icon(
                      Icons.hourglass_top,
                      size: 10,
                      color: scheme.secondary,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
