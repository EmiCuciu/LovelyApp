import '../data/models.dart';
import 'date_logic.dart';

enum MemoryAccess { hidden, locked, readable }

bool isOwnMemory(String authorId, String currentUserId) =>
    authorId.isEmpty || authorId == currentUserId;

MemoryAccess entryAccess(
  MemoryEntry entry, {
  required String currentUserId,
  required Iterable<String> openedCapsuleIds,
  required DateTime today,
}) {
  final own = isOwnMemory(entry.authorId, currentUserId);
  final revealed = isCapsuleRevealed(entry, openedCapsuleIds, today);
  final secret =
      entry.visibility == Visibility.secretCapsule ||
      (entry.kind == EntryKind.capsule && !entry.capsuleVisibleToPartner);
  if (!own &&
      (entry.visibility == Visibility.private || (secret && !revealed))) {
    return MemoryAccess.hidden;
  }
  return revealed && (own || entry.visibility != Visibility.sealed)
      ? MemoryAccess.readable
      : MemoryAccess.locked;
}

bool isPartnerPerspectiveVisible(Perspective? mine, Perspective? theirs) =>
    (theirs?.revealedEarly ?? false) ||
    ((mine?.ready ?? false) && (theirs?.ready ?? false));
