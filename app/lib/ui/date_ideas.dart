import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:uuid/uuid.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'sync_state_label.dart';
import 'widgets.dart';

List<DateIdea> _sorted(List<DateIdea> ideas) {
  int rank(DateIdea idea) => idea.isDone
      ? 2
      : idea.plannedDate != null
      ? 0
      : 1;
  return [...ideas]..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    final byDate = (a.plannedDate ?? '').compareTo(b.plannedDate ?? '');
    return byDate != 0 ? byDate : a.createdAt.compareTo(b.createdAt);
  });
}

Future<void> _plan(BuildContext context, WidgetRef ref, DateIdea idea) async {
  final notifier = ref.read(appDataProvider.notifier);
  final initial = idea.plannedDate == null
      ? ref.read(todayProvider)
      : parseDay(idea.plannedDate!);
  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(initial.year - 100),
    lastDate: DateTime(initial.year + 100, 12, 31),
  );
  if (picked == null) return;
  notifier.updateDateIdea(
    idea.id,
    (current) => current.copyWith(plannedDate: dayKey(picked)),
  );
}

/// The date ideas jar: the couple's saved ideas, picked by hand or at random.
class DateIdeasSection extends ConsumerWidget {
  const DateIdeasSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ideas = _sorted(ref.watch(appDataProvider).dateIdeas);
    final candidates = ideas
        .where((idea) => !idea.isDone && idea.plannedDate == null)
        .toList();

    Future<void> add() async {
      final notifier = ref.read(appDataProvider.notifier);
      final createdAt = ref.read(clockProvider)().toUtc();
      final written = await showDialog<_IdeaText>(
        context: context,
        builder: (context) => const _IdeaDialog(),
      );
      if (written == null) return;
      notifier.saveDateIdea(
        DateIdea(
          id: const Uuid().v4(),
          title: written.title,
          details: written.details,
          createdAt: createdAt,
        ),
      );
    }

    Future<void> pickRandom() async {
      final picked = await showDialog<DateIdea>(
        context: context,
        builder: (context) => _RandomIdeaDialog(candidates),
      );
      if (picked != null && context.mounted) {
        await _plan(context, ref, picked);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.dateIdeas, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: Text(l10n.addDateIdea),
            ),
            OutlinedButton.icon(
              onPressed: candidates.isEmpty ? null : pickRandom,
              icon: const Icon(Icons.casino_outlined),
              label: Text(l10n.pickRandomIdea),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (ideas.isEmpty)
          EmptyState(l10n.noDateIdeas, icon: Icons.lightbulb_outline)
        else
          for (final idea in ideas)
            Padding(
              key: ValueKey(idea.id),
              padding: const EdgeInsets.only(bottom: 12),
              child: _IdeaCard(idea),
            ),
      ],
    );
  }
}

class _IdeaCard extends ConsumerWidget {
  final DateIdea idea;

  const _IdeaCard(this.idea);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(appDataProvider.notifier);
    final planned = idea.plannedDate;

    Future<void> edit() async {
      final written = await showDialog<_IdeaText>(
        context: context,
        builder: (context) => _IdeaDialog(initial: idea),
      );
      if (written == null) return;
      notifier.updateDateIdea(
        idea.id,
        (current) =>
            current.copyWith(title: written.title, details: written.details),
      );
    }

