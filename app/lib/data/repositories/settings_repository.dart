import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/notification_logic.dart';
import '../local/database.dart';
import '../models.dart';

/// Device settings: language, theme, discreet mode, the calendar position and
/// notification preferences.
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
      notifications: _decode(row.notificationSettings),
      notificationTimezone: row.notificationTimezone,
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
            notificationSettings: Value(
              jsonEncode(settings.notifications.toJson()),
            ),
            notificationTimezone: Value(settings.notificationTimezone),
          ),
        );
  }

  Future<bool> wifiOnlyUploads() async {
    final row = await (_db.select(
      _db.localSettings,
    )..where((t) => t.id.equals(localSettingsId))).getSingleOrNull();
    return row?.wifiOnlyUploads ?? false;
  }

  Future<void> setWifiOnlyUploads(bool value, AppSettings current) =>
      _db.transaction(() async {
        await save(current);
        await (_db.update(_db.localSettings)
              ..where((t) => t.id.equals(localSettingsId)))
            .write(LocalSettingsCompanion(wifiOnlyUploads: Value(value)));
      });

  NotificationSettings _decode(String raw) {
    try {
      return NotificationSettings.fromJson(jsonDecode(raw));
    } catch (_) {
      return const NotificationSettings();
    }
  }
}
