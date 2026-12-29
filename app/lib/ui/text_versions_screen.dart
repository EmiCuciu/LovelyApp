import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import '../data/app_state.dart';
import '../data/local/database.dart';
import '../data/repositories/text_versions_repository.dart';
import '../data/sync/conflict_resolver.dart';
import 'widgets.dart';

final textVersionsProvider = StreamProvider<List<TextVersionRow>>(
  (ref) => TextVersionsRepository(ref.watch(databaseProvider)).watch(),
);

class TextVersionsScreen extends ConsumerWidget {
  const TextVersionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final versions = ref.watch(textVersionsProvider).value ?? const [];
    final database = ref.read(databaseProvider);

    Future<void> resolve(TextVersionRow copy, ConflictChoice choice) async {
      final notifier = ref.read(appDataProvider.notifier);
      await ConflictResolver(database).resolve(copy, choice);
      await notifier.afterPull(changed: true);
    }

    String heading(TextVersionRow version) =>
        switch (TextVersionKind.values.byName(version.kind)) {
          TextVersionKind.conflict => l10n.conflictHeading,
          TextVersionKind.notice => l10n.restoredNotice,
          TextVersionKind.history => l10n.earlierVersion,
        };

    List<Widget> actions(TextVersionRow version) =>
        switch (TextVersionKind.values.byName(version.kind)) {
          TextVersionKind.conflict => [
            TextButton(
              onPressed: () => resolve(version, ConflictChoice.mine),
              child: Text(l10n.keepMine),
            ),
            TextButton(
              onPressed: () => resolve(version, ConflictChoice.theirs),
              child: Text(l10n.keepTheirs),
            ),
            TextButton(
              onPressed: () => resolve(version, ConflictChoice.both),
              child: Text(l10n.keepBoth),
            ),
          ],
          TextVersionKind.notice => [
            TextButton(
              onPressed: () =>
                  TextVersionsRepository(database).dismiss(version),
              child: Text(l10n.dismiss),
            ),
          ],
          TextVersionKind.history => const [],
        };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/us'),
        ),
        title: Text(l10n.textVersionsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
        children: [
          if (versions.isEmpty)
            EmptyState(l10n.textVersionsEmpty, icon: Icons.history),
          for (final version in versions)
            Padding(
              key: ValueKey(version.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading(version),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (version.title.isNotEmpty) SelectableText(version.title),
                    if (version.body.isNotEmpty) SelectableText(version.body),
                    Wrap(children: actions(version)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
