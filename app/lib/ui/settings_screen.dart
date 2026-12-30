import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_env.dart';
import '../core/export.dart';
import '../core/export_content.dart';
import '../core/notification_logic.dart';
import '../core/notifications/notification_coordinator.dart';
import '../core/storage_quota.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/auth/auth_controller.dart';
import '../data/local/ids.dart';
import '../data/media/media_providers.dart';
import '../data/sync/sync_account.dart';
import '../data/sync/sync_providers.dart';
import '../data/models.dart';
import '../data/repositories/storage_usage_repository.dart';
import 'app_lock_setting.dart';
import 'auth/account_card.dart';
import 'partner_recovery.dart';
import 'restore_button.dart';
import 'us_cards.dart';
import 'widgets.dart';

typedef ExportSaver =
    Future<String?> Function(String content, AppData data, ExportRun run);

typedef ExportRun = ({
  void Function(int missing) onMissing,
  void Function(int done, int total) onProgress,
  bool Function() isCancelled,
});

typedef ExportProgress = ({int done, int total});

const lastExportKey = 'lovely_last_export_at';

final lastExportProvider = FutureProvider<DateTime?>((ref) async {
  final preferences = await SharedPreferences.getInstance();
  return DateTime.tryParse(preferences.getString(lastExportKey) ?? '');
});

class ExportNotifier extends Notifier<ExportProgress?> {
  var _cancelled = false;

  @override
  ExportProgress? build() => null;

  void cancel() => _cancelled = true;

  Future<({String path, int missing})?> run() async {
    if (state != null) return null;
    _cancelled = false;
    state = (done: 0, total: 0);
    var missing = 0;
    try {
      final data = ref.read(exportDataProvider);
      final content = buildExportData(
        data,
        exportedBy:
            await SyncAccount(ref.read(databaseProvider)).userId() ??
            localProfileId,
      );
      final path = await ref.read(exportSaverProvider)(content, data, (
        onMissing: (count) => missing = count,
        onProgress: (done, total) => state = (done: done, total: total),
        isCancelled: () => _cancelled,
      ));
      if (path == null) return null;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        lastExportKey,
        ref.read(clockProvider)().toIso8601String(),
      );
      ref.invalidate(lastExportProvider);
      return (path: path, missing: missing);
    } on ExportCancelled {
      return null;
    } finally {
      state = null;
    }
  }
}

final exportProgressProvider =
    NotifierProvider<ExportNotifier, ExportProgress?>(ExportNotifier.new);

final exportSaverProvider = Provider<ExportSaver>(
  (ref) => (content, data, run) async {
    final library = ref.read(mediaLibraryProvider);
    final unattached = await library.unattachedRefs();
    final descriptions = await library.descriptionsOf([
      for (final entry in data.entries) ...entry.photos,
      ...unattached,
    ]);
    return saveExportFile(
      withPhotoDescriptions(content, descriptions),
      data,
      null,
      ExportMedia(
        load: library.exportBytes,
        unattached: unattached,
        onMissing: run.onMissing,
        onProgress: run.onProgress,
        isCancelled: run.isCancelled,
      ),
    );
  },
);

class WifiOnlyUploadsNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() =>
      ref.watch(settingsRepositoryProvider).wifiOnlyUploads();

  Future<void> set(bool value) async {
    state = AsyncData(value);
    await ref
        .read(settingsRepositoryProvider)
        .setWifiOnlyUploads(value, ref.read(appDataProvider).settings);
    await ref.read(syncEngineProvider)?.push();
  }
}

final wifiOnlyUploadsProvider =
    AsyncNotifierProvider<WifiOnlyUploadsNotifier, bool>(
      WifiOnlyUploadsNotifier.new,
    );

