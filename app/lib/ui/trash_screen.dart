import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'widgets.dart';

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final trash = ref.watch(trashEntriesProvider);

    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    Future<void> confirmPermanentDelete([MemoryEntry? entry]) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(entry == null ? l10n.emptyTrash : l10n.deleteForever),
          content: Text(
            entry == null ? l10n.emptyTrashConfirm : l10n.deleteForeverConfirm,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.deleteForever),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final notifier = ref.read(appDataProvider.notifier);
      if (entry == null) {
        notifier.emptyTrash();
      } else {
        notifier.deleteForever(entry.id);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/us'),
        ),
        title: Text(l10n.trashTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.trashSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (trash.isEmpty)
              EmptyState(l10n.trashEmpty, icon: Icons.delete_outline)
            else
              ...trash.map((entry) {
                final title = entry.kind == EntryKind.milestone
                    ? localizedTitle(entry.title, entry.titleKey, l10n)
                    : entry.kind == EntryKind.capsule
                    ? l10n.capsule
                    : (entry.body.isEmpty
                          ? l10n.savedMoment
                          : localizedEntryText(
                              entry.body,
                              entry.bodyKey,
                              l10n,
                            ));
                final restore = TextButton(
                  onPressed: () =>
                      ref.read(appDataProvider.notifier).restoreEntry(entry.id),
                  child: Text(l10n.restore),
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                formatDay(entry.day, l10n.localeName),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (largeText) restore,
                            ],
                          ),
                        ),
                        if (!largeText) restore,
                        IconButton(
                          tooltip: l10n.deleteForever,
                          onPressed: () => confirmPermanentDelete(entry),
                          icon: Icon(
                            Icons.delete_forever_outlined,
                            color: scheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            if (trash.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => confirmPermanentDelete(),
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(l10n.emptyTrash),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
