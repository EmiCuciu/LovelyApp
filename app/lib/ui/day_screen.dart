import 'package:flutter/material.dart' hide Visibility;
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/date_logic.dart';
import '../core/memory_access.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'add_sheet.dart';
import 'date_ideas.dart';
import 'entry_responses.dart';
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
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
  final bool withAddButton;

  const DayPane({super.key, required this.day, this.withAddButton = false});

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      child: DayDetail(
        key: ValueKey(day),
        day: day,
        withAddButton: withAddButton,
      ),
    ),
  );
}

class DayDetail extends ConsumerWidget {
  final String day;
  final bool withAddButton;

  const DayDetail({super.key, required this.day, this.withAddButton = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(appDataProvider);
    final today = ref.watch(todayProvider);
    final entries = ref.watch(dayEntriesProvider(day));
    final perspectives = ref.watch(perspectivesProvider(day));
    final capsules = ref.watch(dayCapsulesProvider(day));
    final openingToday = ref
        .watch(capsulesProvider)
        .where(
          (e) =>
              e.revealDate == day &&
              e.day != day &&
              isCapsuleRevealed(e, data.openedCapsules, today),
        )
        .toList();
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
        _DayDetailsRow(day: day),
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
                  if (readable(entry))
                    EntryResponses(entry: entry, authorName: profileLabel),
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
                      MergeSemantics(
                        child: Semantics(
                          button: true,
                          label: l10n.photoPosition(index + 1, photos.length),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => showPhotoViewer(context, day, index),
                            child: MemoryPhoto(
                              data: photo.data,
                              url: photo.url,
                              width: 90,
                              height: 90,
                            ),
                          ),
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
              _OwnPerspective(
                day: day,
                profile: currentProfile,
                author: myName,
                partner: partnerName,
                mine: myP,
                theirs: partnerP,
              ),
              if (myP != null) SyncStateLabel.perspective((day, myP.authorId)),
              const SizedBox(height: 10),
              _PartnerPerspective(
                profile: partnerAuthor == null
                    ? partnerProfile
                    : ref.watch(authorProfileProvider)(partnerAuthor),
                author: partnerName,
                mine: myP,
                theirs: partnerP,
              ),
            ],
          ),
        ),
        PlannedIdeasCard(day: day),
        for (final capsule in capsules) ...[
          const SizedBox(height: 16),
          _CapsuleCard(capsule: capsule, authorName: profileLabel),
        ],
        if (capsules.isEmpty) ...[
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.capsule),
                const SizedBox(height: 10),
                Text(
                  l10n.noCapsuleSub,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
        for (final capsule in openingToday) ...[
          const SizedBox(height: 16),
          SoftCard(
            color: scheme.primaryContainer,
            child: TextButton.icon(
              onPressed: () => context.go('/day/${capsule.day}'),
              icon: const Icon(Icons.hourglass_bottom),
              label: Text(
                l10n.capsuleFromDay(formatDay(capsule.day, l10n.localeName)),
              ),
            ),
          ),
        ],
        if (withAddButton) ...[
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
      ],
    );
  }
}

String _moodLabel(Mood mood, AppLocalizations l10n) => switch (mood) {
  Mood.happy => l10n.moodHappy,
  Mood.calm => l10n.moodCalm,
  Mood.loved => l10n.moodLoved,
  Mood.excited => l10n.moodExcited,
  Mood.tired => l10n.moodTired,
  Mood.sad => l10n.moodSad,
};

class _DayDetailsRow extends ConsumerWidget {
  final String day;

