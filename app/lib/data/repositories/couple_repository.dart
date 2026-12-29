class PartnerReplacement {
  const PartnerReplacement({
    required this.requestedBy,
    required this.readyAt,
    required this.expiresAt,
  });

  final String requestedBy;
  final DateTime readyAt;
  final DateTime expiresAt;
}

/// Couple-space operations backed by the Supabase RPCs.
///
/// Every method throws an `AppException` with a typed error code on failure.
abstract class CoupleRepository {
  /// Creates a couple space and returns its id.
  Future<String> createCouple({String? name, String? timezone});

  /// The display name of the other member of [coupleId], or null while
  /// nobody has joined.
  Future<String?> partnerName(String coupleId);

  /// Creates an invite code for [coupleId], replacing the previous one.
  Future<String> createInvite(String coupleId);

  /// Joins the couple behind [code] and returns its id.
  Future<String> acceptInvite(String code);

  /// Leaves the couple [coupleId].
  Future<void> leaveCouple(String coupleId);

  /// The replacement request of [coupleId] that has not expired, if any.
  Future<PartnerReplacement?> replacement(String coupleId);

  /// Starts the cooling-off period before the partner can be removed.
  Future<void> requestReplacement(String coupleId);

  /// Drops the open request. Either partner may call it.
  Future<void> cancelReplacement(String coupleId);

  /// Removes the partner once the cooling-off period has ended.
  Future<void> confirmReplacement(String coupleId);
}