final storageUsageProvider = FutureProvider.autoDispose<StorageUsage>(
  (ref) => StorageUsageRepository(ref.watch(databaseProvider)).read(),
);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(appDataProvider);
    final environment = ref.watch(appEnvironmentProvider);
    final exporting = ref.watch(exportProgressProvider);
    final lastExport = ref.watch(lastExportProvider);
    final permission = ref.watch(notificationPermissionProvider);
    final settings = data.notificationSettings;

    Future<void> requestNotifications() async {
      await ref.read(notificationCoordinatorProvider).requestPermissions();
    }

    final currentProfile = ref.watch(currentProfileProvider);
    final partnerProfile = ref.watch(partnerProfileProvider);
    String memberLabel(Profile? profile, String fallback) {
      final name = profile?.displayName.trim() ?? '';
      return name.isEmpty ? fallback : name;
    }

    final members = [
      memberLabel(currentProfile, l10n.you),
      memberLabel(partnerProfile, l10n.partner),
    ].join(', ');

    Future<void> exportArchive() async {
      try {
        final saved = await ref.read(exportProgressProvider.notifier).run();
        if (saved != null && context.mounted) {
          final warning = saved.missing == 0
              ? ''
              : '\n${l10n.exportMissingPhotos(saved.missing)}';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${l10n.exportDone}: ${saved.path}$warning'),
            ),
          );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
        }
      }
    }

    Future<void> confirmReset() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.resetDemo),
          content: Text(l10n.resetConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.resetDemo),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      ref.read(appDataProvider.notifier).reset();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.resetDone)));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.settingsTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.settingsSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          if (ref.watch(authRepositoryProvider) != null) ...[
            AccountCard(onExport: exportArchive),
            const SizedBox(height: 14),
          ],
          const ProfileCard(),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.privacyTitle),
                const SizedBox(height: 10),
                SwitchListTile(
                  value: data.discreet,
                  onChanged: (value) =>
                      ref.read(appDataProvider.notifier).setDiscreet(value),
                  title: Text(l10n.discreet),
                  subtitle: Text(l10n.discreetSubtitle),
                  contentPadding: EdgeInsets.zero,
                ),
                Text(
                  l10n.discreetPreviewHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                const AppLockSetting(),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: ref.watch(wifiOnlyUploadsProvider).value ?? false,
                  onChanged: (value) => unawaited(
                    ref.read(wifiOnlyUploadsProvider.notifier).set(value),
                  ),
                  title: Text(l10n.wifiOnlyUploads),
                  subtitle: Text(l10n.wifiOnlyUploadsHint),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.notificationsTitle),
                const SizedBox(height: 4),
                Text(
                  l10n.notificationsSubtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                for (final category in NotificationCategory.values)
                  SwitchListTile(
                    value: settings.isEnabled(category),
                    onChanged: (value) {
                      ref
                          .read(appDataProvider.notifier)
                          .setNotificationCategory(category, value);
                      if (value && permission.needsAttention) {
                        unawaited(requestNotifications());
                      }
                    },
                    title: Text(_notificationLabel(category, l10n)),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                if (settings.isEnabled(NotificationCategory.onThisDay))
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l10n.onThisDayTime),
                      _HourDropdown(
                        key: const ValueKey('onThisDayHour'),
                        value: settings.onThisDayMinute ~/ 60,
                        onChanged: (hour) => ref
                            .read(appDataProvider.notifier)
                            .setOnThisDayMinute(hour * 60),
                      ),
                    ],
                  ),
                if (settings.isEnabled(NotificationCategory.milestoneUpcoming))
                  DropdownButton<int>(
                    value: settings.milestoneReminderDays,
                    onChanged: (days) {
                      if (days == null) return;
                      ref
                          .read(appDataProvider.notifier)
                          .setMilestoneReminderDays(days);
                    },
                    items: [
                      for (final days in milestoneReminderDayChoices)
                        DropdownMenuItem<int>(
                          value: days,
                          child: Text(l10n.reminderDaysBefore(days)),
                        ),
                    ],
                  ),
                const Divider(height: 12),
                SwitchListTile(
                  value: settings.quietHoursEnabled,
                  onChanged: (value) => ref
                      .read(appDataProvider.notifier)
                      .setQuietHoursEnabled(value),
                  title: Text(l10n.quietHours),
                  subtitle: Text(l10n.quietHoursHint),
                  contentPadding: EdgeInsets.zero,
                ),
                if (settings.quietHoursEnabled) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l10n.quietHoursFrom),
                      _HourDropdown(
                        value: settings.quietHoursStart ~/ 60,
                        onChanged: (hour) => ref
                            .read(appDataProvider.notifier)
                            .setQuietHours(start: hour * 60),
                      ),
                      Text(l10n.quietHoursTo),
                      _HourDropdown(
                        value: settings.quietHoursEnd ~/ 60,
                        onChanged: (hour) => ref
                            .read(appDataProvider.notifier)
                            .setQuietHours(end: hour * 60),
                      ),
                    ],
                  ),
                ],
                if (permission.needsAttention) ...[
                  const SizedBox(height: 10),
                  Text(
                    l10n.notificationPermissionsNeeded,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: requestNotifications,
                    icon: const Icon(Icons.notifications_none),
                    label: Text(l10n.notificationPermissionsAction),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.spaceTitle),
                const SizedBox(height: 12),
                _SettingRow(label: l10n.members, value: members),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ProfileAvatar(profile: currentProfile, radius: 24),
                    ProfileAvatar(
                      key: const ValueKey('partnerAvatar'),
                      profile: partnerProfile,
                      radius: 24,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const CoupleDetailsForm(),
                const SizedBox(height: 14),
                _AnniversaryRow(date: data.anniversaryDate),
                const SizedBox(height: 14),
                Text(
                  l10n.language,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('EN'),
                      selected: data.locale == 'en',
                      onSelected: (_) => ref
                          .read(appDataProvider.notifier)
                          .saveProfile(locale: 'en'),
                    ),
                    ChoiceChip(
                      label: const Text('RO'),
                      selected: data.locale == 'ro',
                      onSelected: (_) => ref
                          .read(appDataProvider.notifier)
                          .saveProfile(locale: 'ro'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.appearance,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.light),
                      selected: data.themeMode == 'light',
                      onSelected: (_) => ref
                          .read(appDataProvider.notifier)
                          .setThemeMode('light'),
                    ),
                    ChoiceChip(
                      label: Text(l10n.dark),
                      selected: data.themeMode == 'dark',
                      onSelected: (_) => ref
                          .read(appDataProvider.notifier)
                          .setThemeMode('dark'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const _AccentPicker(),
                const PartnerRecovery(),
                LeaveSpaceButton(onExport: exportArchive),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  environment.isProduction ? l10n.yourData : l10n.demoData,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: exporting == null ? exportArchive : null,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.exportDemo),
                ),
                if (exporting != null) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: exporting.total == 0
                        ? null
                        : exporting.done / exporting.total,
                  ),
                  Text(l10n.exportProgress(exporting.done, exporting.total)),
                  TextButton(
                    onPressed: ref.read(exportProgressProvider.notifier).cancel,
                    child: Text(l10n.cancel),
                  ),
                ],
                if (lastExport.hasValue)
                  Text(switch (lastExport.value) {
                    final date? => l10n.lastExport(
                      DateFormat.yMMMd(l10n.localeName).add_Hm().format(date),
                    ),
                    null => l10n.neverExported,
                  }),
                const SizedBox(height: 8),
                const RestoreButton(),
                if (!environment.isProduction) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: confirmReset,
                    icon: const Icon(Icons.restart_alt),
                    label: Text(l10n.resetDemo),
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go('/journal'),
                  icon: const Icon(Icons.lock_outline),
                  label: Text(l10n.journalTitle),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go('/trash'),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.trashTitle),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go('/versions'),
                  icon: const Icon(Icons.history),
                  label: Text(l10n.textVersionsTitle),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _StorageCard(),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.aboutTitle),
                const SizedBox(height: 12),
                _SettingRow(
                  label: l10n.aboutEnvironment,
                  value: _environmentLabel(environment, l10n),
                ),
                const AboutDetails(),
                if (environment.mode == AppEnvMode.test) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      avatar: Icon(
                        Icons.science_outlined,
                        size: 16,
                        color: scheme.onError,
                      ),
                      label: Text(l10n.environmentTestWarning),
                      backgroundColor: scheme.error,
                      labelStyle: TextStyle(
                        color: scheme.onError,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Lovely · ${l10n.tagline}',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

String _environmentLabel(AppEnvironment environment, AppLocalizations l10n) =>
    switch (environment.mode) {
      AppEnvMode.test => l10n.environmentTestLabel,
      AppEnvMode.production => l10n.environmentProductionLabel,
      AppEnvMode.missing => l10n.environmentMissingLabel,
    };

String _notificationLabel(
  NotificationCategory category,
  AppLocalizations l10n,
) => switch (category) {
  NotificationCategory.capsuleReady => l10n.notificationCapsuleReady,
  NotificationCategory.perspectivesReady => l10n.notificationPerspectivesReady,
  NotificationCategory.milestoneUpcoming => l10n.notificationMilestoneUpcoming,
  NotificationCategory.onThisDay => l10n.notificationOnThisDay,
  NotificationCategory.syncNeedsAttention =>
    l10n.notificationSyncNeedsAttention,
};

class _AnniversaryRow extends ConsumerWidget {
  final String? date;

  const _AnniversaryRow({required this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = date;

    Future<void> pick() async {
      final initial = current == null
          ? ref.read(todayProvider)
          : parseDay(current);
      final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(initial.year - 100),
        lastDate: DateTime(initial.year + 100, 12, 31),
      );
      if (picked == null) return;
      ref.read(appDataProvider.notifier).setAnniversaryDate(dayKey(picked));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.anniversaryLabel,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: pick,
              icon: const Icon(Icons.favorite_border),
              label: Text(
                current == null
                    ? l10n.anniversaryNotSet
                    : formatLongDay(current, l10n.localeName),
              ),
            ),
            if (current != null)
              TextButton(
                onPressed: () =>
                    ref.read(appDataProvider.notifier).setAnniversaryDate(null),
                child: Text(l10n.anniversaryRemove),
              ),
          ],
        ),
      ],
    );
  }
}

