import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

// Imported for the generated part file, which uses the converters and models.
import '../models.dart';
import 'converters.dart';
import 'tables.dart';

part 'database.g.dart';

/// The single local couple space until authentication exists (issue #5).
///
/// The sync layer replaces it with the authenticated couple id, so it only has
/// to be a stable UUID while the app is offline.
const localCoupleId = '00000000-0000-4000-8000-000000000001';

/// The single [LocalSettings] row.
const localSettingsId = 'local';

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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: _upgrade,
  );

  /// One step per schema version.
  ///
  /// Version 2 adds the local notification settings (issue #29). Every later
  /// bump adds `if (from < N) { ... }` here together with a new dump produced
  /// by
  /// `dart run drift_dev schema dump lib/data/local/database.dart drift_schemas/drift_schema_vN.json`
  /// and a test for that step.
  Future<void> _upgrade(Migrator m, int from, int to) async {
    if (from < 2) {
      await m.addColumn(localSettings, localSettings.notificationSettings);
      await m.addColumn(localSettings, localSettings.notificationTimezone);
    }
  }
}
