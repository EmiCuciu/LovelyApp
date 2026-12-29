import 'package:drift/drift.dart';

// Imported for the generated part file, which uses the converters and models.
import '../models.dart';
import 'converters.dart';
import 'ids.dart';
import 'tables.dart';

export 'ids.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Profiles,
    Couples,
    DayPages,
    MemoryEntries,
    EntryBodies,
    MediaAttachments,
    MediaBlobs,
    Milestones,
    Perspectives,
    SyncOperations,
    LocalSettings,
    OpenedCapsules,
    SyncCursors,
    SyncAccounts,
    SyncRevisions,
    TextVersions,
    Comments,
    Reactions,
    DateIdeas,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) => transaction(() async {
      await _upgrade(m, from, to);
      await customStatement('PRAGMA user_version = $to');
    }),
  );

  /// One step per schema version.
  ///
  /// Version 1 stored the author's display name. Version 2 replaces it with the
  /// `author_id` profile id on entries and perspectives. Version 3 adds the
  /// local notification settings. Every bump adds `if (from < N) { ... }` here
  /// together with a new dump produced by
  /// `dart run drift_dev schema dump lib/data/local/database.dart drift_schemas/drift_schema_vN.json`
  /// and a test for that step.
  Future<void> _upgrade(Migrator m, int from, int to) async {
    if (from < 2) {
      await _upgradeToV2(m);
    }
    if (from < 3) {
      await m.addColumn(localSettings, localSettings.notificationSettings);
      await m.addColumn(localSettings, localSettings.notificationTimezone);
    }
    if (from < 4) {
      if (from >= 2) {
        await m.addColumn(memoryEntries, memoryEntries.wasPushed);
      }
      await m.addColumn(syncOperations, syncOperations.nextAttemptAt);
      await m.addColumn(syncOperations, syncOperations.failure);
    }
    if (from < 5) {
      await m.createTable(syncCursors);
      await m.createTable(syncAccounts);
    }
    if (from < 6) {
      await m.createTable(mediaBlobs);
      await m.addColumn(mediaAttachments, mediaAttachments.description);
      await m.addColumn(mediaAttachments, mediaAttachments.byteSize);
      await m.addColumn(localSettings, localSettings.wifiOnlyUploads);
      await customStatement(
        'INSERT INTO sync_operations '
        '(id, entity_type, entity_id, operation, created_at, updated_at) '
        "SELECT 'upload-' || id, 'media_attachment', id, 'upsert', "
        'updated_at, updated_at FROM media_attachments '
        'WHERE storage_path IS NULL AND local_base64 IS NOT NULL '
        'AND entry_id IS NOT NULL',
      );
    }
    if (from < 7) {
      if (from >= 5) {
        await m.addColumn(syncAccounts, syncAccounts.coupleId);
      }
      await m.addColumn(syncOperations, syncOperations.accountId);
      await m.addColumn(syncOperations, syncOperations.coupleId);
    }
    if (from < 8) {
      await m.createTable(syncRevisions);
      await m.createTable(textVersions);
      await delete(syncCursors).go();
      await _markRevisionsUnknown();
    }
    if (from < 9) {
      await m.createTable(comments);
      await m.createTable(reactions);
    }
    if (from < 10) {
      await m.createTable(dateIdeas);
    }
  }

  Future<void> _markRevisionsUnknown() async {
    for (final source in [
      "SELECT 'memory_entry', id, -1 FROM memory_entries",
      "SELECT 'milestone', id, -1 FROM memory_entries",
      "SELECT 'milestone', id, -1 FROM milestones",
      "SELECT 'perspective', id, -1 FROM perspectives",
      'SELECT entity_type, entity_id, -1 FROM sync_operations',
    ]) {
      await customStatement(
        'INSERT OR IGNORE INTO sync_revisions '
        '(entity_type, entity_id, revision) $source',
      );
    }
  }

  Future<void> _upgradeToV2(Migrator m) async {
    // Read the v1 display names before renaming the column, so each legacy
    // author maps to the same profile id on every day regardless of row order.
    final legacyRows = await customSelect(
      'SELECT id, author FROM perspectives ORDER BY author ASC, id ASC',
    ).get();
    final legacyNames = <String>{
      for (final row in legacyRows) row.read<String>('author'),
    }.toList()..sort();
    final authorIds = <String, String>{
      if (legacyNames.isNotEmpty) legacyNames[0]: localProfileId,
      if (legacyNames.length > 1) legacyNames[1]: localPartnerProfileId,
    };

    // The v1 perspectives table only has `author`. Rename it first so the
    // table migration below copies profile ids instead of display names.
    await m.renameColumn(perspectives, 'author', perspectives.authorId);

    for (final row in legacyRows) {
      final mapped = authorIds[row.read<String>('author')];
      // Extra legacy authors stay as-is; their old names are unique per day.
      if (mapped == null) continue;
      await customStatement(
        'UPDATE perspectives SET author_id = ? WHERE id = ?',
        [mapped, row.read<String>('id')],
      );
    }
    await customStatement(
      "UPDATE perspectives SET body_key = CASE body_key "
      "WHEN 'alexNote' THEN 'demoPerspectiveNote' "
      "WHEN 'miaNote' THEN 'demoPerspectiveReply' ELSE body_key END "
      "WHERE body_key IN ('alexNote', 'miaNote')",
    );
    await m.alterTable(TableMigration(perspectives));

    // v1 entries only had a nullable `author_id`; the local profile owns all
    // local demo content until sign-in.
    await customStatement(
      'UPDATE memory_entries SET author_id = ? WHERE author_id IS NULL',
      [localProfileId],
    );
    await m.alterTable(
      TableMigration(memoryEntries, newColumns: [memoryEntries.wasPushed]),
    );

    await customStatement(
      'INSERT OR IGNORE INTO profiles (id, created_at, updated_at) '
      "VALUES (?, strftime('%s', 'now') * 1000, strftime('%s', 'now') * 1000)",
      [localProfileId],
    );
  }
}