class _StorageCard extends ConsumerWidget {
  const _StorageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final quota = ref.watch(storageQuotaProvider);
    final usage = ref.watch(storageUsageProvider).value;
    if (usage == null) return const SizedBox.shrink();

    String size(int bytes) => l10n.storageMegabytes(
      NumberFormat('#,##0.0', l10n.localeName).format(bytes / 1000000),
    );
    final warning = switch (quota.levelOf(usage.uploadedBytes)) {
      QuotaLevel.ok => null,
      QuotaLevel.nearLimit => l10n.storageNearLimit,
      QuotaLevel.full => l10n.storageFull,
    };

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(l10n.storageTitle),
          const SizedBox(height: 12),
          _SettingRow(
            label: l10n.storageOnDevice,
            value: size(usage.localBytes),
          ),
          const SizedBox(height: 8),
          _SettingRow(
            label: l10n.storageUploaded,
            value: l10n.storageOfLimit(
              size(usage.uploadedBytes),
              size(quota.limitBytes),
            ),
          ),
          if (warning != null) ...[
            const SizedBox(height: 8),
            Text(
              warning,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _HourDropdown extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _HourDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      value: value,
      onChanged: (hour) {
        if (hour != null) onChanged(hour);
      },
      items: [
        for (var hour = 0; hour < 24; hour++)
          DropdownMenuItem<int>(
            value: hour,
            child: Text('${hour.toString().padLeft(2, '0')}:00'),
          ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}

class _AccentPicker extends ConsumerWidget {
  const _AccentPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = ref.watch(accentProvider);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.accentColour, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final accent in AccentColor.values)
              ChoiceChip(
                key: ValueKey('accent-${accent.name}'),
                avatar: CircleAvatar(
                  backgroundColor: dark ? accent.dark : accent.light,
                ),
                showCheckmark: false,
                label: Text(switch (accent) {
                  AccentColor.rose => l10n.accentRose,
                  AccentColor.ocean => l10n.accentOcean,
                  AccentColor.forest => l10n.accentForest,
                  AccentColor.violet => l10n.accentViolet,
                }),
                selected: accent == selected,
                onSelected: (_) =>
                    unawaited(ref.read(accentProvider.notifier).set(accent)),
              ),
          ],
        ),
      ],
    );
  }
}
