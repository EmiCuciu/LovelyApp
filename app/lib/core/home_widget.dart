import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../ui/widgets.dart';
import 'date_logic.dart';
import 'memory_access.dart';
import 'notification_logic.dart';
import 'privacy/app_lock.dart';

const homeWidgetHorizonDays = 60;

/// What the Android widget may show, as JSON.
///
/// It holds one headline and caption for each of the coming days, so the widget
/// stays right while the app is closed. No text typed by either partner is ever
/// included, and a [hidden] snapshot holds no dates at all.
String buildHomeWidgetSnapshot(
  AppData data, {
  required DateTime today,
  required bool hidden,
  required String currentUserId,
  required AppLocalizations l10n,
}) {
  final days = <String, List<String>>{};
  if (!hidden) {
    for (var offset = 0; offset < homeWidgetHorizonDays; offset++) {
      final day = DateTime(today.year, today.month, today.day + offset);
      days[dateOnlyText(day)] = _countdown(data, day, currentUserId, l10n);
    }
  }
  return jsonEncode({
    'timezone': coupleLocation(data.coupleTimezone)?.name,
    'fallback': [
      l10n.appTitle,
      hidden ? l10n.homeWidgetHidden : l10n.homeWidgetOpen,
    ],
    'days': days,
  });
}

List<String> _countdown(
  AppData data,
  DateTime day,
  String currentUserId,
  AppLocalizations l10n,
) {
  final shared = data.entries.where(
    (entry) =>
        !entry.isDeleted &&
        entry.kind == EntryKind.milestone &&
        entry.visibility == Visibility.shared &&
        entryAccess(
              entry,
              currentUserId: currentUserId,
              openedCapsuleIds: data.openedCapsules,
              today: day,
            ) ==
            MemoryAccess.readable,
  );
  final upcoming = [
    for (final entry in data.withAnniversary(shared))
      if (daysUntilNext(entry, day) >= 0)
        (entry: entry, days: daysUntilNext(entry, day)),
  ]..sort((a, b) => a.days.compareTo(b.days));
  if (upcoming.isEmpty) return [l10n.appTitle, l10n.homeWidgetNoDates];
  final next = upcoming.first;
  return [
    next.days == 0 ? l10n.today : l10n.countdownDays(next.days),
    next.entry.titleKey == null
        ? l10n.homeWidgetSpecialDate
        : localizedTitle(next.entry.title, next.entry.titleKey, l10n),
  ];
}

/// Platform boundary for the Android home-screen widget.
abstract class HomeWidgetGateway {
  bool get isSupportedPlatform;

  Future<void> publish(String snapshot);
}

/// [HomeWidgetGateway] that hands the snapshot to the Android host, which
/// stores it and redraws the placed widgets.
class PlatformHomeWidgetGateway implements HomeWidgetGateway {
  PlatformHomeWidgetGateway({MethodChannel? channel, bool? isAndroid})
    : _channel = channel ?? const MethodChannel(channelName),
      isSupportedPlatform = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  static const channelName = 'com.lovely.lovely_app/home_widget';
  static const publishMethod = 'publish';

  final MethodChannel _channel;

  @override
  final bool isSupportedPlatform;

  @override
  Future<void> publish(String snapshot) async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>(publishMethod, snapshot);
    } on PlatformException catch (error) {
      debugPrint('Lovely: could not update the widget: ${error.code}');
    } on MissingPluginException catch (error) {
      debugPrint('Lovely: widget channel is missing: $error');
    }
  }
}

final homeWidgetGatewayProvider = Provider<HomeWidgetGateway>(
  (ref) => PlatformHomeWidgetGateway(),
);

final homeWidgetSnapshotProvider = Provider<String>((ref) {
  final data = ref.watch(appDataProvider);
  return buildHomeWidgetSnapshot(
    data,
    today: ref.watch(coupleTodayProvider),
    hidden:
        data.discreet ||
        ref.watch(appLockProvider.select((lock) => lock.enabled)),
    currentUserId: ref.watch(currentUserIdProvider),
    l10n: notificationsLocalizations(data.locale),
  );
});
