import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:uuid/uuid.dart';

import '../core/memory_access.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'widgets.dart';

/// The hearts and comments under a memory the member can read.
class EntryResponses extends ConsumerWidget {
  final MemoryEntry entry;
  final String Function(String authorId) authorName;

  const EntryResponses({
    super.key,
    required this.entry,
    required this.authorName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final userId = ref.watch(currentUserIdProvider);
    final data = ref.watch(appDataProvider);
    final visibleToBoth =
        entry.visibility == Visibility.shared ||
        isOwnMemory(entry.authorId, userId) ||
        entry.revealDate != null;
    if (entry.visibility == Visibility.private || !visibleToBoth) {
      return const SizedBox.shrink();
    }
    final hearts = data.reactions.where((r) => r.entryId == entry.id).toList();
    final hearted = hearts.any((r) => isOwnMemory(r.authorId, userId));
    final notifier = ref.read(appDataProvider.notifier);

    Future<void> write([Comment? comment]) async {
      final written = await showDialog<String>(
        context: context,
        builder: (context) => _CommentDialog(comment?.body ?? ''),
      );
      final body = written?.trim() ?? '';
      if (body.isEmpty || body == comment?.body) return;
      notifier.saveComment(
        comment?.copyWith(body: body) ??
            Comment(
              id: const Uuid().v4(),
              entryId: entry.id,
              authorId: userId,
              body: body,
              createdAt: ref.read(clockProvider)().toUtc(),
            ),
      );
    }

    Future<void> remove(Comment comment) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.deleteCommentConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteComment),
            ),
          ],
        ),
      );
      if (confirmed ?? false) notifier.deleteComment(comment.id);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: hearted ? l10n.removeHeart : l10n.addHeart,
              isSelected: hearted,
              icon: const Icon(Icons.favorite_border),
              selectedIcon: const Icon(Icons.favorite),
              onPressed: () => notifier.toggleHeart(entry.id),
            ),
            if (hearts.isNotEmpty)
              Text(
                l10n.heartsFrom(
                  hearts.map((r) => authorName(r.authorId)).join(', '),
                ),
                style: textTheme.bodySmall,
              ),
            TextButton.icon(
              onPressed: write,
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(l10n.addComment),
            ),
          ],
        ),
        for (final comment in data.comments)
          if (comment.entryId == entry.id)
            Row(
              children: [
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName(comment.authorId),
                          style: textTheme.titleSmall,
                        ),
                        SensitiveText(comment.body),
                      ],
                    ),
                  ),
                ),
                if (isOwnMemory(comment.authorId, userId)) ...[
                  IconButton(
                    tooltip: l10n.editComment,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => write(comment),
                  ),
                  IconButton(
                    tooltip: l10n.deleteComment,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => remove(comment),
                  ),
                ],
              ],
            ),
      ],
    );
  }
}

class _CodePointLimit extends TextInputFormatter {
  final int max;

  const _CodePointLimit(this.max);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    if (oldValue.text.runes.length == max) return oldValue;
    final text = String.fromCharCodes(newValue.text.runes.take(max));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _CommentDialog extends StatefulWidget {
  final String initial;

  const _CommentDialog(this.initial);

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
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
      scrollable: true,
      title: Text(l10n.addComment),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 5,
        inputFormatters: const [_CodePointLimit(maxCommentLength)],
        buildCounter:
            (_, {required currentLength, required isFocused, maxLength}) =>
                Text('${_controller.text.runes.length}/$maxCommentLength'),
        decoration: InputDecoration(labelText: l10n.writeComment),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.saveDetails),
        ),
      ],
    );
  }
}
