import 'package:drift/drift.dart';

import '../local/converters.dart';
import '../local/database.dart';
import 'sync_queue_repository.dart';

/// Reads and writes the shared couple profile, mirroring `public.couples`.
class CoupleProfileRepository {
  CoupleProfileRepository(this._db, {SyncQueueRepository? sync})
    : _sync = sync ?? SyncQueueRepository(_db);

  final AppDatabase _db;
  final SyncQueueRepository _sync;

  static const entityType = 'couple';

  Future<String?> anniversaryDate() async => (await _row())?.anniversaryDate;

  Future<String?> timezone() async => (await _row())?.timezone;

  Future<String?> name() async => (await _row())?.name;

  Future<void> saveAnniversaryDate(String? date, {DateTime? now}) =>
      _save(CouplesCompanion(anniversaryDate: Value(date)), now);

  Future<void> saveDetails({String? name, String? timezone, DateTime? now}) =>
      _save(
        CouplesCompanion(
          name: Value.absentIfNull(name),
          timezone: Value.absentIfNull(timezone),
        ),
        now,
      );

  Future<void> forgetDetails() =>
      (_db.update(_db.couples)..where((t) => t.id.equals(localCoupleId))).write(
        const CouplesCompanion(
          name: Value(null),
          timezone: Value('UTC'),
          anniversaryDate: Value(null),
          syncState: Value(SyncStates.local),
        ),
      );

  Future<void> _save(CouplesCompanion changes, DateTime? now) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final existing = await _row();
      await _db
          .into(_db.couples)
          .insertOnConflictUpdate(
            changes.copyWith(
              id: const Value(localCoupleId),
              createdAt: Value(existing?.createdAt ?? stamp),
              updatedAt: Value(stamp),
              revision: Value((existing?.revision ?? 0) + 1),
              syncState: const Value(SyncStates.pending),
              name: changes.name.present ? changes.name : Value(existing?.name),
              anniversaryDate: changes.anniversaryDate.present
                  ? changes.anniversaryDate
                  : Value(existing?.anniversaryDate),
            ),
          );
      await _sync.enqueue(
        entityType: entityType,
        entityId: localCoupleId,
        operation: 'upsert',
        now: stamp,
      );
    });
  }

  Future<CoupleRow?> _row() => (_db.select(
    _db.couples,
  )..where((t) => t.id.equals(localCoupleId))).getSingleOrNull();
}
