import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../data/auth/auth_controller.dart';

class ForgetAccountButton extends ConsumerWidget {
  const ForgetAccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return TextButton(
      onPressed: () async {
        final controller = ref.read(authControllerProvider.notifier);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.forgetAccount),
            content: SingleChildScrollView(
              child: Text(l10n.forgetAccountWarning),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: const ValueKey('confirmForget'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.forgetAccount),
              ),
            ],
          ),
        );
        if (confirmed == true) await controller.forgetPreviousAccount();
      },
      child: Text(l10n.forgetAccount),
    );
  }
}
