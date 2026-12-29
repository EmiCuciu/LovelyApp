import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../core/memory_access.dart';
import '../core/picked_file.dart';
import '../data/app_state.dart';
import '../data/local/ids.dart';
import '../data/media/media_providers.dart';
import '../data/models.dart';
import 'widgets.dart';

Future<void> showAddSheet(
  BuildContext context,
  String day, {
  EntryKind? kind,
  bool journal = false,
  String? entryId,
}) {
  final sheet = AddSheet(
    day: day,
    kind: kind,
    journal: journal,
    entryId: entryId,
  );
  if (isWideLayout(context)) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(padding: const EdgeInsets.only(top: 16), child: sheet),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: sheet,
    ),
  );
}

class AddSheet extends ConsumerStatefulWidget {
  final String day;
  final EntryKind? kind;

  final bool journal;
  final String? entryId;

  const AddSheet({
    super.key,
    required this.day,
    this.kind,
    this.journal = false,
    this.entryId,
  });

  @override
  ConsumerState<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<AddSheet> {
  EntryKind _kind = EntryKind.note;
  final _bodies = {
    for (final kind in EntryKind.values) kind: TextEditingController(),
  };
  final _title = TextEditingController();
  late final _visibilities = {
    for (final kind in EntryKind.values)
      kind: widget.journal ? Visibility.private : Visibility.shared,
  };
  final _photos = {for (final kind in EntryKind.values) kind: <String>[]};
  final _loadedPhotos = {for (final kind in EntryKind.values) kind: <String>{}};
  final _descriptions = <String, String>{};
  late String _revealDate;
  String _recurrence = 'none';
  final _loadedEntries = <EntryKind, MemoryEntry>{};
  bool _visibleToPartner = true;
  EntryKind? _pickingKind;

  TextEditingController get _body => _bodies[_kind]!;
  Visibility get _visibility => _visibilities[_kind]!;
  set _visibility(Visibility value) => _visibilities[_kind] = value;
  List<String> get _kindPhotos => _photos[_kind]!;

  @override
  void initState() {
    super.initState();
    _revealDate = widget.day;
    final existing = _editableEntries();
    for (final kind in EntryKind.values) {
      final entries = existing.where((entry) => entry.kind == kind).toList();
      if (entries.isEmpty) continue;
      _load(entries.first);
      if (kind == EntryKind.capsule) _kind = kind;
    }
    _kind = widget.kind ?? _kind;
  }

  void _load(MemoryEntry entry) {
    final kind = entry.kind;
    _loadedEntries[kind] = entry;
    _bodies[kind]!.text = entry.body;
    _visibilities[kind] = entry.visibility == Visibility.secretCapsule
        ? Visibility.shared
        : entry.visibility;
    _photos[kind]!
      ..clear()
      ..addAll(entry.photos);
    _loadedPhotos[kind]!
      ..clear()
      ..addAll(entry.photos);
    if (kind == EntryKind.capsule) {
      _revealDate = entry.revealDate ?? widget.day;
      _visibleToPartner = entry.capsuleVisibleToPartner;
    }
    if (kind == EntryKind.milestone) {
      _title.text = entry.title;
      _recurrence = entry.recurrence;
    }
  }

  @override
  void dispose() {
    for (final controller in _bodies.values) {
      controller.dispose();
    }
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photos = _kindPhotos;
    final library = ref.read(mediaLibraryProvider);
    final maxBytes = ref.read(mediaConfigProvider).maxSourceBytes;
    setState(() => _pickingKind = _kind);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      unawaited(discardPickedCopy(file.path));
      if (!mounted) return;
      if (bytes.lengthInBytes > maxBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).photoTooLarge)),
        );
        return;
      }
      final photo = await library.ingest(bytes, attached: photos);
      if (mounted && !photos.contains(photo)) photos.add(photo);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingKind = null);
    }
  }

  Future<void> _describePhoto(String id) async {
    final current =
        _descriptions[id] ??
        await ref.read(mediaLibraryProvider).descriptionOf(id);
    if (!mounted) return;
    final description = await showDialog<String>(
      context: context,
      builder: (context) => _DescriptionDialog(current),
    );
    if (description != null && mounted) {
      setState(() => _descriptions[id] = description.trim());
    }
  }

  DateTime get _tomorrow {
    final device = ref.read(todayProvider);
    final couple = ref.read(coupleTodayProvider);
    final today = couple.isAfter(device) ? couple : device;
    return DateTime(today.year, today.month, today.day + 1);
  }

  bool get _revealsTooSoon => parseDay(_revealDate).isBefore(_tomorrow);

  void _setVisibleToPartner(bool visible) => setState(() {
    _visibleToPartner = visible;
    if (!visible && _revealsTooSoon) {
      _revealDate = dayKey(_tomorrow);
    }
  });

  Future<void> _pickRevealDate() async {
    var initialDate = parseDay(_revealDate);
    final earliest = _visibleToPartner
        ? DateTime(initialDate.year - 100)
        : _tomorrow;
    if (initialDate.isBefore(earliest)) initialDate = earliest;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: earliest,
      lastDate: DateTime(initialDate.year + 100, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _revealDate = dayKey(picked));
    }
  }

  Future<void> _save() async {
    if (_pickingKind != null) return;
    final l10n = AppLocalizations.of(context);
    final loaded = _loadedEntries[_kind];
    var existing = _currentEntry(loaded);
    if (loaded != null && existing?.visibility != loaded.visibility) {
      await _explain(l10n.entryChangedElsewhere);
      return;
    }
    if (_kind == EntryKind.milestone && _title.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.enterMilestoneTitle)));
      return;
    }
    final photos = [
      ..._kindPhotos,
      ...?existing?.photos.where(
        (photo) =>
            !_loadedPhotos[_kind]!.contains(photo) &&
            !_kindPhotos.contains(photo),
      ),
    ];
    if (_kind == EntryKind.note &&
        _body.text.trim().isEmpty &&
        photos.isEmpty &&
        (existing?.photoUrls.isEmpty ?? true)) {
      if (existing != null) {
        ref.read(appDataProvider.notifier).deleteEntry(existing.id);
      }
      Navigator.pop(context);
      return;
    }
    final visibility =
        _kind != EntryKind.capsule || _visibility == Visibility.private
        ? _visibility
        : _visibleToPartner
        ? Visibility.sealed
        : Visibility.secretCapsule;
    if (visibility == Visibility.secretCapsule &&
        existing?.visibility != Visibility.secretCapsule &&
        _revealsTooSoon) {
      setState(() => _revealDate = dayKey(_tomorrow));
      await _explain(l10n.surpriseNeedsFutureDate);
      return;
    }
    if (existing?.visibility == Visibility.private &&
        visibility != Visibility.private) {
      if (!await confirmShare(context) || !mounted) return;
      final confirmed = _currentEntry(existing);
      if (confirmed == null || !sameEntry(confirmed, existing!)) {
        await _explain(l10n.entryChangedElsewhere);
        return;
      }
      existing = confirmed;
    }
    final body = _body.text.trim();
    final title = _title.text.trim();
    final entry =
        (existing ??
                MemoryEntry(
                  id: const Uuid().v4(),
                  day: widget.day,
                  authorId: ref.read(currentUserIdProvider),
                  kind: _kind,
                  createdAt: DateTime.now(),
                ))
            .copyWith(
              visibility: visibility,
              body: existing == null || body != existing.body ? body : null,
              title:
                  _kind == EntryKind.milestone &&
                      (existing == null || title != existing.title)
                  ? title
                  : null,
              revealDate: _kind == EntryKind.capsule ? _revealDate : null,
              capsuleVisibleToPartner: _kind == EntryKind.capsule
                  ? _visibleToPartner
                  : null,
              recurrence: _kind == EntryKind.milestone ? _recurrence : null,
              photos: List.unmodifiable(photos),
            );
    final library = ref.read(mediaLibraryProvider);
    for (final MapEntry(:key, :value) in _descriptions.entries) {
      if (photos.contains(mediaRef(key))) {
        unawaited(library.describe(key, value));
      }
    }
    ref.read(appDataProvider.notifier).addEntry(entry);
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.savedLocally)));
  }

  List<MemoryEntry> _editableEntries() {
    final access = ref.read(entryAccessProvider);
    final currentUserId = ref.read(currentUserIdProvider);
    final entries = ref.read(dayEntriesProvider(widget.day));
    bool own(MemoryEntry entry) => isOwnMemory(entry.authorId, currentUserId);
    bool journalNote(MemoryEntry entry) =>
        entry.kind == EntryKind.note && entry.visibility == Visibility.private;
    if (widget.journal) {
      return entries
          .where(
            (entry) =>
                own(entry) &&
                entry.visibility == Visibility.private &&
                (widget.entryId == null || entry.id == widget.entryId),
          )
          .toList();
    }
    return [
      ...entries.where((entry) => own(entry) && !journalNote(entry)),
      ...entries.where(
        (entry) =>
            !own(entry) &&
            entry.kind == EntryKind.milestone &&
            access(entry) == MemoryAccess.readable,
      ),
    ];
  }

  MemoryEntry? _currentEntry(MemoryEntry? loaded) => ref
      .read(dayEntriesProvider(widget.day))
      .where((entry) => entry.id == loaded?.id)
      .firstOrNull;

  Future<void> _explain(String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final keyboardFirst =
        isWideLayout(context) ||
        const {
          TargetPlatform.windows,
          TargetPlatform.linux,
          TargetPlatform.macOS,
        }.contains(defaultTargetPlatform);

    final currentUserId = ref.watch(currentUserIdProvider);
    final existing = _loadedEntries[_kind];
    final milestones = _editableEntries()
        .where((entry) => entry.kind == EntryKind.milestone)
        .toList();
    final partnersMilestone =
        _kind == EntryKind.milestone &&
        existing != null &&
        existing.authorId != currentUserId &&
        existing.authorId != localProfileId;

    final form = SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              formatDay(widget.day, l10n.localeName),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.savedLocally,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            if (!widget.journal)
              Wrap(
                spacing: 8,
                children: EntryKind.values.map((kind) {
                  final label = switch (kind) {
                    EntryKind.note => l10n.addNote,
                    EntryKind.capsule => l10n.addTimeCapsule,
                    EntryKind.milestone => l10n.addMilestone,
                  };
                  return ChoiceChip(
                    label: Text(label),
                    selected: _kind == kind,
                    onSelected: (_) => setState(() => _kind = kind),
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            if (_kind == EntryKind.milestone) ...[
              if (milestones.length > 1) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    for (final milestone in milestones)
                      ChoiceChip(
                        label: Text(
                          localizedTitle(
                            milestone.title,
                            milestone.titleKey,
                            l10n,
                          ),
                        ),
                        selected: milestone.id == existing?.id,
                        onSelected: (_) => setState(() => _load(milestone)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _title,
                autofocus: keyboardFirst,
                decoration: InputDecoration(labelText: l10n.milestoneTitle),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in [
                    ('none', l10n.once),
                    ('monthly', l10n.monthly),
                    ('yearly', l10n.yearly),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _recurrence == value,
                      onSelected: (_) => setState(() => _recurrence = value),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (!partnersMilestone) ...[
              TextField(
                controller: _body,
                autofocus: keyboardFirst,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: _kind == EntryKind.capsule
                      ? l10n.capsuleMessage
                      : l10n.noteLabel,
                  hintText: l10n.notePlaceholder,
                ),
              ),
              if (_kind == EntryKind.capsule) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickRevealDate,
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(
                    '${l10n.revealDate}: ${formatDay(_revealDate, l10n.localeName)}',
                  ),
                ),
                if (_visibility != Visibility.private)
                  CheckboxListTile(
                    value: _visibleToPartner,
                    onChanged: (value) => _setVisibleToPartner(value ?? true),
                    title: Text(l10n.visibleToPartner),
                    subtitle: _visibleToPartner
                        ? null
                        : Text(l10n.surpriseHint),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
              const SizedBox(height: 12),
              if (widget.journal) ...[
                Text(visibilityLabel(Visibility.private, l10n)),
                const SizedBox(height: 14),
              ] else if (_kind != EntryKind.capsule) ...[
                Wrap(
                  spacing: 8,
                  children: Visibility.values
                      .where((v) => v != Visibility.secretCapsule)
                      .map((v) {
                        return ChoiceChip(
                          label: Text(visibilityLabel(v, l10n)),
                          selected: _visibility == v,
                          onSelected: (_) => setState(() => _visibility = v),
                        );
                      })
                      .toList(),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                l10n.photoOptional,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.originalsStayOnDevice,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount:
                      _kindPhotos.length + (_pickingKind == _kind ? 2 : 1),
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (_pickingKind == _kind && index == _kindPhotos.length) {
                      return Semantics(
                        label: l10n.addingPhoto,
                        child: const SizedBox(
                          width: 82,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      );
                    }
                    if (index >= _kindPhotos.length) {
                      return FocusableTap(
                        label: l10n.addPhoto,
                        onTap: _pickingKind == null ? _pickPhoto : null,
                        child: Container(
                          width: 82,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: scheme.outline),
                          ),
                          child: Icon(
                            _pickingKind == null
                                ? Icons.add_a_photo_outlined
                                : Icons.hourglass_top,
                            color: scheme.primary,
                          ),
                        ),
                      );
                    }
                    return Stack(
                      children: [
                        if (mediaIdOf(_kindPhotos[index]) case final id?)
                          FocusableTap(
                            label: l10n.photoDescription,
                            onTap: () => _describePhoto(id),
                            child: MemoryPhoto(
                              data: _kindPhotos[index],
                              width: 82,
                              height: 82,
                            ),
                          )
                        else
                          MemoryPhoto(
                            data: _kindPhotos[index],
                            width: 82,
                            height: 82,
                          ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: FocusableTap(
                            label: l10n.removePhoto,
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _kindPhotos.removeAt(index)),
                            child: Container(
                              width: kMinInteractiveDimension,
                              height: kMinInteractiveDimension,
                              padding: const EdgeInsets.all(2),
                              alignment: Alignment.topRight,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: scheme.error,
                                child: Icon(
                                  Icons.close,
                                  size: 14,
                                  color: scheme.onError,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 18),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: _pickingKind == null ? _save : null,
                  child: Text(l10n.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
      },
      child: FocusTraversalGroup(child: form),
    );
  }
}

class _DescriptionDialog extends StatefulWidget {
  final String initial;

  const _DescriptionDialog(this.initial);

  @override
  State<_DescriptionDialog> createState() => _DescriptionDialogState();
}

class _DescriptionDialogState extends State<_DescriptionDialog> {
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
      title: Text(l10n.photoDescription),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 200,
        decoration: InputDecoration(hintText: l10n.photoDescriptionHint),
        onSubmitted: (value) => Navigator.pop(context, value),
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
