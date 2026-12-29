import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../../core/app_error.dart';
import '../../core/app_error_messages.dart';
import '../../core/auth_redirect.dart';
import '../../data/auth/auth_controller.dart';
import '../widgets.dart';
import 'delete_account.dart';

class AccountCard extends ConsumerWidget {
  const AccountCard({super.key, required this.onExport});

  final Future<void> Function() onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(authControllerProvider);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(l10n.accountTitle),
          const SizedBox(height: 10),
          Text(status.user?.email ?? l10n.notSignedIn),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: status.signedIn
                ? [
                    if (status.coupleIncomplete)
                      OutlinedButton(
                        onPressed: () => context.go(AuthRoutes.coupleSetup),
                        child: Text(l10n.coupleSetupTitle),
                      ),
                    OutlinedButton(
                      onPressed: () => context.go(AuthRoutes.changeEmail),
                      child: Text(l10n.changeEmail),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _signOut(context, ref),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.signOut),
                    ),
                  ]
                : [
                    FilledButton(
                      onPressed: () => context.go(AuthRoutes.signIn),
                      child: Text(l10n.signIn),
                    ),
                    OutlinedButton(
                      onPressed: () => context.go(AuthRoutes.signUp),
                      child: Text(l10n.createAccount),
                    ),
                  ],
          ),
          if (status.signedIn) ...[
            const SizedBox(height: 8),
            DeleteAccountButton(onExport: onExport),
          ],
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    if (await controller.hasUnsynced()) {
      if (!context.mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.signOut),
          content: Text(l10n.signOutUnsynced),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.signOut),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    try {
      await controller.signOut();
      router.go(AuthRoutes.welcome);
    } on AppException catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(appErrorMessage(error.code, l10n))),
      );
    }
  }
}
