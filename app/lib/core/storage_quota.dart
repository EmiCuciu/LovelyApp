import 'package:flutter_riverpod/flutter_riverpod.dart';

enum QuotaLevel { ok, nearLimit, full }

/// The Supabase Free Storage limit and the review trigger of
/// `docs/DECISIONS.md`. Pass the size including a pending upload to
/// [levelOf] to decide whether it still fits.
class StorageQuota {
  const StorageQuota({
    this.limitBytes = 1000000000,
    this.warningBytes = 800000000,
  });

  final int limitBytes;
  final int warningBytes;

  QuotaLevel levelOf(int bytes) {
    if (bytes >= limitBytes) return QuotaLevel.full;
    if (bytes >= warningBytes) return QuotaLevel.nearLimit;
    return QuotaLevel.ok;
  }
}

final storageQuotaProvider = Provider<StorageQuota>(
  (ref) => const StorageQuota(),
);
