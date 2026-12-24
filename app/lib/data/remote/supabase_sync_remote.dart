import '../local/converters.dart';
import '../repositories/sync_remote.dart';
import 'supabase_error_mapper.dart';
import 'supabase_gateway.dart';

/// [SyncRemote] over the push and purge RPCs and the `profiles` and `couples`
/// tables.
class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._gateway);

  final SupabaseGateway _gateway;

  @override
  Stream<void> get sessionChanges => _gateway.sessionChanges;

  @override
  Future<SyncSession?> session() => guardSupabase(() async {
    final userId = _gateway.currentUserId;
    if (userId == null) return null;
    final coupleId = await _gateway.activeCoupleId(userId);
    if (coupleId == null) return null;
    return SyncSession(userId: userId, coupleId: coupleId);
  });

  @override
  Future<void> push(PushMutation mutation, SyncSession session) =>
      guardSupabase(() async {
        switch (mutation) {
          case EntryUpsert():
            await _gateway.rpc(
              'push_entry',
              params: {
                'p_id': mutation.id,
                'p_couple_id': session.coupleId,
                'p_local_date': mutation.localDate,
                'p_kind': const EntryKindConverter().toSql(mutation.kind),
                'p_visibility': const VisibilityConverter().toSql(
                  mutation.visibility,
                ),
                'p_reveal_date': mutation.revealDate,
                'p_created_at': mutation.createdAt.toIso8601String(),
                'p_deleted_at': mutation.deletedAt?.toIso8601String(),
                'p_body': mutation.body,
                'p_title': mutation.title,
                'p_recurrence': mutation.recurrence,
                'p_is_milestone': mutation.isMilestone,
              },
            );
          case EntryPurge():
            await _gateway.rpc('purge_entry', params: {'p_id': mutation.id});
          case PerspectiveUpsert():
            await _gateway.rpc(
              'push_perspective',
              params: {
                'p_id': mutation.id,
                'p_couple_id': session.coupleId,
                'p_local_date': mutation.localDate,
                'p_created_at': mutation.createdAt.toIso8601String(),
                'p_body': mutation.body,
                'p_ready': mutation.ready,
                'p_reveal_early': mutation.revealedEarly,
              },
            );
          case MilestoneUpsert():
            await _gateway.rpc(
              'push_milestone',
              params: {
                'p_id': mutation.id,
                'p_couple_id': session.coupleId,
                'p_title': mutation.title,
                'p_local_date': mutation.localDate,
                'p_recurrence': mutation.recurrence,
                'p_created_at': mutation.createdAt.toIso8601String(),
                'p_deleted_at': mutation.deletedAt?.toIso8601String(),
              },
            );
          case MilestonePurge():
            await _gateway.rpc(
              'purge_milestone',
              params: {'p_id': mutation.id},
            );
          case CoupleUpsert():
            await _gateway.updateCouple(mutation.id, {
              'anniversary_date': mutation.anniversaryDate,
            });
          case ProfileUpsert():
            await _gateway.updateProfile(mutation.id, {
              if (mutation.displayName.isNotEmpty)
                'display_name': mutation.displayName,
              'locale': mutation.locale,
            });
        }
      });
}
