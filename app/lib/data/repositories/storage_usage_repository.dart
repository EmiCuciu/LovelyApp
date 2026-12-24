import '../local/database.dart';

class StorageUsage {
  const StorageUsage({required this.localBytes, required this.uploadedBytes});

  final int localBytes;
  final int uploadedBytes;
}

/// Measures the local database and estimates the photo bytes already uploaded,
/// from the inline copies of attachments that have a storage path.
class StorageUsageRepository {
  StorageUsageRepository(this._db);

  final AppDatabase _db;

  Future<StorageUsage> read() async => StorageUsage(
    localBytes:
        await _number('PRAGMA page_count') * await _number('PRAGMA page_size'),
    uploadedBytes: await _number(
      'SELECT COALESCE(SUM(LENGTH(local_base64) * 3 / 4), 0) '
      'FROM media_attachments WHERE storage_path IS NOT NULL',
    ),
  );

  Future<int> _number(String sql) async =>
      (await _db.customSelect(sql).getSingle()).data.values.single as int;
}
