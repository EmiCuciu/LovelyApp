import 'package:flutter/material.dart' hide Visibility;
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/date_logic.dart';
import '../core/memory_access.dart';
import '../core/memory_search.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'day_screen.dart';
import 'sync_state_label.dart';
import 'widgets.dart';

final memorySearchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'memorySearch');
  ref.onDispose(node.dispose);
  return node;
});

final shownMemoryDayProvider = Provider<ValueNotifier<String?>>((ref) {
  final day = ValueNotifier<String?>(null);
  ref.onDispose(day.dispose);
  return day;
});

final memoryIndexProvider = Provider.autoDispose<List<MemoryDocument>>((ref) {
  final l10n = lookupAppLocalizations(ref.watch(localeProvider));
  return buildMemoryIndex(
    entries: ref.watch(appDataProvider.select((data) => data.entries)),
    perspectives: ref.watch(
      appDataProvider.select((data) => data.perspectives),
    ),
    openedCapsuleIds: ref.watch(
      appDataProvider.select((data) => data.openedCapsules),
    ),
    today: ref.watch(todayProvider),
    currentUserId: ref.watch(currentUserIdProvider),
    localizeText: (text, key) => localizedEntryText(text, key, l10n),
    localizeTitle: (text, key) => localizedTitle(text, key, l10n),
  );
});

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  final _search = TextEditingController();
  String? _selectedDay;
  DateTimeRange? _range;
  bool? _mine;
  Visibility? _visibility;
  bool _photosOnly = false;
  bool _milestonesOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  MemoryFilters get _filters {
    final range = _range;
    return MemoryFilters(
      query: _search.text,
      fromDay: range == null ? null : dayKey(range.start),
      toDay: range == null ? null : dayKey(range.end),
      mine: _mine,
      visibility: _visibility,
      photosOnly: _photosOnly,
      milestonesOnly: _milestonesOnly,
    );
  }

  Future<void> _pickRange() async {
    final today = ref.read(todayProvider);
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(today.year - 100),
      lastDate: DateTime(today.year + 100, 12, 31),
    );
    if (picked != null && mounted) setState(() => _range = picked);
  }

  void _clearFilters() => setState(() {
    _range = null;
    _mine = null;
    _visibility = null;
    _photosOnly = false;
    _milestonesOnly = false;
  });

  Widget _filterBar(AppLocalizations l10n) {
    final range = _range;
    final formatDate = DateFormat.yMMMd(l10n.localeName).format;
    final mine = _mine;
    final visibility = _visibility;
    final filtering =
        range != null ||
        mine != null ||
        visibility != null ||
        _photosOnly ||
        _milestonesOnly;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        FilterChip(
          label: Text(
            range == null
                ? l10n.filterDates
                : '${formatDate(range.start)} – ${formatDate(range.end)}',
          ),
          selected: range != null,
          onSelected: (_) => _pickRange(),
        ),
        _MenuFilterChip<bool>(
          label: l10n.filterAuthor,
          anyLabel: l10n.filterAnyAuthor,
          value: mine,
          options: {true: l10n.you, false: l10n.partner},
          onChanged: (value) => setState(() => _mine = value),
        ),
        _MenuFilterChip<Visibility>(
          label: l10n.filterVisibility,
          anyLabel: l10n.filterAnyVisibility,
          value: visibility,
          options: {
            for (final value in Visibility.values)
              value: visibilityLabel(value, l10n),
          },
          onChanged: (value) => setState(() => _visibility = value),
        ),
        FilterChip(
          label: Text(l10n.filterHasPhotos),
          selected: _photosOnly,
          onSelected: (value) => setState(() => _photosOnly = value),
        ),
        FilterChip(
          label: Text(l10n.filterMilestones),
          selected: _milestonesOnly,
          onSelected: (value) => setState(() => _milestonesOnly = value),
        ),
        if (filtering)
          ActionChip(label: Text(l10n.clearFilters), onPressed: _clearFilters),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);
    final index = ref.watch(memoryIndexProvider);
    final onThisDay = memoriesOnThisDay([
      for (final document in index)
        if (document.readable && document.entry != null) document.entry!,
    ], ref.watch(todayProvider));
    final filters = _filters;
    final filtered = searchMemories(index, filters, currentUserId);

    Widget list(bool twoPane) {
      void open(String day) {
        if (twoPane) {
          setState(() => _selectedDay = day);
        } else {
          context.go('/day/$day');
        }
      }

      final header = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.memoriesTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            focusNode: ref.watch(memorySearchFocusProvider),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.searchHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          _filterBar(l10n),
          const SizedBox(height: 18),
          if (onThisDay.isNotEmpty) ...[
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    label: Text(l10n.onThisDay),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (onThisDay.first.photos.isNotEmpty ||
                      onThisDay.first.photoUrls.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    MemoryPhoto(
                      data: onThisDay.first.photos.firstOrNull,
                      url: onThisDay.first.photoUrls.firstOrNull,
                      height: 150,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    formatDay(onThisDay.first.day, l10n.localeName),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _entryTitle(onThisDay.first, l10n),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  SensitiveText(
                    localizedEntryText(
                      onThisDay.first.body,
                      onThisDay.first.bodyKey,
                      l10n,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => open(onThisDay.first.day),
                    child: Text(l10n.openMemory),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          Text(l10n.navMemories, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
        ],
      );

      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            sliver: SliverToBoxAdapter(child: header),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 100),
            sliver: filtered.isEmpty
                ? SliverToBoxAdapter(
                    child: EmptyState(
                      filters.isEmpty ? l10n.searchHint : l10n.noResults,
                    ),
                  )
                : SliverList.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, position) => _MemoryRow(
                      document: filtered[position],
                      currentUserId: currentUserId,
                      onTap: () => open(filtered[position].day),
                    ),
                  ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoPane = constraints.maxWidth >= wideLayoutBreakpoint;
        final content = FocusTraversalGroup(child: list(twoPane));
        final selected = filtered.any((entry) => entry.day == _selectedDay)
            ? _selectedDay
            : filtered.firstOrNull?.day;
        ref.read(shownMemoryDayProvider).value = twoPane ? selected : null;
        if (!twoPane) return content;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 420, child: content),
            const VerticalDivider(width: 1),
            Expanded(
              child: selected == null
                  ? const SizedBox.shrink()
                  : DayPane(day: selected),
            ),
          ],
        );
      },
    );
  }
}

