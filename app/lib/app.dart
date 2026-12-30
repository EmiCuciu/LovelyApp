import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/home_widget.dart';
import 'core/notifications/notification_coordinator.dart';
import 'core/privacy/privacy_shield.dart';
import 'core/push_notifications.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/media/media_providers.dart';
import 'data/models.dart';
import 'data/sync/sync_providers.dart';
import 'ui/app_lock_gate.dart';
import 'ui/update_notice.dart';

class LovelyApp extends ConsumerStatefulWidget {
  const LovelyApp({super.key});

  @override
  ConsumerState<LovelyApp> createState() => _LovelyAppState();
}

class _LovelyAppState extends ConsumerState<LovelyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ref.read(notificationCoordinatorProvider).start());
    unawaited(ref.read(syncEngineProvider)?.start());
    _publishHomeWidget();
    _followPushState();
  }

  void _followPushState() {
    if (!ref.read(pushGatewayProvider).isSupportedPlatform) return;
    ref.listenManual(
      pushStateProvider,
      (_, _) => _applyPushState(),
      fireImmediately: true,
    );
  }

  void _applyPushState() => unawaited(
    ref.read(pushRegistrationProvider).apply(ref.read(pushStateProvider)),
  );

  void _publishHomeWidget() {
    final gateway = ref.read(homeWidgetGatewayProvider);
    if (!gateway.isSupportedPlatform) return;
    ref.listenManual(
      homeWidgetSnapshotProvider,
      (_, snapshot) => unawaited(gateway.publish(snapshot)),
      fireImmediately: true,
    );
    ref.listenManual(homeWidgetPhotosProvider, (_, snapshot) {
      if (snapshot == null) return;
      unawaited(
        publishHomeWidgetPhotos(
          snapshot,
          gateway: gateway,
          load: (id) =>
              ref.read(mediaLibraryProvider).bytes(id, MediaVariant.display),
          isCurrent: () =>
              mounted && ref.read(homeWidgetPhotosProvider) == snapshot,
        ),
      );
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(todayProvider.notifier).refresh();
      ref.invalidate(coupleTodayProvider);
      unawaited(ref.read(notificationCoordinatorProvider).onResume());
      unawaited(ref.read(syncEngineProvider)?.resume());
      if (ref.read(pushGatewayProvider).isSupportedPlatform) _applyPushState();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);
    final accent = ref.watch(accentProvider);

    return MaterialApp.router(
      title: 'Lovely',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) => PrivacyShield(
        child: AppLockGate(
          child: UpdateNotice(child: child ?? const SizedBox.shrink()),
        ),
      ),
      theme: AppTheme.light(accent),
      darkTheme: AppTheme.dark(accent),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
