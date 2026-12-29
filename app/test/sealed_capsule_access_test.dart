import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/memory_access.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';

void main() {
  final entry = MemoryEntry(
    id: 'capsule',
    day: '2026-01-05',
    authorId: localPartnerProfileId,
    kind: EntryKind.capsule,
    visibility: Visibility.sealed,
    revealDate: '2026-03-10',
    createdAt: DateTime(2026),
  );

  MemoryAccess on(DateTime today, [MemoryEntry? other]) => entryAccess(
    other ?? entry,
    currentUserId: localProfileId,
    openedCapsuleIds: const [],
    today: today,
  );

  test('a sealed capsule of the partner opens on its date', () {
    expect(on(DateTime(2026, 3, 9)), MemoryAccess.locked);
    expect(on(DateTime(2026, 3, 10)), MemoryAccess.readable);
  });

  test('a sealed note of the partner stays locked', () {
    final note = MemoryEntry(
      id: 'note',
      day: '2026-01-05',
      authorId: localPartnerProfileId,
      visibility: Visibility.sealed,
      createdAt: DateTime(2026),
    );

    expect(on(DateTime(2027), note), MemoryAccess.locked);
  });
}