  const _DayDetailsRow({required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mood =
        Mood.values.asNameMap()[ref.watch(
          appDataProvider.select((data) => data.moods[day]),
        )];
    final location = ref.watch(
      appDataProvider.select((data) => data.locations[day]),
    );

    Future<void> edit() async {
      final notifier = ref.read(appDataProvider.notifier);
      final result = await showDialog<(Mood?, String)>(
        context: context,
        builder: (context) => _DayDetailsDialog(mood, location ?? ''),
      );
      if (result == null) return;
      final (newMood, newLocation) = result;
      if (newMood != mood) {
        notifier.setDayDetail(day, DayField.mood, newMood?.name);
      }
      if (newLocation != (location ?? '')) {
        notifier.setDayDetail(
          day,
          DayField.location,
          newLocation.isEmpty ? null : newLocation,
        );
      }
    }

    return Wrap(
      spacing: 8,
      children: [
        ActionChip(
          avatar: const Icon(Icons.mood),
          label: Text(mood == null ? l10n.noMood : _moodLabel(mood, l10n)),
          onPressed: edit,
        ),
        ActionChip(
          avatar: const Icon(Icons.place_outlined),
          label: Text(location ?? l10n.addPlace),
          onPressed: edit,
        ),
      ],
    );
  }
}

class _DayDetailsDialog extends StatefulWidget {
  final Mood? mood;
  final String location;

  const _DayDetailsDialog(this.mood, this.location);

  @override
  State<_DayDetailsDialog> createState() => _DayDetailsDialogState();
}

class _DayDetailsDialogState extends State<_DayDetailsDialog> {
  late Mood? _mood = widget.mood;
  late final _location = TextEditingController(text: widget.location);

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.dayDetails),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mood in Mood.values)
                ChoiceChip(
                  label: Text(_moodLabel(mood, l10n)),
                  selected: _mood == mood,
                  onSelected: (selected) =>
                      setState(() => _mood = selected ? mood : null),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _location,
            maxLength: maxLocationLength,
            decoration: InputDecoration(labelText: l10n.locationName),
          ),
          const SizedBox(height: 16),
          Text(
            visibilityLabel(Visibility.shared, l10n),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, (_mood, _location.text.trim())),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

bool _perspectivesOpen(Perspective? mine, Perspective? theirs) =>
    (mine?.ready ?? false) && (theirs?.ready ?? false);

class _OwnPerspective extends ConsumerWidget {
  final String day;
  final Profile? profile;
  final String author;
  final String partner;
  final Perspective? mine;
  final Perspective? theirs;

  const _OwnPerspective({
    required this.day,
    required this.profile,
    required this.author,
    required this.partner,
    required this.mine,
    required this.theirs,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);
    final text = mine == null
        ? ''
        : localizedEntryText(mine!.body, mine!.bodyKey, l10n);
    final ready = mine?.ready ?? false;
    final revealed =
        (mine?.revealedEarly ?? false) || _perspectivesOpen(mine, theirs);
    final notifier = ref.read(appDataProvider.notifier);

    Future<void> write() async {
      final written = await showDialog<String>(
        context: context,
        builder: (context) => _PerspectiveDialog(text),
      );
      if (written == null || written.trim() == text) return;
      notifier.upsertPerspective(
        (mine ?? Perspective(day: day, authorId: currentUserId)).copyWith(
          body: written.trim(),
        ),
      );
    }

    return _PerspectiveCard(
      profile: profile,
      author: author,
      status: revealed
          ? l10n.revealed
          : ready
          ? l10n.ready
          : l10n.writing,
      highlighted: ready,
      text: text.isEmpty ? l10n.emptyDay : text,
      caption: ready && !revealed ? l10n.waitingForPartner(partner) : null,
      actions: [
        if (!ready)
          TextButton(onPressed: write, child: Text(l10n.writePerspective)),
        if (!ready && text.isNotEmpty)
          TextButton(
            onPressed: () => notifier.markPerspectiveReady(day, mine!.authorId),
            child: Text(l10n.markReady),
          ),
        if (ready && !revealed)
          TextButton(
            onPressed: () =>
                notifier.upsertPerspective(mine!.copyWith(revealedEarly: true)),
            child: Text(l10n.revealEarly),
          ),
      ],
    );
  }
}

