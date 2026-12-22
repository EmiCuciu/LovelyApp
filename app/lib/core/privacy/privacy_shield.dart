import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_state.dart';
import 'screen_privacy_gateway.dart';

const _desktopPlatforms = {
  TargetPlatform.windows,
  TargetPlatform.linux,
  TargetPlatform.macOS,
};

const double _shieldBlurSigma = 24;
const double _shieldTintOpacity = 0.6;

/// Whether the window content must be covered: discreet mode is on, the
/// platform is a desktop one and the window is not the focused one.
bool shouldShieldContent({
  required bool discreet,
  required AppLifecycleState lifecycle,
  required TargetPlatform platform,
}) =>
    discreet &&
    _desktopPlatforms.contains(platform) &&
    lifecycle != AppLifecycleState.resumed;

/// Keeps the app switcher and unfocused window from showing private content
/// while discreet mode is on: it toggles the Android secure flag and blurs
/// the content on desktop when the window loses focus.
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
    _applyContentProtection(ref.read(appDataProvider).discreet);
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

  void _applyContentProtection(bool discreet) => unawaited(
    ref.read(screenPrivacyGatewayProvider).setContentProtected(discreet),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(
      appDataProvider.select((data) => data.discreet),
      (_, discreet) => _applyContentProtection(discreet),
    );
    final discreet = ref.watch(appDataProvider.select((data) => data.discreet));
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
