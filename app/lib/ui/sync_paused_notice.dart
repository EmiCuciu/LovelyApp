import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/auth_redirect.dart';
import '../data/auth/auth_controller.dart';

class SyncPausedNotice extends ConsumerWidget {
  const SyncPausedNotice({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final paused = ref.watch(
      authControllerProvider.select(
        (status) => status.signedIn && status.couple == CoupleLink.pending,
      ),
    );
    return Column(
      children: [
        if (paused)
          SafeArea(
            bottom: false,
            child: MaterialBanner(
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              content: Semantics(
                liveRegion: true,
                child: Text(l10n.syncPausedBanner),
              ),
              actions: [
                TextButton(
                  onPressed: () => context.go(AuthRoutes.coupleSetup),
                  child: Text(l10n.syncPausedConfirm),
                ),
              ],
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: paused,
            child: child,
          ),
        ),
      ],
    );
  }
}
