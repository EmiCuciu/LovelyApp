import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
import '../core/memory_access.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'add_sheet.dart';
import 'photo_viewer.dart';
import 'sync_state_label.dart';
import 'widgets.dart';

class DayScreen extends ConsumerWidget {
  final String day;

  const DayScreen({super.key, required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        title: Text(formatDay(day, l10n.localeName)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        child: DayDetail(day: day),
      ),
    );
  }
}

class DayPane extends StatelessWidget {
  final String day;

  const DayPane({super.key, required this.day});

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      child: DayDetail(key: ValueKey(day), day: day),
    ),
  );
}

class DayDetail extends ConsumerWidget {
  final String day;

  const DayDetail({super.key, required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(appDataProvider);
    final today = ref.watch(todayProvider);
    final entries = ref.watch(dayEntriesProvider(day));
    final perspectives = ref.watch(perspectivesProvider(day));
    final capsule = ref.watch(dayCapsuleProvider(day));
    final currentUserId = ref.watch(currentUserIdProvider);
    final currentProfile = ref.watch(currentProfileProvider);
    final partnerProfile = ref.watch(partnerProfileProvider);
    final profiles = ref.watch(profilesProvider);
    final note = entries.where((e) => e.kind == EntryKind.note).toList();
    final date = DateTime.parse(day);
    final milestone = ref
        .watch(milestoneProvider)
        .where((e) => occursOn(e, date))
        .toList();
    final photos = ref.watch(dayPhotosProvider(day));
    final cover = ref.watch(dayCoverProvider(day));
    final access = ref.watch(entryAccessProvider);
    bool readable(MemoryEntry entry) => access(entry) == MemoryAccess.readable;

    String profileLabel(String authorId) {
      if (isOwnMemory(authorId, currentUserId)) {
        final name = currentProfile?.displayName.trim() ?? '';
        return name.isEmpty ? l10n.you : name;
      }
      for (final profile in profiles) {
        if (profile.id == authorId) {
          final name = profile.displayName.trim();
          if (name.isNotEmpty) return name;
        }
      }
      return l10n.partner;
    }

    final myName = profileLabel(currentUserId);
    final mine = perspectives
        .where((p) => isOwnMemory(p.authorId, currentUserId))
        .toList();
    final theirs = perspectives
        .where((p) => !isOwnMemory(p.authorId, currentUserId))
        .toList();
    final myP = mine.isEmpty ? null : mine.first;
    final partnerP =
        theirs.where((p) => p.authorId == partnerProfile?.id).firstOrNull ??
        theirs.firstOrNull;
    final partnerAuthor = partnerP?.authorId ?? partnerProfile?.id;
    final partnerName = partnerAuthor == null
        ? l10n.partner
        : profileLabel(partnerAuthor);

    final capsuleOpen = capsule != null && readable(capsule);
    final capsuleSealed =
        capsule != null &&
        !capsuleOpen &&
        isCapsuleRevealed(capsule, data.openedCapsules, today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: cover == null
              ? Container(
                  height: 170,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFD8C4C8), Color(0xFFA88990)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                )
              : MemoryPhoto(data: cover.data, url: cover.url, height: 170),
        ),
        const SizedBox(height: 18),
        Text(
          formatLongDay(day, l10n.localeName),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (milestone.isNotEmpty)
              Chip(
                label: Text(l10n.milestoneBanner),
                backgroundColor: scheme.secondaryContainer,
              ),
            for (final entry in milestone)
              if (entry.id != anniversaryMilestoneId)
                SyncStateLabel.entry(entry.id),
          ],
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(l10n.sharedNote),
              const SizedBox(height: 10),
              if (note.isEmpty)
                Text(
                  l10n.emptyDay,
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final entry in note) ...[
                  SensitiveText(
                    readable(entry)
                        ? localizedEntryText(entry.body, entry.bodyKey, l10n)
                        : l10n.sealed,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${profileLabel(entry.authorId)} · ${visibilityLabel(entry.visibility, l10n)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  SyncStateLabel.entry(entry.id),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.photos,
                trailing: Text(
                  l10n.photoCount(photos.length),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              if (photos.isEmpty)
                EmptyState(l10n.noPhotos, icon: Icons.photo_outlined)
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (index, photo) in photos.indexed)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => showPhotoViewer(context, day, index),
                        child: MemoryPhoto(
                          data: photo.data,
                          url: photo.url,
                          width: 90,
                          height: 90,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.perspectives,
                trailing: Text(
                  l10n.perspectivesHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              _PerspectiveCard(
                author: myName,
                text: myP == null
                    ? l10n.emptyDay
                    : localizedEntryText(myP.body, myP.bodyKey, l10n),
                ready: myP?.ready ?? false,
                visible: true,
                onReveal: myP?.ready == true
                    ? null
                    : () => ref
                          .read(appDataProvider.notifier)
                          .markPerspectiveReady(day, currentUserId),
                revealLabel: l10n.markReady,
              ),
              if (myP != null) SyncStateLabel.perspective((day, myP.authorId)),
              const SizedBox(height: 10),
              _PerspectiveCard(
                author: partnerName,
                text: partnerP == null
                    ? l10n.waitingForPartner(partnerName)
                    : localizedEntryText(partnerP.body, partnerP.bodyKey, l10n),
                ready: partnerP?.ready ?? false,
                visible: isPartnerPerspectiveVisible(myP, partnerP),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          color: capsuleOpen ? scheme.primaryContainer : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(l10n.capsule),
              const SizedBox(height: 10),
              if (capsule != null) SyncStateLabel.entry(capsule.id),
              if (capsule == null)
                Text(
                  l10n.noCapsuleSub,
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else if (capsuleOpen) ...[
                SensitiveText(
                  localizedEntryText(capsule.body, capsule.bodyKey, l10n),
                ),
                if (capsule.photos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  MemoryPhoto(data: capsule.photos.first, height: 120),
                ],
                const SizedBox(height: 8),
                Text(
                  l10n.capsuleRevealed,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else if (capsuleSealed)
                Text(l10n.sealed, style: Theme.of(context).textTheme.bodyMedium)
              else ...[
                Text(
                  capsule.revealDate == null
                      ? l10n.capsuleHidden
                      : l10n.capsuleHiddenWithDate(
                          formatDay(capsule.revealDate!, l10n.localeName),
                        ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (capsule.revealDate != null)
                  Text(
                    l10n.capsuleWaiting(
                      formatDay(capsule.revealDate!, l10n.localeName),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(appDataProvider.notifier)
                        .openCapsule(capsule.id),
                    icon: const Icon(Icons.lock_open_outlined),
                    label: Text(l10n.openCapsule),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () => showAddSheet(context, day),
            icon: const Icon(Icons.add),
            label: Text(l10n.addMemory),
          ),
        ),
      ],
    );
  }
}

class _PerspectiveCard extends StatelessWidget {
  final String author;
  final String text;
  final bool ready;
  final bool visible;
  final VoidCallback? onReveal;
  final String? revealLabel;

  const _PerspectiveCard({
    required this.author,
    required this.text,
    required this.ready,
    required this.visible,
    this.onReveal,
    this.revealLabel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  author,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 10),
              Chip(
                label: Text(ready ? l10n.ready : l10n.sealed),
                backgroundColor: ready
                    ? scheme.primaryContainer
                    : scheme.surface,
                labelStyle: TextStyle(
                  fontSize: 11,
                  color: ready ? scheme.primary : scheme.onSurfaceVariant,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SensitiveText(visible ? text : l10n.waitingForPartner(author)),
          if (onReveal != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onReveal, child: Text(revealLabel ?? '')),
          ],
        ],
      ),
    );
  }
}
