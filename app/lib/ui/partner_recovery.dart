import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/app_error.dart';
import '../core/app_error_messages.dart';
import '../core/auth_redirect.dart';
import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/remote/supabase_couple_repository.dart';
import '../data/repositories/couple_repository.dart';
import '../data/sync/sync_providers.dart';

typedef PartnerSpace = ({
  String coupleId,
  bool hasPartner,
  PartnerReplacement? replacement,
});

final partnerSpaceProvider = FutureProvider.autoDispose<PartnerSpace?>((
  ref,
) async {
  final (userId, couple) = ref.watch(
    authControllerProvider.select((s) => (s.user?.id, s.couple)),
  );
  final auth = ref.watch(authRepositoryProvider);
  if (auth == null ||
      userId == null ||
      (couple != CoupleLink.member && couple != CoupleLink.pending)) {
    return null;
  }
  ref.watch(pullCountProvider);
  final reconnects = ref.watch(connectivityMonitorProvider).changes.listen((
    online,
  ) {
    if (online) ref.invalidateSelf();
  });
  ref.onDispose(reconnects.cancel);
  final coupleId = await auth.activeCoupleId(userId);
  if (coupleId == null) return null;
  final repository = ref.watch(coupleRepositoryProvider);
  final replacement = await repository.replacement(coupleId);
  final now = ref.read(clockProvider)();
  return (
    coupleId: coupleId,
    hasPartner: await repository.partnerName(coupleId) != null,
    replacement: replacement != null && replacement.expiresAt.isAfter(now)
        ? replacement
        : null,
  );
}, retry: (_, _) => null);

String _moment(DateTime value, AppLocalizations l10n) =>
    DateFormat.yMMMd(l10n.localeName).add_Hm().format(value.toLocal());

Future<void> _run(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context);
  try {
    await action();
  } on AppException catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(appErrorMessage(error.code, l10n))),
    );
  }
  container.invalidate(partnerSpaceProvider);
}

class PartnerRecovery extends ConsumerStatefulWidget {
  const PartnerRecovery({super.key});

  @override
  ConsumerState<PartnerRecovery> createState() => _PartnerRecoveryState();
}

class _PartnerRecoveryState extends ConsumerState<PartnerRecovery> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(partnerSpaceProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final space = ref.watch(partnerSpaceProvider).value;
    if (space == null) return const SizedBox.shrink();
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final replacement = space.replacement;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!space.hasPartner)
            OutlinedButton.icon(
              onPressed: _invite,
              icon: const Icon(Icons.person_add_outlined),
              label: Text(l10n.partnerInvite),
            )
          else if (replacement == null)
            TextButton(
              onPressed: () => _request(space.coupleId),
              child: Text(l10n.partnerLost),
            )
          else if (replacement.requestedBy == userId) ...[
            Text(
              l10n.partnerRemovalPending(
                _moment(replacement.readyAt, l10n),
                _moment(replacement.expiresAt, l10n),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _run(
                    context,
                    ref,
                    () => ref
                        .read(coupleRepositoryProvider)
                        .cancelReplacement(space.coupleId),
                  ),
                  child: Text(l10n.partnerRemovalCancel),
                ),
                if (!replacement.readyAt.isAfter(ref.read(clockProvider)()))
                  FilledButton(
                    onPressed: () => _remove(space.coupleId),
                    child: Text(l10n.partnerRemove),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _invite() async {
    final router = GoRouter.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    await _run(context, ref, () async {
      await controller.reopenInvite();
      router.go(AuthRoutes.coupleSetup);
    });
  }

  Future<String?> _askPassword(String body, String action) =>
      showDialog<String>(
        context: context,
        builder: (_) => _PasswordDialog(body: body, action: action),
      );

  Future<void> _request(String coupleId) async {
    final l10n = AppLocalizations.of(context);
    final password = await _askPassword(
      l10n.partnerLostBody,
      l10n.partnerLostStart,
    );
    if (password == null || !mounted) return;
    final controller = ref.read(authControllerProvider.notifier);
    final repository = ref.read(coupleRepositoryProvider);
    await _run(context, ref, () async {
      await controller.reauthenticate(password);
      await repository.requestReplacement(coupleId);
    });
  }

  Future<void> _remove(String coupleId) async {
    final l10n = AppLocalizations.of(context);
    final password = await _askPassword(
      l10n.partnerRemoveBody,
      l10n.partnerRemove,
    );
    if (password == null || !mounted) return;
    final router = GoRouter.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final repository = ref.read(coupleRepositoryProvider);
    await _run(context, ref, () async {
      await controller.reauthenticate(password);
      await repository.confirmReplacement(coupleId);
      await controller.reopenInvite();
      router.go(AuthRoutes.coupleSetup);
    });
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.body, required this.action});

  final String body;
  final String action;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.action),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.body),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('partnerPassword'),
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
          listenable: _password,
          builder: (context, _) => FilledButton(
            key: const ValueKey('confirmPartner'),
            onPressed: _password.text.isEmpty
                ? null
                : () => Navigator.of(context).pop(_password.text),
            child: Text(widget.action),
          ),
        ),
      ],
    );
  }
}

class PartnerRemovalNotice extends ConsumerStatefulWidget {
  const PartnerRemovalNotice({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PartnerRemovalNotice> createState() =>
      _PartnerRemovalNoticeState();
}

class _PartnerRemovalNoticeState extends ConsumerState<PartnerRemovalNotice>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(ref.read(authControllerProvider.notifier).refreshCouple());
    ref.invalidate(partnerSpaceProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final space = ref.watch(partnerSpaceProvider).value;
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final replacement = space?.replacement;
    final warned =
        space != null &&
        replacement != null &&
        replacement.requestedBy != userId;
    return Column(
      children: [
        if (warned)
          SafeArea(
            bottom: false,
            child: MaterialBanner(
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              content: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.partnerRemovalWarning(
                    _moment(replacement.readyAt, l10n),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => _run(
                    context,
                    ref,
                    () => ref
                        .read(coupleRepositoryProvider)
                        .cancelReplacement(space.coupleId),
                  ),
                  child: Text(l10n.partnerRemovalKeep),
                ),
              ],
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: warned,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
