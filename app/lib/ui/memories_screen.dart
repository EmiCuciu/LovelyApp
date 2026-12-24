import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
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

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});

  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  final _search = TextEditingController();
  String? _selectedDay;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(appDataProvider);
    final today = ref.watch(todayProvider);
    final entries = ref.watch(liveEntriesProvider);
    final revealedIds = entries
        .where((entry) => isCapsuleRevealed(entry, data.openedCapsules, today))
        .map((entry) => entry.id)
        .toSet();
    final onThisDay = memoriesOnThisDay(
      entries.where((entry) => revealedIds.contains(entry.id)),
      today,
    );
    final query = _search.text.trim().toLowerCase();
    final filtered = entries.where((e) {
      if (query.isEmpty) return true;
      if (!revealedIds.contains(e.id)) return e.day.contains(query);
      return e.body.toLowerCase().contains(query) ||
          e.title.toLowerCase().contains(query) ||
          localizedEntryText(
            e.body,
            e.bodyKey,
            l10n,
          ).toLowerCase().contains(query) ||
          localizedTitle(
            e.title,
            e.titleKey,
            l10n,
          ).toLowerCase().contains(query) ||
          e.day.contains(query);
    }).toList()..sort((a, b) => b.day.compareTo(a.day));

    Widget list(bool twoPane) {
      void open(String day) {
        if (twoPane) {
          setState(() => _selectedDay = day);
        } else {
          context.go('/day/$day');
        }
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
        child: Column(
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
            Text(
              l10n.navMemories,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              EmptyState(l10n.searchHint)
            else
              ...filtered.map(
                (entry) => _MemoryRow(
                  entry: entry,
                  revealed: revealedIds.contains(entry.id),
                  onTap: () => open(entry.day),
                ),
              ),
          ],
        ),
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

class _MemoryRow extends StatelessWidget {
  final MemoryEntry entry;
  final bool revealed;
  final VoidCallback onTap;

  const _MemoryRow({
    required this.entry,
    required this.revealed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final title = _entryTitle(entry, l10n);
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
              revealed && entry.photos.isNotEmpty
                  ? MemoryPhoto(data: entry.photos.first, width: 56, height: 56)
                  : (revealed && entry.photoUrls.isNotEmpty
                        ? MemoryPhoto(
                            url: entry.photoUrls.first,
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
                              entry.kind == EntryKind.capsule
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
                    SensitiveText(
                      revealed
                          ? localizedEntryText(entry.body, entry.bodyKey, l10n)
                          : l10n.capsuleHidden,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatDay(entry.day, l10n.localeName),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    SyncStateLabel.entry(entry.id),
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
