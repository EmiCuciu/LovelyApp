import '../local/database.dart';
import '../repositories/sync_remote.dart';

const _bindingId = 'account';

/// Binds the local database to the first account that syncs it, so another
/// account can neither upload this content nor remove it.
class SyncAccount {
  SyncAccount(this._db);

  final AppDatabase _db;

  Future<bool> claim(SyncSession session) => _db.transaction(() async {
    final bound = await (_db.select(
      _db.syncAccounts,
    )..where((t) => t.id.equals(_bindingId))).getSingleOrNull();
    if (bound != null) return bound.userId == session.userId;
    await _db
        .into(_db.syncAccounts)
        .insert(
          SyncAccountsCompanion.insert(id: _bindingId, userId: session.userId),
        );
    return true;
  });
}
