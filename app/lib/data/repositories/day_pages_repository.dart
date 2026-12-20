import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/converters.dart';
import '../local/database.dart';

/// Day pages: one row per couple and calendar date (`public.day_pages`).
///
/// Entries and perspectives point at a page, so anything that writes a day's
/// content goes through [ensureDay] first to create the page when it is new.
class DayPagesRepository {
  DayPagesRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  /// Returns the id of the page for [localDate], inserting it when missing.
  ///
  /// [localDate] is normalized to `yyyy-MM-dd` first so an entry saved as an
  /// ISO timestamp still lands on its calendar date (APP_DESIGN.md §11).
  Future<String> ensureDay(String localDate, {DateTime? now}) async {
    final date = localDateText(localDate);
    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.dayPages)..where(
                (t) =>
                    t.coupleId.equals(localCoupleId) & t.localDate.equals(date),
              ))
              .getSingleOrNull();
      if (existing != null) return existing.id;

      final stamp = (now ?? DateTime.now()).toUtc();
      final id = _uuid.v4();
      await _db
          .into(_db.dayPages)
          .insert(
            DayPagesCompanion.insert(
              id: id,
              createdAt: stamp,
              updatedAt: stamp,
              coupleId: localCoupleId,
              localDate: date,
            ),
          );
      return id;
    });
  }

  /// The page id for [localDate], or `null` when the day has no page yet.
  Future<String?> dayIdFor(String localDate) async {
    final date = localDateText(localDate);
    final row =
        await (_db.select(_db.dayPages)..where(
              (t) =>
                  t.coupleId.equals(localCoupleId) & t.localDate.equals(date),
            ))
            .getSingleOrNull();
    return row?.id;
  }

  /// Every calendar date that has a page, newest first.
  Future<List<String>> allDates() async {
    final rows = await (_db.select(
      _db.dayPages,
    )..orderBy([(t) => OrderingTerm.desc(t.localDate)])).get();
    return rows.map((row) => row.localDate).toList();
  }
}