String _entryTitle(MemoryEntry entry, AppLocalizations l10n) {
  if (entry.kind == EntryKind.milestone) {
    return localizedTitle(entry.title, entry.titleKey, l10n);
  }
  return entry.kind == EntryKind.capsule ? l10n.capsule : l10n.savedMoment;
}

class _MenuFilterChip<T extends Object> extends StatelessWidget {
  final String label;
  final String anyLabel;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;

  const _MenuFilterChip({
    required this.label,
    required this.anyLabel,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      MenuItemButton(onPressed: () => onChanged(null), child: Text(anyLabel)),
      for (final option in options.entries)
        MenuItemButton(
          onPressed: () => onChanged(option.key),
          child: Text(option.value),
        ),
    ],
    builder: (context, menu, _) => FilterChip(
      label: Text(options[value] ?? label),
      selected: value != null,
      onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

class _MemoryRow extends StatelessWidget {
  final MemoryDocument document;
  final String currentUserId;
  final VoidCallback onTap;

  const _MemoryRow({
    required this.document,
    required this.currentUserId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final entry = document.entry;
    final perspective = document.perspective;
    final readable = document.readable;
    final title = entry == null
        ? l10n.perspectives
        : (readable || entry.kind == EntryKind.capsule
              ? _entryTitle(entry, l10n)
              : l10n.savedMoment);
    final text = !readable
        ? (entry?.kind == EntryKind.capsule ? l10n.capsuleHidden : l10n.sealed)
        : (entry == null
              ? localizedEntryText(perspective!.body, perspective.bodyKey, l10n)
              : localizedEntryText(entry.body, entry.bodyKey, l10n));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FocusableTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            children: [
              document.hasPhotos && entry!.photos.isNotEmpty
                  ? MemoryPhoto(data: entry.photos.first, width: 56, height: 56)
                  : (document.hasPhotos
                        ? MemoryPhoto(
                            url: entry!.photoUrls.first,
                            width: 56,
                            height: 56,
                          )
                        : Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              entry?.kind == EntryKind.capsule
                                  ? Icons.hourglass_top
                                  : Icons.auto_stories,
                              color: scheme.primary,
                            ),
                          )),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 4),
                    SensitiveText(text, maxLines: 1),
                    const SizedBox(height: 4),
                    Text(
                      formatDay(document.day, l10n.localeName),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (entry != null)
                      SyncStateLabel.entry(entry.id)
                    else if (isOwnMemory(document.authorId, currentUserId))
                      SyncStateLabel.perspective((
                        document.day,
                        document.authorId,
                      )),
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
