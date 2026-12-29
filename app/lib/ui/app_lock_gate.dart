import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/privacy/app_lock.dart';
import '../core/privacy/device_auth_gateway.dart';

DeviceAuthPrompt deviceAuthPrompt(AppLocalizations l10n, String reason) => (
  reason: reason,
  title: l10n.appLockPromptTitle,
  hint: l10n.appLockPromptHint,
  cancel: l10n.cancel,
);

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child, this.platform});

  final Widget child;
  final TargetPlatform? platform;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  FocusNode? _focusBeforeLock;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _promptIfPending());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockProvider.notifier);
    switch (state) {
      case AppLifecycleState.resumed:
        lock.comeBack();
        _promptIfPending();
      case AppLifecycleState.inactive:
        if ((widget.platform ?? defaultTargetPlatform) !=
            TargetPlatform.android) {
          lock.leave(focusOnly: true);
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        lock.leave();
    }
  }

  @override
  Future<bool> didPopRoute() async => ref.read(appLockProvider).locked;

  void _promptIfPending() {
    if (!mounted) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    if (ref.read(appLockProvider.notifier).takePendingPrompt()) {
      unawaited(_unlock(context, ref));
    }
  }

  void _restoreFocus() {
    final node = _focusBeforeLock;
    _focusBeforeLock = null;
    if (mounted && node?.context != null) node!.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appLockProvider.select((lock) => lock.locked));
    ref.listen(appLockProvider.select((lock) => lock.locked), (_, next) {
      if (next) {
        _focusBeforeLock = FocusManager.instance.primaryFocus;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _restoreFocus());
      }
    });
    _revealed = _revealed || !locked;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ExcludeFocus(
          excluding: locked,
          child: Offstage(
            offstage: locked,
            child: _revealed ? widget.child : const SizedBox.shrink(),
          ),
        ),
        if (locked) const Positioned.fill(child: AppLockScreen()),
      ],
    );
  }
}

Future<void> _unlock(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  return ref
      .read(appLockProvider.notifier)
      .unlock(deviceAuthPrompt(l10n, l10n.appLockUnlockReason));
}

Future<void> _turnOff(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  return ref
      .read(appLockProvider.notifier)
      .turnOffUnverifiable(deviceAuthPrompt(l10n, l10n.appLockChangeReason));
}

class AppLockScreen extends ConsumerWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cannotVerify = ref.watch(
      appLockProvider.select((lock) => lock.cannotVerify),
    );
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.appLockLockedTitle,
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    cannotVerify
                        ? l10n.appLockCannotVerify
                        : l10n.appLockLockedBody,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  autofocus: true,
                  onPressed: () => unawaited(
                    cannotVerify
                        ? _turnOff(context, ref)
                        : _unlock(context, ref),
                  ),
                  child: Text(
                    cannotVerify
                        ? l10n.appLockContinueWithout
                        : l10n.appLockUnlock,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
