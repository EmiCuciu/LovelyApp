import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../data/sync/sync_overview.dart';
import '../data/sync/sync_providers.dart';

class SyncStateLabel extends ConsumerWidget {
  const SyncStateLabel.entry(String this.entryId, {super.key})
    : perspective = null,
      dateIdeaId = null;

  const SyncStateLabel.perspective(
    (String, String) this.perspective, {
    super.key,
  }) : entryId = null,
       dateIdeaId = null;

  const SyncStateLabel.dateIdea(String this.dateIdeaId, {super.key})
    : entryId = null,
      perspective = null;

  final String? entryId;
  final (String, String)? perspective;
  final String? dateIdeaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(syncOverviewProvider).value;
    final state =
        overview?.entries[entryId] ??
        overview?.perspectives[perspective] ??
        overview?.dateIdeas[dateIdeaId] ??
        SyncItemState.savedOnDevice;
    final (icon, text) = switch (state) {
      SyncItemState.savedOnDevice => (
        Icons.smartphone_outlined,
        l10n.syncSavedOnDevice,
      ),
      SyncItemState.syncing => (Icons.sync, l10n.syncSyncing),
      SyncItemState.synced => (Icons.cloud_done_outlined, l10n.syncSynced),
      SyncItemState.needsAttention => (
        Icons.error_outline,
        l10n.syncNeedsAttention,
      ),
    };
    final color = state == SyncItemState.needsAttention
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
