import 'package:drift/drift.dart';

import '../local/database.dart';
import '../models.dart';
import 'entries_repository.dart';

/// Milestones, read through the `milestones` projection.
///
/// The app keeps a milestone inside a [MemoryEntries] row as
/// `EntryKind.milestone`; [EntriesRepository] mirrors that row into the
/// `milestones` table in the same transaction. This repository reads the
/// projection and returns the full app model, so milestone screens and the
/// sync engine agree on which rows exist.
class MilestonesRepository {
  MilestonesRepository(this._db, {EntriesRepository? entries})
    : _entries = entries ?? EntriesRepository(_db);

  final AppDatabase _db;
  final EntriesRepository _entries;

  /// Every milestone, oldest first, including trashed ones.
  Future<List<MemoryEntry>> all() async {
    final rows = await (_db.select(
      _db.milestones,
    )..orderBy([(t) => OrderingTerm.asc(t.localDate)])).get();
    final entries = await _entries.byIds(rows.map((row) => row.id));
    final byId = {for (final entry in entries) entry.id: entry};
    return [for (final row in rows) ?byId[row.id]];
  }

  /// Saves a milestone through the entries repository, which also refreshes the
  /// projection row.
  Future<void> save(MemoryEntry milestone, {DateTime? now}) =>
      _entries.save(milestone, now: now);

  /// Deletes a milestone and its projection row, forever.
  Future<void> delete(String id, {DateTime? now}) =>
      _entries.deleteForever(id, now: now);
}
