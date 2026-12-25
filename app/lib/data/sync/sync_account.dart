import 'package:drift/drift.dart';

import '../local/database.dart';
import '../repositories/sync_remote.dart';

const accountBindingId = 'account';

/// Binds the local database to the first account that signs in on it, so
/// another account can neither upload this content nor remove it. Queued
/// operations are stamped with that account and its couple.
class SyncAccount {
  SyncAccount(this._db);

  final AppDatabase _db;

  Future<bool> claimUser(String userId) => _db.transaction(() async {
    final bound = await _binding();
    if (bound != null && bound.userId != userId) return false;
    if (bound == null) {
      await _db
          .into(_db.syncAccounts)
          .insert(
            SyncAccountsCompanion.insert(id: accountBindingId, userId: userId),
          );
    }
    await (_db.update(_db.syncOperations)..where((t) => t.accountId.isNull()))
        .write(SyncOperationsCompanion(accountId: Value(userId)));
    return true;
  });

  Future<bool> claim(SyncSession session) => _db.transaction(() async {
    if (!await claimUser(session.userId)) return false;
    await (_db.update(_db.syncAccounts)
          ..where((t) => t.id.equals(accountBindingId)))
        .write(SyncAccountsCompanion(coupleId: Value(session.coupleId)));
    await (_db.update(_db.syncOperations)..where(
          (t) => t.coupleId.isNull() & t.accountId.equals(session.userId),
        ))
        .write(SyncOperationsCompanion(coupleId: Value(session.coupleId)));
    return true;
  });

  Future<String?> coupleId() async => (await _binding())?.coupleId;

  Future<SyncAccountRow?> _binding() => (_db.select(
    _db.syncAccounts,
  )..where((t) => t.id.equals(accountBindingId))).getSingleOrNull();
}
