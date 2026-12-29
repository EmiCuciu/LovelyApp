import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/pick_zip.dart';
import '../core/restore_archive.dart';
import '../data/app_state.dart';
import '../data/repositories/restore_repository.dart';
import '../data/sync/sync_account.dart';
import '../data/sync/sync_providers.dart';

typedef RestorePicker = Future<PickedZip?> Function(RestoreLimits limits);

typedef RestoreRunner =
    Future<RestoreSummary> Function(
      RestoreArchive archive, {
      required bool mine,
    });

final restoreLimitsProvider = Provider<RestoreLimits>(
  (ref) => const RestoreLimits(),
);

final restorePickerProvider = Provider<RestorePicker>((ref) => pickZip);

final restoreRunnerProvider = Provider<RestoreRunner>(
  (ref) => (archive, {required mine}) async {
    final database = ref.read(databaseProvider);
    final remote = ref.read(syncRemoteProvider);
    final live =
        remote != null &&
        (await SyncAccount(database).userId() != null ||
            await remote.session() != null);
    if (live && !await ref.read(syncEngineProvider)!.confirmPull()) {
      throw const RestoreException(RestoreFailure.notSynced);
    }
    final notifier = ref.read(appDataProvider.notifier);
    await notifier.pendingWrites;
    final summary = await RestoreRepository(
      database,
    ).restore(archive, mine: mine, live: live, now: ref.read(clockProvider)());
    await notifier.reload();
    return summary;
  },
);

class RestoreButton extends ConsumerStatefulWidget {
  const RestoreButton({super.key});

  @override
  ConsumerState<RestoreButton> createState() => _RestoreButtonState();
}

class _RestoreButtonState extends ConsumerState<RestoreButton> {
  var _busy = false;

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    String? message;
    PickedZip? picked;
    try {
      final limits = container.read(restoreLimitsProvider);
      picked = await container.read(restorePickerProvider)(limits);
      if (picked == null) return;
      final archive = RestoreArchive.parse(picked.input, limits: limits);
      if (!mounted) return;
      final mine = await _askWhose(l10n);
      if (mine == null) return;
      final summary = await container.read(restoreRunnerProvider)(
        archive,
        mine: mine,
      );
      message = l10n.restoreDone(
        summary.added,
        summary.skipped,
        summary.missingPhotos,
      );
    } on RestoreException catch (error) {
      message = switch (error.failure) {
        RestoreFailure.invalid => l10n.restoreInvalid,
        RestoreFailure.tooLarge => l10n.restoreTooLarge,
        RestoreFailure.newerVersion => l10n.restoreNewer,
        RestoreFailure.notSynced => l10n.restoreNotSynced,
      };
    } catch (error) {
      debugPrint('Lovely: restore failed: ${error.runtimeType}');
      message = l10n.restoreFailed;
    } finally {
      await picked?.close();
      if (mounted) setState(() => _busy = false);
      if (message != null && messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<bool?> _askWhose(AppLocalizations l10n) => showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.restoreTitle),
      content: Text(l10n.restoreBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.restoreOther),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.restoreMine),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _restore,
    icon: const Icon(Icons.upload_outlined),
    label: Text(AppLocalizations.of(context).restoreImport),
  );
}
