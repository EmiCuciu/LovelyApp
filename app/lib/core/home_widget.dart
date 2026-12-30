import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../ui/widgets.dart';
import 'date_logic.dart';
import 'memory_access.dart';
import 'notification_logic.dart';
import 'privacy/app_lock.dart';

const homeWidgetHorizonDays = 60;
const homeWidgetPhotoCount = 12;

const _appLinkScheme = 'com.lovely.lovelyapp';
const _dayLinkHost = 'day';

typedef HomeWidgetPhoto = ({String day, Uint8List bytes});

/// The calendar day a tap on the photo widget asks to open.
String? homeWidgetDay(Uri uri) {
  if (uri.scheme != _appLinkScheme || uri.host != _dayLinkHost) return null;
  final day = uri.pathSegments.singleOrNull;
  return day != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)
      ? day
      : null;
}

/// Which photos the photo widget may keep, as JSON.
///
/// One photo from each of a few days, picked anew every [today]. Only shared,
/// revealed entries of the current couple count, and a [hidden] snapshot names
/// no photo at all.
String buildHomeWidgetPhotos(
  AppData data, {
  required DateTime today,
  required bool hidden,
  required String currentUserId,
  required AppLocalizations l10n,
}) {
  final former = {
    for (final profile in data.profiles)
      if (profile.former) profile.id,
  };
  final byDay = <String, List<String>>{};
  for (final entry in hidden ? const <MemoryEntry>[] : data.entries) {
    if (entry.isDeleted ||
        entry.visibility != Visibility.shared ||
        !entry.capsuleVisibleToPartner ||
        former.contains(entry.authorId) ||
        entryAccess(
              entry,
              currentUserId: currentUserId,
              openedCapsuleIds: data.openedCapsules,
              today: today,
            ) !=
            MemoryAccess.readable) {
      continue;
    }
    for (final id in entry.photos.map(mediaIdOf).nonNulls) {
      byDay.putIfAbsent(entry.day, () => []).add(id);
    }
  }
  final random = Random(today.year * 10000 + today.month * 100 + today.day);
  final days = byDay.keys.toList()
    ..sort()
    ..shuffle(random);
  return jsonEncode({
    'locale': l10n.localeName,
    'placeholder': hidden ? l10n.homeWidgetHidden : l10n.homeWidgetNoPhotos,
    'photos': [
      for (final day in days.take(homeWidgetPhotoCount))
        [day, byDay[day]![random.nextInt(byDay[day]!.length)]],
    ],
  });
}

/// Replaces the widget's photo copies with the ones [snapshot] names.
///
/// The old copies are removed first, so a photo that may no longer be shown
/// never waits for the new ones to load.
Future<void> publishHomeWidgetPhotos(
  String snapshot, {
  required HomeWidgetGateway gateway,
  required Future<Uint8List?> Function(String mediaId) load,
  required bool Function() isCurrent,
}) async {
  final json = jsonDecode(snapshot) as Map<String, dynamic>;
  Future<void> send(List<HomeWidgetPhoto> photos) => gateway.publishPhotos(
    locale: json['locale'] as String,
    placeholder: json['placeholder'] as String,
    photos: photos,
  );
  await send(const []);
  final photos = <HomeWidgetPhoto>[];
  for (final [day as String, id as String] in json['photos'] as List<dynamic>) {
    try {
      final bytes = await load(id);
      if (bytes != null) photos.add((day: day, bytes: bytes));
    } catch (error) {
      debugPrint('Lovely: widget photo not loaded: ${error.runtimeType}');
    }
  }
  if (photos.isNotEmpty && isCurrent()) await send(photos);
}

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

  Future<void> publishPhotos({
    required String locale,
    required String placeholder,
    required List<HomeWidgetPhoto> photos,
  });
}

/// [HomeWidgetGateway] that hands the snapshot to the Android host, which
/// stores it and redraws the placed widgets.
class PlatformHomeWidgetGateway implements HomeWidgetGateway {
  PlatformHomeWidgetGateway({MethodChannel? channel, bool? isAndroid})
    : _channel = channel ?? const MethodChannel(channelName),
      isSupportedPlatform = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  static const channelName = 'com.lovely.lovely_app/home_widget';
  static const publishMethod = 'publish';
  static const publishPhotosMethod = 'publishPhotos';

  final MethodChannel _channel;

  @override
  final bool isSupportedPlatform;

  @override
  Future<void> publish(String snapshot) => _invoke(publishMethod, snapshot);

  @override
  Future<void> publishPhotos({
    required String locale,
    required String placeholder,
    required List<HomeWidgetPhoto> photos,
  }) => _invoke(publishPhotosMethod, {
    'locale': locale,
    'placeholder': placeholder,
    'photos': [
      for (final photo in photos) {'day': photo.day, 'bytes': photo.bytes},
    ],
  });

  Future<void> _invoke(String method, Object arguments) async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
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

/// Null while the account's couple is still being looked up, so the stored
/// copies are left alone until it is known.
final homeWidgetPhotosProvider = Provider<String?>((ref) {
  final account = ref.watch(authControllerProvider);
  final accounts = ref.watch(authRepositoryProvider) != null;
  if (account.signedIn && account.couple == CoupleLink.unknown) return null;
  final data = ref.watch(appDataProvider);
  return buildHomeWidgetPhotos(
    data,
    today: ref.watch(coupleTodayProvider),
    hidden:
        data.discreet ||
        ref.watch(appLockProvider.select((lock) => lock.enabled)) ||
        (accounts &&
            !(account.signedIn && account.couple == CoupleLink.member)),
    currentUserId: ref.watch(currentUserIdProvider),
    l10n: notificationsLocalizations(data.locale),
  );
});
