import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// Imported for the generated part file, which uses the converters and models.
import '../models.dart';
import 'converters.dart';
import 'ids.dart';
import 'tables.dart';

export 'ids.dart';

part 'database.g.dart';

/// Opens the database used by the app on Android, Windows and the web.
///
/// The web build reads `web/sqlite3.wasm` and `web/drift_worker.js` (see
/// `docs/DECISIONS.md`); on native platforms drift keeps the file in the
/// application documents directory and shares it across isolates.
QueryExecutor openLocalDatabase({String name = 'lovely'}) => driftDatabase(
  name: name,
  native: const DriftNativeOptions(shareAcrossIsolates: true),
  web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.js'),
  ),
);

@DriftDatabase(
  tables: [
    Profiles,
    Couples,
    DayPages,
    MemoryEntries,
    EntryBodies,
    MediaAttachments,
    Milestones,
    Perspectives,
    SyncOperations,
    LocalSettings,
    OpenedCapsules,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the platform database; tests use `NativeDatabase.memory()` instead.
  AppDatabase.open() : super(openLocalDatabase());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: _upgrade,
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
    await m.alterTable(TableMigration(memoryEntries));

    await customStatement(
      'INSERT OR IGNORE INTO profiles (id, created_at, updated_at) '
      "VALUES (?, strftime('%s', 'now') * 1000, strftime('%s', 'now') * 1000)",
      [localProfileId],
    );
  }
}
