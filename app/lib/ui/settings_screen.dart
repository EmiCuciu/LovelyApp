import 'package:flutter/material.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/app_env.dart';
import '../core/export.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import 'widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final data = ref.watch(appDataProvider);
    final environment = ref.watch(appEnvironmentProvider);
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
        final path = await saveExportFile(data.encode(), data);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('${l10n.exportDone}: $path')));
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
                  subtitle: Text(l10n.photoOnly),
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
                SectionTitle(l10n.spaceTitle),
                const SizedBox(height: 12),
                _SettingRow(label: l10n.members, value: members),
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
                      onSelected: (_) =>
                          ref.read(appDataProvider.notifier).setLocale('en'),
                    ),
                    ChoiceChip(
                      label: const Text('RO'),
                      selected: data.locale == 'ro',
                      onSelected: (_) =>
                          ref.read(appDataProvider.notifier).setLocale('ro'),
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
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(l10n.demoData),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: exportArchive,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.exportDemo),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: confirmReset,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(l10n.resetDemo),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go('/trash'),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.trashTitle),
                ),
              ],
            ),
          ),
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

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
