import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/date_logic.dart';
import '../core/memory_access.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'day_screen.dart';
import 'widgets.dart';

void changeMonth(WidgetRef ref, int delta) {
  final data = ref.read(appDataProvider);
  final target = DateTime(data.viewYear, data.viewMonth + delta, 1);
  final notifier = ref.read(appDataProvider.notifier);
  notifier.setViewMonth(target.year, target.month);
  notifier.setSelectedDay(1);
}

void showToday(WidgetRef ref) {
  final today = ref.read(todayProvider);
  final notifier = ref.read(appDataProvider.notifier);
  notifier.setViewMonth(today.year, today.month);
  notifier.setSelectedDay(today.day);
}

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
    final access = ref.watch(entryAccessProvider);
    final photoEntries = entries
        .where((entry) => access(entry) == MemoryAccess.readable)
        .toList();

    final upcoming =
        milestones
            .map((m) => (entry: m, days: daysUntilNext(m, today)))
            .where((x) => x.days >= 0)
            .toList()
          ..sort((a, b) => a.days.compareTo(b.days));

    final milestonesByDay = <int, List<MemoryEntry>>{};
    for (final milestone in milestones) {
      final next = DateTime(
        first.year,
        first.month,
        1 + daysUntilNext(milestone, first),
      );
      if (next.year == first.year && next.month == first.month) {
        milestonesByDay.putIfAbsent(next.day, () => []).add(milestone);
      }
    }

    final monthName = _monthName(data.viewMonth, l10n);

    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final monthTitle = Column(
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
    );
    final monthActions = [
      IconButton(
        tooltip: l10n.prevMonth,
        onPressed: () => changeMonth(ref, -1),
        icon: const Icon(Icons.chevron_left),
      ),
      IconButton(
        tooltip: l10n.nextMonth,
        onPressed: () => changeMonth(ref, 1),
        icon: const Icon(Icons.chevron_right),
      ),
      TextButton(onPressed: () => showToday(ref), child: Text(l10n.today)),
    ];

    Widget calendar(bool twoPane) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (largeText) ...[
          monthTitle,
          Row(mainAxisAlignment: MainAxisAlignment.end, children: monthActions),
        ] else
          Row(
            children: [
              Expanded(child: monthTitle),
              ...monthActions,
            ],
          ),
        const SizedBox(height: 12),
        Row(
          children: [1, 2, 3, 4, 5, 6, 7]
              .map(
                (w) => Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _weekday(w, l10n),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          childAspectRatio: largeText ? _largeTextCellRatio : 1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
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
                milestones: milestonesByDay[day] ?? const [],
                hasDateIdea: data.dateIdeas.any(
                  (idea) =>
                      idea.plannedDate ==
                      dayKey(DateTime(data.viewYear, data.viewMonth, day)),
                ),
                photoEntries: photoEntries,
                onTap: () {
                  ref.read(appDataProvider.notifier).setSelectedDay(day);
                  if (!twoPane) {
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
        final twoPane = constraints.maxWidth >= wideLayoutBreakpoint;
        final content = FocusTraversalGroup(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
            child: calendar(twoPane),
          ),
        );
        if (!twoPane) return content;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 480, child: content),
            const VerticalDivider(width: 1),
            Expanded(child: DayPane(day: selectedDayKey)),
          ],
        );
      },
    );
  }
}

const _mondayReferenceYear = 2001;
const _cellInset = 3.0;
const _largeTextCellRatio = 0.6;

String _monthName(int month, AppLocalizations l10n) =>
    toBeginningOfSentenceCase(
      DateFormat.MMMM(
        l10n.localeName,
      ).format(DateTime(_mondayReferenceYear, month)),
      l10n.localeName,
    )!;

String _weekday(int weekday, AppLocalizations l10n) =>
    toBeginningOfSentenceCase(
      DateFormat.E(
        l10n.localeName,
      ).format(DateTime(_mondayReferenceYear, 1, weekday)),
      l10n.localeName,
    )!;

class _DayCell extends StatelessWidget {
  final int day;
  final String keyString;
  final bool selected;
  final bool isToday;
  final List<MemoryEntry> entries;
  final List<MemoryEntry> milestones;
  final List<MemoryEntry> photoEntries;
  final bool hasDateIdea;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.keyString,
    required this.selected,
    required this.isToday,
    required this.entries,
    required this.milestones,
    required this.photoEntries,
    required this.hasDateIdea,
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
    final date = DateTime.parse(keyString);
    final hasCapsule = dayEntries.any((e) => e.kind == EntryKind.capsule);
    final l10n = AppLocalizations.of(context);
    final memories = dayEntries
        .where((e) => e.kind != EntryKind.milestone)
        .length;
    final description = [
      DateFormat('d MMMM', l10n.localeName).format(date),
      if (isToday) l10n.today,
      if (memories > 0) l10n.memoryCount(memories),
      if (hasPhoto) l10n.calendarPhotos,
      if (hasCapsule) l10n.capsule,
      if (milestones.any((e) => e.id == anniversaryMilestoneId))
        l10n.calendarAnniversary,
      if (milestones.any((e) => e.id != anniversaryMilestoneId))
        l10n.calendarMilestone,
      if (hasDateIdea) l10n.calendarDateIdea,
    ].join(', ');

    return FocusableTap(
      onTap: onTap,
      selected: selected,
      label: description,
      child: Container(
        margin: const EdgeInsets.all(_cellInset),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isToday ? scheme.primary : scheme.outline,
            width: isToday ? 2 : 1,
          ),
        ),
        child: ExcludeSemantics(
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
                    if (milestones.isNotEmpty)
                      Icon(Icons.star, size: 10, color: scheme.secondary),
                    if (hasCapsule)
                      Icon(
                        Icons.hourglass_top,
                        size: 10,
                        color: scheme.secondary,
                      ),
                    if (hasDateIdea)
                      Icon(
                        Icons.local_activity,
                        size: 10,
                        color: scheme.primary,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
