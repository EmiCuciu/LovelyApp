/// Couple-space operations backed by the Supabase RPCs.
///
/// Every method throws an `AppException` with a typed error code on failure.
abstract class CoupleRepository {
  /// Creates a couple space and returns its id.
  Future<String> createCouple({String? name});

  /// Creates an invite code for [coupleId].
  Future<String> createInvite(String coupleId);

  /// Joins the couple behind [code] and returns its id.
  Future<String> acceptInvite(String code);

  /// Leaves the couple [coupleId].
  Future<void> leaveCouple(String coupleId);
}
