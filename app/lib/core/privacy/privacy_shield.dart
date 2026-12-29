import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_state.dart';
import 'app_lock.dart';
import 'screen_privacy_gateway.dart';

const _desktopPlatforms = {
  TargetPlatform.windows,
  TargetPlatform.linux,
  TargetPlatform.macOS,
};

const double _shieldBlurSigma = 24;
const double _shieldTintOpacity = 0.6;

bool shouldShieldContent({
  required bool discreet,
  required AppLifecycleState lifecycle,
  required TargetPlatform platform,
}) =>
    discreet &&
    _desktopPlatforms.contains(platform) &&
    lifecycle != AppLifecycleState.resumed;

class PrivacyShield extends ConsumerStatefulWidget {
  const PrivacyShield({super.key, required this.child, this.platform});

  final Widget child;
  final TargetPlatform? platform;

  @override
  ConsumerState<PrivacyShield> createState() => _PrivacyShieldState();
}

class _PrivacyShieldState extends ConsumerState<PrivacyShield>
    with WidgetsBindingObserver {
  late AppLifecycleState _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _applyContentProtection(
      ref.read(appDataProvider).discreet || ref.read(appLockProvider).enabled,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _lifecycle = state);
  }

  void _applyContentProtection(bool protected) => unawaited(
    ref.read(screenPrivacyGatewayProvider).setContentProtected(protected),
  );

  @override
  Widget build(BuildContext context) {
    final discreet = ref.watch(appDataProvider.select((data) => data.discreet));
    final lockEnabled = ref.watch(
      appLockProvider.select((lock) => lock.enabled),
    );
    ref.listen(
      appDataProvider.select((data) => data.discreet),
      (_, next) => _applyContentProtection(next || lockEnabled),
    );
    ref.listen(
      appLockProvider.select((lock) => lock.enabled),
      (_, next) => _applyContentProtection(next || discreet),
    );
    final shielded = shouldShieldContent(
      discreet: discreet,
      lifecycle: _lifecycle,
      platform: widget.platform ?? defaultTargetPlatform,
    );
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (shielded)
          Positioned.fill(
            child: ClipRect(
              child: BackdropFilter(
                key: const ValueKey('privacy-shield'),
                filter: ImageFilter.blur(
                  sigmaX: _shieldBlurSigma,
                  sigmaY: _shieldBlurSigma,
                ),
                child: ColoredBox(
                  color: Theme.of(
                    context,
                  ).colorScheme.surface.withValues(alpha: _shieldTintOpacity),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
