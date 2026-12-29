import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/memory_access.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'add_sheet.dart';
import 'sync_state_label.dart';
import 'widgets.dart';

/// The member's own private entries, which only an explicit share reveals.
class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  Visibility _sharedAs(MemoryEntry entry) {
    if (entry.kind != EntryKind.capsule) return Visibility.shared;
    return entry.capsuleVisibleToPartner || entry.revealDate == null
        ? Visibility.sealed
        : Visibility.secretCapsule;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final userId = ref.watch(currentUserIdProvider);
    final entries =
        ref
            .watch(liveEntriesProvider)
            .where(
              (entry) =>
                  entry.visibility == Visibility.private &&
                  isOwnMemory(entry.authorId, userId),
            )
            .toList()
          ..sort((a, b) => b.day.compareTo(a.day));
    final notifier = ref.read(appDataProvider.notifier);

    Future<void> share(MemoryEntry entry) async {
      if (!await confirmShare(context) || !context.mounted) return;
      final current = ref
          .read(liveEntriesProvider)
          .where((e) => e.id == entry.id)
          .firstOrNull;
      if (current == null || !sameEntry(current, entry)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.entryChangedElsewhere)));
        return;
      }
      notifier.addEntry(current.copyWith(visibility: _sharedAs(current)));
    }

    Future<void> delete(MemoryEntry entry) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.deleteConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.delete),
            ),
          ],
        ),
      );
      if (confirmed == true) notifier.deleteEntry(entry.id);
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/us'),
        ),
        title: Text(l10n.journalTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
        children: [
          Text(l10n.journalSubtitle, style: textTheme.bodySmall),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => showAddSheet(
                context,
                dayKey(ref.read(todayProvider)),
                kind: EntryKind.note,
                journal: true,
              ),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.journalWrite),
            ),
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            EmptyState(l10n.journalEmpty, icon: Icons.lock_outline),
          for (final entry in entries)
            Padding(
              key: ValueKey(entry.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatDay(entry.day, l10n.localeName),
                      style: textTheme.titleSmall,
                    ),
                    if (entry.title.isNotEmpty || entry.titleKey != null)
                      SensitiveText(
                        localizedTitle(entry.title, entry.titleKey, l10n),
                      ),
                    if (entry.body.isNotEmpty)
                      SensitiveText(
                        localizedEntryText(entry.body, entry.bodyKey, l10n),
                      ),
                    if (entry.photos.isNotEmpty)
                      Text(
                        l10n.photoCount(entry.photos.length),
                        style: textTheme.bodySmall,
                      ),
                    SyncStateLabel.entry(entry.id),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => showAddSheet(
                            context,
                            entry.day,
                            kind: entry.kind,
                            journal: true,
                            entryId: entry.id,
                          ),
                          child: Text(l10n.editEntry),
                        ),
                        TextButton(
                          onPressed: () => share(entry),
                          child: Text(l10n.shareWithPartner),
                        ),
                        TextButton(
                          onPressed: () => delete(entry),
                          child: Text(l10n.delete),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
