import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/privacy/app_lock.dart';
import '../core/privacy/device_auth_gateway.dart';
import 'app_lock_gate.dart';

class AppLockSetting extends ConsumerWidget {
  const AppLockSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(deviceAuthGatewayProvider).isSupportedPlatform) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final timeout = ref.watch(appLockProvider.select((lock) => lock.timeout));

    Future<void> change(AppLockTimeout? next) async {
      if (next == timeout) return;
      final messenger = ScaffoldMessenger.of(context);
      final result = await ref
          .read(appLockProvider.notifier)
          .change(next, deviceAuthPrompt(l10n, l10n.appLockChangeReason));
      if (result == DeviceAuthResult.unavailable && next != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.appLockUnavailable)),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.appLockTitle, style: theme.textTheme.titleSmall),
        Text(l10n.appLockHint, style: theme.textTheme.bodySmall),
        Semantics(
          label: l10n.appLockTitle,
          child: DropdownButton<AppLockTimeout?>(
            key: const ValueKey('appLockTimeout'),
            isExpanded: true,
            value: timeout,
            onChanged: (next) => unawaited(change(next)),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.appLockOff)),
              for (final option in AppLockTimeout.values)
                DropdownMenuItem(
                  value: option,
                  child: Text(_timeoutLabel(option, l10n)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

String _timeoutLabel(AppLockTimeout timeout, AppLocalizations l10n) =>
    timeout == AppLockTimeout.immediately
    ? l10n.appLockImmediately
    : l10n.appLockAfterMinutes(timeout.duration.inMinutes);
