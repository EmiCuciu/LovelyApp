import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../core/picked_file.dart';
import '../core/restore_archive.dart';
import '../data/app_state.dart';
import '../data/repositories/restore_repository.dart';
import '../data/sync/sync_providers.dart';

typedef RestorePicker = Future<Uint8List?> Function(RestoreLimits limits);

final restoreLimitsProvider = Provider<RestoreLimits>(
  (ref) => const RestoreLimits(),
);

final restorePickerProvider = Provider<RestorePicker>(
  (ref) => (limits) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'ZIP',
          extensions: ['zip'],
          mimeTypes: ['application/zip'],
        ),
      ],
    );
    if (file == null) return null;
    try {
      if (await file.length() > limits.maxArchiveBytes) {
        throw const RestoreException(RestoreFailure.tooLarge);
      }
      return await file.readAsBytes();
    } finally {
      await discardPickedCopy(file.path);
    }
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
    try {
      final limits = container.read(restoreLimitsProvider);
      final bytes = await container.read(restorePickerProvider)(limits);
      if (bytes == null) return;
      final archive = RestoreArchive.parse(bytes, limits: limits);
      if (!mounted) return;
      final mine = await _askWhose(l10n);
      if (mine == null) return;
      await container.read(syncEngineProvider)?.pull();
      final notifier = container.read(appDataProvider.notifier);
      await notifier.pendingWrites;
      final summary = await RestoreRepository(container.read(databaseProvider))
          .restore(
            archive,
            currentUserId: container.read(currentUserIdProvider),
            mine: mine,
            now: container.read(clockProvider)(),
          );
      await notifier.reload();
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
      };
    } catch (error) {
      debugPrint('Lovely: restore failed: ${error.runtimeType}');
      message = l10n.restoreFailed;
    } finally {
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
