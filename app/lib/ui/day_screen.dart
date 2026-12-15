import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'add_sheet.dart';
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
    final note = entries.where((e) => e.kind == EntryKind.note).toList();
    final milestone = entries
        .where((e) => e.kind == EntryKind.milestone)
        .toList();
    final photos = <({String? data, String? url})>[];
    final revealedEntries = entries.where(
      (entry) => isCapsuleRevealed(entry, data.openedCapsules, today),
    );
    for (final entry in revealedEntries) {
      for (final photo in entry.photos) {
        photos.add((data: photo, url: null));
      }
      for (final url in entry.photoUrls) {
        photos.add((data: null, url: url));
      }
    }

    final alex = perspectives.where((p) => p.author == 'Alex').toList();
    final mia = perspectives.where((p) => p.author == 'Mia').toList();
    final alexP = alex.isEmpty ? null : alex.first;
    final miaP = mia.isEmpty ? null : mia.first;

    final capsuleOpen =
        capsule != null &&
        isCapsuleRevealed(capsule, data.openedCapsules, today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: photos.isEmpty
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
              : MemoryPhoto(
                  data: photos.first.data,
                  url: photos.first.url,
                  height: 170,
                ),
        ),
        const SizedBox(height: 18),
        Text(
          formatLongDay(day, l10n.localeName),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            if (milestone.isNotEmpty)
              Chip(
                label: Text(l10n.milestoneBanner),
                backgroundColor: scheme.secondaryContainer,
              ),
          ],
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.sharedNote,
                trailing: Text(
                  data.discreet ? '' : l10n.savedLocallyShort,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 10),
              if (note.isEmpty)
                Text(
                  l10n.emptyDay,
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final entry in note) ...[
                  SensitiveText(
                    localizedEntryText(entry.body, entry.bodyKey, l10n),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${entry.author} · ${visibilityLabel(entry.visibility, l10n)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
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
                  children: photos
                      .map(
                        (p) => MemoryPhoto(
                          data: p.data,
                          url: p.url,
                          width: 90,
                          height: 90,
                        ),
                      )
                      .toList(),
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
                author: 'Alex',
                text: alexP == null
                    ? l10n.emptyDay
                    : localizedEntryText(alexP.body, alexP.bodyKey, l10n),
                ready: alexP?.ready ?? false,
                visible: true,
              ),
              const SizedBox(height: 10),
              _PerspectiveCard(
                author: 'Mia',
                text: miaP == null
                    ? l10n.waitingForPartner
                    : localizedEntryText(miaP.body, miaP.bodyKey, l10n),
                ready: miaP?.ready ?? false,
                visible:
                    (miaP?.revealedEarly ?? false) ||
                    ((alexP?.ready ?? false) && (miaP?.ready ?? false)),
                onReveal: miaP?.ready == true
                    ? null
                    : () => ref
                          .read(appDataProvider.notifier)
                          .markPerspectiveReady(day, 'Mia'),
                revealLabel: l10n.markReady,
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
              ] else ...[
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
              Text(author, style: Theme.of(context).textTheme.titleSmall),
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
          SensitiveText(visible ? text : l10n.waitingForPartner),
          if (onReveal != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onReveal, child: Text(revealLabel ?? '')),
          ],
        ],
      ),
    );
  }
}
