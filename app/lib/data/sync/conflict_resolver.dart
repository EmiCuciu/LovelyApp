import '../local/database.dart';
import '../models.dart';
import '../repositories/entries_repository.dart';
import '../repositories/text_versions_repository.dart';

enum ConflictChoice { mine, theirs, both }

/// Applies the member's decision on a conflict copy. Every choice leaves the
/// item restored, because an edit wins over a deletion.
class ConflictResolver {
  ConflictResolver(this._db)
    : _entries = EntriesRepository(_db),
      _versions = TextVersionsRepository(_db);

  final AppDatabase _db;
  final EntriesRepository _entries;
  final TextVersionsRepository _versions;

  Future<void> resolve(TextVersionRow copy, ConflictChoice choice) =>
      _db.transaction(() async {
        if (copy.entityType == EntriesRepository.perspectiveEntityType) {
          await _perspective(copy, choice);
        } else {
          await _entry(copy, choice);
        }
        await _versions.dismiss(copy);
      });

  Future<void> _entry(TextVersionRow copy, ConflictChoice choice) async {
    final current = (await _entries.byIds([copy.entityId])).firstOrNull;
    if (current == null) return;
    if (choice == ConflictChoice.theirs && !current.isDeleted) return;
    final title = switch (choice) {
      ConflictChoice.mine => copy.title,
      ConflictChoice.theirs => current.title,
      ConflictChoice.both => _joined(
        current.title,
        copy.title,
        current.body.isEmpty && copy.body.isEmpty ? ' / ' : null,
      ),
    };
    final body = switch (choice) {
      ConflictChoice.mine => copy.body,
      ConflictChoice.theirs => current.body,
      ConflictChoice.both => _joined(current.body, copy.body),
    };
    await _entries.save(
      MemoryEntry.fromJson({
        ...current.toJson(),
        'title': title,
        'titleKey': null,
        'body': body,
        'bodyKey': null,
        'deletedAt': null,
      }),
    );
  }

  Future<void> _perspective(TextVersionRow copy, ConflictChoice choice) async {
    if (choice == ConflictChoice.theirs) return;
    final row = await (_db.select(
      _db.perspectives,
    )..where((t) => t.id.equals(copy.entityId))).getSingleOrNull();
    if (row == null) return;
    final day = await (_db.select(
      _db.dayPages,
    )..where((t) => t.id.equals(row.dayId))).getSingle();
    await _entries.savePerspective(
      Perspective(
        day: day.localDate,
        authorId: row.authorId,
        body: choice == ConflictChoice.mine
            ? copy.body
            : _joined(row.body, copy.body),
        ready: row.ready,
        revealedEarly: row.revealedEarly,
      ),
    );
  }

  String _joined(String theirs, String mine, [String? separator]) {
    if (mine.isEmpty || mine == theirs) return theirs;
    if (theirs.isEmpty) return mine;
    return '$theirs${separator ?? '\n\n'}$mine';
  }
}