    Future<void> remove() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.deleteIdeaConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteIdea),
            ),
          ],
        ),
      );
      if (confirmed ?? false) notifier.deleteDateIdea(idea.id);
    }

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SensitiveText(idea.title, style: textTheme.titleMedium),
                if (idea.details.isNotEmpty) SensitiveText(idea.details),
                if (planned != null)
                  Text(
                    l10n.plannedFor(formatDay(planned, l10n.localeName)),
                    style: textTheme.bodySmall,
                  ),
                if (idea.isDone)
                  Text(l10n.ideaDone, style: textTheme.bodySmall),
              ],
            ),
          ),
          SyncStateLabel.dateIdea(idea.id),
          Wrap(
            children: [
              IconButton(
                tooltip: idea.isDone ? l10n.markIdeaNotDone : l10n.markIdeaDone,
                isSelected: idea.isDone,
                icon: const Icon(Icons.check_circle_outline),
                selectedIcon: const Icon(Icons.check_circle),
                onPressed: () => notifier.updateDateIdea(
                  idea.id,
                  (current) => current.copyWith(
                    status: current.isDone
                        ? DateIdeaStatus.idea
                        : DateIdeaStatus.done,
                  ),
                ),
              ),
              IconButton(
                tooltip: planned == null ? l10n.planIdea : l10n.changeIdeaDate,
                icon: const Icon(Icons.event_outlined),
                onPressed: () => _plan(context, ref, idea),
              ),
              if (planned != null)
                IconButton(
                  tooltip: l10n.removePlan,
                  icon: const Icon(Icons.event_busy_outlined),
                  onPressed: () => notifier.updateDateIdea(
                    idea.id,
                    (current) => current.copyWith(plannedDate: null),
                  ),
                ),
              IconButton(
                tooltip: l10n.editDateIdea,
                icon: const Icon(Icons.edit_outlined),
                onPressed: edit,
              ),
              IconButton(
                tooltip: l10n.deleteIdea,
                icon: const Icon(Icons.delete_outline),
                onPressed: remove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The date ideas planned for one day; empty when there are none.
class PlannedIdeasCard extends ConsumerWidget {
  final String day;

  const PlannedIdeasCard({super.key, required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ideas = ref
        .watch(appDataProvider)
        .dateIdeas
        .where((idea) => idea.plannedDate == day)
        .toList();
    if (ideas.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(l10n.plannedIdeas),
            for (final idea in ideas)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  idea.isDone
                      ? Icons.check_circle
                      : Icons.local_activity_outlined,
                ),
                title: SensitiveText(idea.title),
                subtitle: idea.isDone ? Text(l10n.ideaDone) : null,
                onTap: () => context.go('/dates'),
              ),
          ],
        ),
      ),
    );
  }
}

typedef _IdeaText = ({String title, String details});

class _IdeaDialog extends StatefulWidget {
  final DateIdea? initial;

  const _IdeaDialog({this.initial});

  @override
  State<_IdeaDialog> createState() => _IdeaDialogState();
}

class _IdeaDialogState extends State<_IdeaDialog> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _details = TextEditingController(text: widget.initial?.details);

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int max, {
    int lines = 1,
  }) => TextField(
    controller: controller,
    autofocus: controller == _title,
    minLines: lines,
    maxLines: lines == 1 ? 1 : 5,
    inputFormatters: [CodePointLimit(max)],
    buildCounter:
        (_, {required currentLength, required isFocused, maxLength}) =>
            Text('${controller.text.runes.length}/$max'),
    decoration: InputDecoration(labelText: label),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.initial == null ? l10n.addDateIdea : l10n.editDateIdea,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _field(_title, l10n.ideaTitle, maxDateIdeaTitleLength),
          _field(
            _details,
            l10n.ideaDetails,
            maxDateIdeaDetailsLength,
            lines: 2,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        ValueListenableBuilder(
          valueListenable: _title,
          builder: (context, title, _) => FilledButton(
            onPressed: title.text.trim().isEmpty
                ? null
                : () => Navigator.pop<_IdeaText>(context, (
                    title: _title.text.trim(),
                    details: _details.text.trim(),
                  )),
            child: Text(l10n.saveDetails),
          ),
        ),
      ],
    );
  }
}

class _RandomIdeaDialog extends StatefulWidget {
  final List<DateIdea> candidates;

  const _RandomIdeaDialog(this.candidates);

  @override
  State<_RandomIdeaDialog> createState() => _RandomIdeaDialogState();
}

class _RandomIdeaDialogState extends State<_RandomIdeaDialog> {
  final _random = Random();
  late var _index = _random.nextInt(widget.candidates.length);

  void _another() => setState(() {
    final step = 1 + _random.nextInt(widget.candidates.length - 1);
    _index = (_index + step) % widget.candidates.length;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final idea = widget.candidates[_index];
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.randomIdeaTitle),
      content: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SensitiveText(
              idea.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (idea.details.isNotEmpty) SensitiveText(idea.details),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: widget.candidates.length > 1 ? _another : null,
          child: Text(l10n.pickAnother),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, idea),
          child: Text(l10n.planIdea),
        ),
      ],
    );
  }
}
