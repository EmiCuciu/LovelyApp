import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../core/app_error.dart';
import '../../core/app_error_messages.dart';
import '../../core/auth_redirect.dart';
import '../../core/memory_search.dart';
import '../../data/auth/auth_controller.dart';

enum _DeleteChoice { export, proceed }

class DeleteAccountButton extends ConsumerWidget {
  const DeleteAccountButton({super.key, required this.onExport});

  final Future<void> Function() onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      onPressed: () => _delete(context, ref),
      icon: const Icon(Icons.person_remove_outlined),
      label: Text(l10n.deleteAccount),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final choice = await showDialog<_DeleteChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccount),
        content: SingleChildScrollView(child: Text(l10n.deleteAccountWarning)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_DeleteChoice.export),
            child: Text(l10n.exportFirst),
          ),
          FilledButton(
            key: const ValueKey('continueDelete'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(_DeleteChoice.proceed),
            child: Text(l10n.deleteAccountContinue),
          ),
        ],
      ),
    );
    if (choice == _DeleteChoice.export) return onExport();
    if (choice != _DeleteChoice.proceed || !context.mounted) return;
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _ConfirmDeletionDialog(),
    );
    if (password == null) return;
    try {
      await controller.deleteAccount(password);
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
      router.go(AuthRoutes.welcome);
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(appErrorMessage(error.code, l10n))),
      );
    }
  }
}

class _ConfirmDeletionDialog extends StatefulWidget {
  const _ConfirmDeletionDialog();

  @override
  State<_ConfirmDeletionDialog> createState() => _ConfirmDeletionDialogState();
}

class _ConfirmDeletionDialogState extends State<_ConfirmDeletionDialog> {
  final _word = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.deleteAccount),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('deleteWord'),
              controller: _word,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.deleteAccountType(l10n.deleteAccountWord),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('deletePassword'),
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.password),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ListenableBuilder(
          listenable: Listenable.merge([_word, _password]),
          builder: (context, _) => FilledButton(
            key: const ValueKey('confirmDelete'),
            onPressed:
                foldForSearch(_word.text.trim()) ==
                        foldForSearch(l10n.deleteAccountWord) &&
                    _password.text.isNotEmpty
                ? () => Navigator.of(context).pop(_password.text)
                : null,
            child: Text(l10n.deleteAccountConfirm),
          ),
        ),
      ],
    );
  }
}
