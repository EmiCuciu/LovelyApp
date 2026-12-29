import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/converters.dart';
import '../local/database.dart';
import '../models.dart';
import 'sync_queue_repository.dart';

/// Day pages: one row per couple and calendar date (`public.day_pages`).
///
/// Entries and perspectives point at a page, so anything that writes a day's
/// content goes through [ensureDay] first to create the page when it is new.
class DayPagesRepository {
  DayPagesRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  static const coverEntityType = 'day_cover';
  static const moodEntityType = 'day_mood';
  static const locationEntityType = 'day_location';
  static const entityTypes = {
    coverEntityType,
    moodEntityType,
    locationEntityType,
  };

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

  Future<void> setCover(String localDate, String photo, {DateTime? now}) =>
      _db.transaction(() async {
        final stamp = (now ?? DateTime.now()).toUtc();
        final dayId = await ensureDay(localDate, now: stamp);
        final mediaId = mediaIdOf(photo);
        final query =
            _db.select(_db.mediaAttachments).join([
              innerJoin(
                _db.memoryEntries,
                _db.memoryEntries.id.equalsExp(_db.mediaAttachments.entryId),
              ),
            ])..where(
              _db.memoryEntries.dayId.equals(dayId) &
                  (mediaId != null
                      ? _db.mediaAttachments.id.equals(mediaId)
                      : _db.mediaAttachments.localBase64.equals(photo) |
                            _db.mediaAttachments.remoteUrl.equals(photo)),
            );
        final found = await query.get();
        if (found.isEmpty) return;
        await (_db.update(
          _db.dayPages,
        )..where((t) => t.id.equals(dayId))).write(
          DayPagesCompanion(
            coverMediaId: Value(found.first.readTable(_db.mediaAttachments).id),
            updatedAt: Value(stamp),
          ),
        );
        await SyncQueueRepository(_db).enqueue(
          entityType: coverEntityType,
          entityId: localDateText(localDate),
          operation: 'upsert',
          now: stamp,
        );
      });

  Future<void> setDetail(
    String localDate,
    DayField field,
    String? value, {
    DateTime? now,
  }) => _db.transaction(() async {
    final stamp = (now ?? DateTime.now()).toUtc();
    final dayId = await ensureDay(localDate, now: stamp);
    await writeDetail(dayId, field, value, stamp);
    await SyncQueueRepository(_db).enqueue(
      entityType: switch (field) {
        DayField.mood => moodEntityType,
        DayField.location => locationEntityType,
      },
      entityId: localDateText(localDate),
      operation: 'upsert',
      now: stamp,
    );
  });

  Future<void> writeDetail(
    String dayId,
    DayField field,
    String? value,
    DateTime stamp,
  ) => (_db.update(_db.dayPages)..where((t) => t.id.equals(dayId))).write(
    DayPagesCompanion(
      mood: field == DayField.mood ? Value(value) : const Value.absent(),
      locationLabel: field == DayField.location
          ? Value(value)
          : const Value.absent(),
      updatedAt: Value(stamp),
    ),
  );

  Future<Map<String, String>> details(DayField field) async => {
    for (final row in await _db.select(_db.dayPages).get())
      row.localDate: ?switch (field) {
        DayField.mood => row.mood,
        DayField.location => row.locationLabel,
      },
  };

  Future<Map<String, String>> covers() async {
    final rows = await _db.select(_db.dayPages).join([
      innerJoin(
        _db.mediaAttachments,
        _db.mediaAttachments.id.equalsExp(_db.dayPages.coverMediaId),
      ),
    ]).get();
    return {
      for (final row in rows)
        row.readTable(_db.dayPages).localDate: _photoOf(
          row.readTable(_db.mediaAttachments),
        ),
    };
  }

  String _photoOf(MediaAttachmentRow row) =>
      row.localBase64 ?? row.remoteUrl ?? mediaRef(row.id);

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
