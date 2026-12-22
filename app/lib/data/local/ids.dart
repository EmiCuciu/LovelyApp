/// Stable UUIDs for the single local space and its profiles before sign-in.
///
/// The sync layer replaces the couple and user ids with the authenticated ones,
/// so these only have to be stable while the app is offline (issue #5).
const localCoupleId = '00000000-0000-4000-8000-000000000001';

/// The single signing-in local profile used before authentication exists.
const localProfileId = '00000000-0000-4000-8000-000000000002';

/// Placeholder author for the seeded partner perspective.
///
/// No profile row uses this id until the partner account is known.
const localPartnerProfileId = '00000000-0000-4000-8000-000000000003';

/// The single [LocalSettings] row.
const localSettingsId = 'local';