class _PartnerPerspective extends StatelessWidget {
  final Profile? profile;
  final String author;
  final Perspective? mine;
  final Perspective? theirs;

  const _PartnerPerspective({
    required this.profile,
    required this.author,
    required this.mine,
    required this.theirs,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final visible = isPartnerPerspectiveVisible(mine, theirs);
    final ready = theirs?.ready ?? false;
    final text = theirs == null
        ? ''
        : localizedEntryText(theirs!.body, theirs!.bodyKey, l10n);
    return _PerspectiveCard(
      profile: profile,
      author: author,
      status: visible
          ? l10n.revealed
          : ready
          ? l10n.ready
          : theirs == null
          ? l10n.waiting
          : l10n.writing,
      highlighted: visible || ready,
      text: !visible
          ? ready
                ? l10n.partnerReady(author)
                : l10n.waitingForPartner(author)
          : text.isEmpty
          ? l10n.arrivesWithSync
          : text,
    );
  }
}

class _PerspectiveCard extends StatelessWidget {
  final Profile? profile;
  final String author;
  final String status;
  final bool highlighted;
  final String text;
  final String? caption;
  final List<Widget> actions;

  const _PerspectiveCard({
    required this.profile,
    required this.author,
    required this.status,
    required this.highlighted,
    required this.text,
    this.caption,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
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
              ProfileAvatar(profile: profile),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  author,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 10),
              Chip(
                label: Text(status),
                backgroundColor: highlighted
                    ? scheme.primaryContainer
                    : scheme.surface,
                labelStyle: TextStyle(
                  fontSize: 11,
                  color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SensitiveText(text),
          if (caption != null) ...[
            const SizedBox(height: 6),
            Text(caption!, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

class _PerspectiveDialog extends StatefulWidget {
  final String initial;

  const _PerspectiveDialog(this.initial);

  @override
  State<_PerspectiveDialog> createState() => _PerspectiveDialogState();
}

class _PerspectiveDialogState extends State<_PerspectiveDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.perspectives),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 3,
        maxLines: 6,
        decoration: InputDecoration(hintText: l10n.notePlaceholder),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _CapsuleCard extends ConsumerWidget {
  final MemoryEntry capsule;

  final String Function(String authorId) authorName;

  const _CapsuleCard({required this.capsule, required this.authorName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final open =
        ref.watch(entryAccessProvider)(capsule) == MemoryAccess.readable;
    final text = localizedEntryText(capsule.body, capsule.bodyKey, l10n);
    final revealDate = capsule.revealDate == null
        ? null
        : formatDay(capsule.revealDate!, l10n.localeName);
    return SoftCard(
      color: open ? Theme.of(context).colorScheme.primaryContainer : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(l10n.capsule),
          const SizedBox(height: 10),
          SyncStateLabel.entry(capsule.id),
          if (open) ...[
            if (text.isNotEmpty)
              SensitiveText(text)
            else if (capsule.photos.isEmpty)
              Text(l10n.arrivesWithSync, style: textTheme.bodyMedium),
            if (capsule.photos.isNotEmpty) ...[
              const SizedBox(height: 10),
              MemoryPhoto(data: capsule.photos.first, height: 120),
            ],
            const SizedBox(height: 8),
            Text(l10n.capsuleRevealed, style: textTheme.bodySmall),
            EntryResponses(entry: capsule, authorName: authorName),
          ] else ...[
            Text(
              revealDate == null
                  ? l10n.capsuleHidden
                  : l10n.capsuleHiddenWithDate(revealDate),
              style: textTheme.bodyMedium,
            ),
            if (revealDate != null)
              Text(l10n.capsuleWaiting(revealDate), style: textTheme.bodySmall)
            else ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(appDataProvider.notifier).openCapsule(capsule.id),
                icon: const Icon(Icons.lock_open_outlined),
                label: Text(l10n.openCapsule),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
