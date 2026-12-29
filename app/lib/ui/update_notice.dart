import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_update.dart';
import '../data/app_state.dart';
import 'us_cards.dart';

const updateCheckedAtKey = 'lovely_update_checked_at';
const updateLatestKey = 'lovely_update_latest';
const updateMinSupportedKey = 'lovely_update_min_supported';
const updateDismissedKey = 'lovely_update_dismissed';

typedef AvailableUpdate = ({String version, bool required});

final updateConfigProvider = Provider<UpdateConfig?>(
  (ref) => readUpdateConfig(web: kIsWeb),
);

final updateClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final updateLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Looks for a newer release at most once per configured interval and keeps
/// the last answer, so the notice survives restarts and offline launches.
class UpdateNotifier extends Notifier<AvailableUpdate?> {
  var _checking = false;

  @override
  AvailableUpdate? build() => null;

  Future<void> check() async {
    final config = ref.read(updateConfigProvider);
    if (config == null || _checking) return;
    _checking = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final current = AppVersion.tryParse(
        config.releaseVersion.isEmpty
            ? await ref.read(appVersionProvider.future)
            : config.releaseVersion,
      );
      if (current == null) return;
      _show(preferences, current);
      final now = ref.read(clockProvider)();
      final checkedAt = DateTime.tryParse(
        preferences.getString(updateCheckedAtKey) ?? '',
      );
      if (checkedAt != null &&
          now.difference(checkedAt).abs() < config.interval) {
        return;
      }
      await preferences.setString(updateCheckedAtKey, now.toIso8601String());
      final release = await ReleaseFeed(
        ref.read(updateClientProvider),
        config,
      ).latest();
      if (release == null) return;
      await preferences.setString(updateLatestKey, '${release.latest}');
      final minSupported = release.minSupported;
      if (minSupported == null) {
        await preferences.remove(updateMinSupportedKey);
      } else {
        await preferences.setString(updateMinSupportedKey, '$minSupported');
      }
      _show(preferences, current);
    } finally {
      _checking = false;
    }
  }

  Future<void> dismiss() async {
    final update = state;
    if (update == null || update.required) return;
    state = null;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(updateDismissedKey, update.version);
  }

  void _show(SharedPreferences preferences, AppVersion current) {
    final latest = AppVersion.tryParse(preferences.getString(updateLatestKey));
    if (latest == null || !latest.isNewerThan(current)) {
      state = null;
      return;
    }
    final minSupported = AppVersion.tryParse(
      preferences.getString(updateMinSupportedKey),
    );
    final required =
        minSupported != null &&
        minSupported.isNewerThan(current) &&
        !minSupported.isNewerThan(latest);
    final dismissed = preferences.getString(updateDismissedKey) == '$latest';
    state = dismissed && !required
        ? null
        : (version: '$latest', required: required);
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, AvailableUpdate?>(
  UpdateNotifier.new,
);

class UpdateNotice extends ConsumerStatefulWidget {
  const UpdateNotice({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateNotice> createState() => _UpdateNoticeState();
}

class _UpdateNoticeState extends ConsumerState<UpdateNotice>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  void _check() => unawaited(ref.read(updateProvider.notifier).check());

  Future<void> _open() async {
    final url = ref.read(updateConfigProvider)!.pageUrl;
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).updateOpenFailed('$url');
    var opened = false;
    try {
      opened = await ref.read(updateLauncherProvider)(url);
    } on Exception {
      opened = false;
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final update = ref.watch(updateProvider);
    return Column(
      children: [
        if (update != null)
          SafeArea(
            bottom: false,
            child: MaterialBanner(
              content: Semantics(
                liveRegion: true,
                child: Text(
                  update.required
                      ? l10n.updateRequired(update.version)
                      : l10n.updateAvailable(update.version),
                ),
              ),
              actions: [
                TextButton(onPressed: _open, child: Text(l10n.updateDownload)),
                if (!update.required)
                  TextButton(
                    onPressed: () =>
                        ref.read(updateProvider.notifier).dismiss(),
                    child: Text(l10n.dismiss),
                  ),
              ],
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: update != null,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
