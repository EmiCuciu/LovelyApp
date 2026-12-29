import 'package:drift/drift.dart';

import '../local/database.dart';
import '../repositories/sync_remote.dart';

const accountBindingId = 'account';
const _recoveryId = 'recovery';
const _confirmedId = 'confirmed';
const _deletionId = 'deletion';
const _pairingId = 'pairing';
const _membershipId = 'membership';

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

  Future<void> forgetCouple() =>
      (_db.update(_db.syncAccounts)
            ..where((t) => t.id.equals(accountBindingId)))
          .write(const SyncAccountsCompanion(coupleId: Value(null)));

  Future<void> startDeletion(String userId) async => _db
      .into(_db.syncAccounts)
      .insertOnConflictUpdate(
        SyncAccountsCompanion.insert(
          id: _deletionId,
          userId: userId,
          coupleId: Value(await coupleId()),
        ),
      );

  Future<SyncAccountRow?> pendingDeletion() => (_db.select(
    _db.syncAccounts,
  )..where((t) => t.id.equals(_deletionId))).getSingleOrNull();

  Future<void> endDeletion() => (_db.delete(
    _db.syncAccounts,
  )..where((t) => t.id.equals(_deletionId))).go();

  Future<void> unbind() => _db.delete(_db.syncAccounts).go();

  Future<void> startRecovery(String userId) => _db
      .into(_db.syncAccounts)
      .insertOnConflictUpdate(
        SyncAccountsCompanion.insert(id: _recoveryId, userId: userId),
      );

  Future<bool> isRecovering(String userId) async {
    final row = await (_db.select(
      _db.syncAccounts,
    )..where((t) => t.id.equals(_recoveryId))).getSingleOrNull();
    return row?.userId == userId;
  }

  Future<void> endRecovery() => (_db.delete(
    _db.syncAccounts,
  )..where((t) => t.id.equals(_recoveryId))).go();

  Future<String?> coupleId() async => (await _binding())?.coupleId;

  Future<String?> userId() async => (await _binding())?.userId;

  Future<bool> isConfirmed(
    String coupleId, {
    String? pairing,
    String? joinedAt,
  }) async {
    if (await isEarlierMembership(joinedAt)) return false;
    if ((await _marker(_confirmedId))?.coupleId != coupleId) return false;
    return pairing == null || (await _marker(_pairingId))?.coupleId == pairing;
  }

  Future<void> confirm(SyncSession session) => _db.transaction(() async {
    await _mark(_confirmedId, session.userId, session.coupleId);
    await _mark(_pairingId, session.userId, session.pairing);
    await _mark(_membershipId, session.userId, session.joinedAt);
  });

  Future<bool> isEarlierMembership(String? joinedAt) async {
    final confirmed = (await _marker(_membershipId))?.coupleId;
    return confirmed != null && joinedAt != null && confirmed != joinedAt;
  }

  Future<void> forgetMembership() => (_db.delete(
    _db.syncAccounts,
  )..where((t) => t.id.equals(_membershipId))).go();

  Future<void> unconfirm() => (_db.delete(
    _db.syncAccounts,
  )..where((t) => t.id.isIn([_confirmedId, _pairingId]))).go();

  Future<void> _mark(String id, String userId, String? value) => _db
      .into(_db.syncAccounts)
      .insertOnConflictUpdate(
        SyncAccountsCompanion.insert(
          id: id,
          userId: userId,
          coupleId: Value(value),
        ),
      );

  Future<SyncAccountRow?> _marker(String id) => (_db.select(
    _db.syncAccounts,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<SyncAccountRow?> _binding() => (_db.select(
    _db.syncAccounts,
  )..where((t) => t.id.equals(accountBindingId))).getSingleOrNull();
}
