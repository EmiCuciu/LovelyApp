import '../local/database.dart';

class StorageUsage {
  const StorageUsage({required this.localBytes, required this.uploadedBytes});

  final int localBytes;
  final int uploadedBytes;
}

/// Measures the local database and adds up the uploaded size of every
/// attachment that is on the server.
class StorageUsageRepository {
  StorageUsageRepository(this._db);

  final AppDatabase _db;

  Future<StorageUsage> read() async => StorageUsage(
    localBytes:
        await _number('PRAGMA page_count') * await _number('PRAGMA page_size'),
    uploadedBytes: await _number(
      'SELECT COALESCE(SUM(byte_size), 0) FROM media_attachments '
      "WHERE storage_path IS NOT NULL AND sync_state != 'detached'",
    ),
  );

  Future<int> _number(String sql) async => int.parse(
    '${(await _db.customSelect(sql).getSingle()).data.values.single}',
  );
}
