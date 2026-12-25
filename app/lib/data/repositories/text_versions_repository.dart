import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../local/database.dart';

enum TextVersionKind { conflict, history, notice }

const textHistoryLimit = 10;

/// Marks a row synced before revisions were recorded, so the server is asked
/// not to compare it.
const unknownRevision = -1;

/// Keeps the text that synchronization would otherwise replace (conflict
/// copies, earlier revisions and restore notices) and the server revision each
/// local row is based on.
class TextVersionsRepository {
  TextVersionsRepository(this._db, {Uuid uuid = const Uuid()}) : _uuid = uuid;

  final AppDatabase _db;
  final Uuid _uuid;

  Future<void> add(
    TextVersionKind kind, {
    required String entityType,
    required String entityId,
    String title = '',
    String body = '',
    DateTime? now,
  }) => _db.transaction(() async {
    if (kind != TextVersionKind.notice && title.isEmpty && body.isEmpty) return;
    if (kind == TextVersionKind.notice) {
      await _delete(entityId, kind);
    }
    await _db
        .into(_db.textVersions)
        .insert(
          TextVersionsCompanion.insert(
            id: _uuid.v4(),
            entityType: entityType,
            entityId: entityId,
            kind: kind.name,
            title: Value(title),
            body: Value(body),
            createdAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    if (kind != TextVersionKind.history) return;
    final older =
        await (_query(entityId, kind)
              ..orderBy([(t) => OrderingTerm.desc(t.rowId)])
              ..limit(-1, offset: textHistoryLimit))
            .get();
    await (_db.delete(
      _db.textVersions,
    )..where((t) => t.id.isIn([for (final row in older) row.id]))).go();
  });

  Stream<List<TextVersionRow>> watch() async* {
    final updates = _db.tableUpdates(
      TableUpdateQuery.onTable(_db.textVersions),
    );
    yield await _newestFirst();
    await for (final _ in updates) {
      yield await _newestFirst();
    }
  }

  Future<List<TextVersionRow>> _newestFirst() => (_db.select(
    _db.textVersions,
  )..orderBy([(t) => OrderingTerm.desc(t.rowId)])).get();

  /// Closes a notice, or turns a conflict copy into history.
  Future<void> dismiss(TextVersionRow version) async {
    if (version.kind == TextVersionKind.conflict.name) {
      await (_db.update(
        _db.textVersions,
      )..where((t) => t.id.equals(version.id))).write(
        TextVersionsCompanion(kind: Value(TextVersionKind.history.name)),
      );
    } else {
      await (_db.delete(
        _db.textVersions,
      )..where((t) => t.id.equals(version.id))).go();
    }
  }

  /// Forgets what was kept of an item's earlier text, but not the member's own
  /// conflict copies.
  Future<void> removeHistory(String entityId) async {
    await _delete(entityId, TextVersionKind.history);
    await _delete(entityId, TextVersionKind.notice);
  }

  Future<void> removeAll(String entityId) => (_db.delete(
    _db.textVersions,
  )..where((t) => t.entityId.equals(entityId))).go();

  Future<int?> revision(String entityType, String entityId) async {
    final row =
        await (_db.select(_db.syncRevisions)..where(
              (t) =>
                  t.entityType.equals(entityType) & t.entityId.equals(entityId),
            ))
            .getSingleOrNull();
    final revision = row?.revision ?? 0;
    return revision == unknownRevision ? null : revision;
  }

  Future<void> setRevision(
    String entityType,
    String entityId,
    int? revision,
  ) async {
    if (revision == null) return;
    await _db
        .into(_db.syncRevisions)
        .insertOnConflictUpdate(
          SyncRevisionsCompanion.insert(
            entityType: entityType,
            entityId: entityId,
            revision: revision,
          ),
        );
  }

  SimpleSelectStatement<$TextVersionsTable, TextVersionRow> _query(
    String entityId,
    TextVersionKind kind,
  ) =>
      _db.select(_db.textVersions)
        ..where((t) => t.entityId.equals(entityId) & t.kind.equals(kind.name));

  Future<void> _delete(String entityId, TextVersionKind kind) => (_db.delete(
    _db.textVersions,
  )..where((t) => t.entityId.equals(entityId) & t.kind.equals(kind.name))).go();
}
