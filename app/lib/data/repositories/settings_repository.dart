import 'package:drift/drift.dart';

import '../local/database.dart';
import '../models.dart';

/// Device settings: language, theme, discreet mode and the calendar position.
///
/// They live in one row that is never synced, so a write only touches this
/// device. Everything the old JSON blob stored outside entries and perspectives
/// is kept here, so the upgrade does not drop locale, theme or welcome state.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// The saved settings, or `null` when this device has never saved any.
  Future<AppSettings?> load() async {
    final row = await (_db.select(
      _db.localSettings,
    )..where((t) => t.id.equals(localSettingsId))).getSingleOrNull();
    if (row == null) return null;
    return AppSettings(
      locale: row.locale,
      themeMode: row.themeMode,
      discreet: row.discreet,
      welcomeSeen: row.welcomeSeen,
      viewYear: row.viewYear,
      viewMonth: row.viewMonth,
      selectedDay: row.selectedDay,
    );
  }

  /// Inserts or updates the single settings row.
  Future<void> save(AppSettings settings, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db
        .into(_db.localSettings)
        .insertOnConflictUpdate(
          LocalSettingsCompanion.insert(
            id: localSettingsId,
            updatedAt: stamp,
            locale: Value(settings.locale),
            themeMode: Value(settings.themeMode),
            discreet: Value(settings.discreet),
            welcomeSeen: Value(settings.welcomeSeen),
            viewYear: settings.viewYear,
            viewMonth: settings.viewMonth,
            selectedDay: settings.selectedDay,
          ),
        );
  }
}
