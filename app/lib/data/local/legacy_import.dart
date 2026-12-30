import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'bootstrap.dart';
import 'database.dart';

/// Key of the single JSON blob the SharedPreferences store used.
const storageKey = 'lovely_app_state_v1';

/// One-time copy of the JSON blob into Drift, followed by removing the key.
///
/// No-op when the key is absent or the database already holds data, so it is
/// safe to run on every start and a leftover key can never overwrite newer
/// edits. The rows are written in one transaction and the key is only removed
/// after that transaction committed; if removing the key fails it is logged.
/// A blob that cannot be parsed is left in place so no data is lost while it
/// is investigated.
Future<bool> importLegacyState(AppDatabase db, SharedPreferences prefs) async {
  final raw = prefs.getString(storageKey);
  if (raw == null) return false;
  if (await loadAppData(db) != null) {
    debugPrint(
      'Lovely: database already has data; leaving "$storageKey" untouched.',
    );
    return false;
  }
  final data = _parse(raw);
  if (data == null) {
    debugPrint('Lovely: legacy state under "$storageKey" could not be read.');
    return false;
  }
  await replaceAll(db, data);
  final removed = await prefs.remove(storageKey);
  if (!removed) {
    debugPrint(
      'Lovely: legacy state imported, but "$storageKey" could not be removed.',
    );
  }
  return true;
}

/// Runs the legacy import, then loads the database, writing [firstStart] on a
/// fresh install.
Future<AppData> openAppData(
  AppDatabase db,
  SharedPreferences prefs,
  AppData firstStart,
) async {
  await importLegacyState(db, prefs);
  return ensureAppData(db, firstStart);
}

AppData? _parse(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return AppData.fromJson(Map<String, dynamic>.from(decoded));
  } catch (_) {
    return null;
  }
}
