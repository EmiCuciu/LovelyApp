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

  Future<void> saveAnniversaryDate(String? date, {DateTime? now}) async {
    final stamp = (now ?? DateTime.now()).toUtc();
    await _db.transaction(() async {
      final existing = await _row();
      await _db
          .into(_db.couples)
          .insertOnConflictUpdate(
            CouplesCompanion.insert(
              id: localCoupleId,
              createdAt: existing?.createdAt ?? stamp,
              updatedAt: stamp,
              revision: Value((existing?.revision ?? 0) + 1),
              syncState: const Value(SyncStates.pending),
              name: Value(existing?.name),
              anniversaryDate: Value(date),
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
