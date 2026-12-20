import 'package:drift/drift.dart';

import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/settings_repository.dart';
import 'database.dart';

/// Reads the whole app state from the database.
///
/// Returns `null` when the database has no rows at all, which is what tells a
/// first start apart from a device that only changed its theme.
Future<AppData?> loadAppData(AppDatabase db) async {
  final entries = EntriesRepository(db);
  final settings = await SettingsRepository(db).load();
  final all = await entries.all();
  final perspectives = await entries.perspectives();
  final opened = await entries.openedCapsules();
  if (settings == null &&
      all.isEmpty &&
      perspectives.isEmpty &&
      opened.isEmpty) {
    return null;
  }
  final data = AppData(
    entries: all,
    perspectives: perspectives,
    openedCapsules: opened,
  );
  return settings == null ? data : data.withSettings(settings);
}

/// Loads the stored state, or writes and returns [AppData.seed] on an empty
/// database.
Future<AppData> ensureAppData(AppDatabase db) async {
  final loaded = await loadAppData(db);
  if (loaded != null) return loaded;
  final seed = AppData.seed();
  await replaceAll(db, seed);
  return seed;
}

/// Replaces every entry, perspective, opened capsule and setting with [data].
///
/// Used by the legacy import, the demo seed and the settings reset. The rows
/// are written through the repositories inside one transaction, so each row
/// gets its revision and sync operation like any other local edit.
Future<void> replaceAll(AppDatabase db, AppData data, {DateTime? now}) async {
  final stamp = (now ?? DateTime.now()).toUtc();
  final entries = EntriesRepository(db);
  final settings = SettingsRepository(db);

  await db.transaction(() async {
    await db.delete(db.mediaAttachments).go();
    await db.delete(db.entryBodies).go();
    await db.delete(db.milestones).go();
    await db.delete(db.memoryEntries).go();
    await db.delete(db.perspectives).go();
    await db.delete(db.openedCapsules).go();
    await db.delete(db.syncOperations).go();
    await db.delete(db.dayPages).go();

    await _ensureLocalCouple(db, stamp);
    for (final entry in data.entries) {
      await entries.save(entry, now: stamp);
    }
    for (final perspective in data.perspectives) {
      await entries.savePerspective(perspective, now: stamp);
    }
    for (final id in data.openedCapsules) {
      await entries.markCapsuleOpened(id, now: stamp);
    }
    await settings.save(data.settings, now: stamp);
  });
}

Future<void> _ensureLocalCouple(AppDatabase db, DateTime stamp) async {
  final existing = await (db.select(
    db.couples,
  )..where((t) => t.id.equals(localCoupleId))).getSingleOrNull();
  if (existing != null) return;
  await db
      .into(db.couples)
      .insert(
        CouplesCompanion.insert(
          id: localCoupleId,
          createdAt: stamp,
          updatedAt: stamp,
          name: const Value('Varvara & Emi'),
        ),
      );
}
