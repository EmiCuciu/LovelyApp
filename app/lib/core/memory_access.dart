import '../data/local/ids.dart';
import '../data/models.dart';
import 'date_logic.dart';

enum MemoryAccess { hidden, locked, readable }

bool isOwnMemory(String authorId, String currentUserId) =>
    authorId.isEmpty || authorId == localProfileId || authorId == currentUserId;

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
  final opensByDate =
      entry.visibility != Visibility.sealed || entry.kind == EntryKind.capsule;
  return revealed && (own || opensByDate)
      ? MemoryAccess.readable
      : MemoryAccess.locked;
}

AppData visibleAppData(
  AppData data, {
  required String currentUserId,
  required DateTime today,
}) {
  final myPerspectives = {
    for (final perspective in data.perspectives)
      if (isOwnMemory(perspective.authorId, currentUserId))
        perspective.day: perspective,
  };
  final visible = data.copyWith(
    entries: data.entries
        .where(
          (entry) =>
              !_isSharedTrash(entry, currentUserId) &&
              (isOwnMemory(entry.authorId, currentUserId) ||
                  entryAccess(
                        entry,
                        currentUserId: currentUserId,
                        openedCapsuleIds: data.openedCapsules,
                        today: today,
                      ) ==
                      MemoryAccess.readable),
        )
        .toList(),
    perspectives: data.perspectives
        .where(
          (perspective) =>
              isOwnMemory(perspective.authorId, currentUserId) ||
              isPartnerPerspectiveVisible(
                myPerspectives[perspective.day],
                perspective,
              ),
        )
        .toList(),
  );
  final entryIds = {for (final entry in visible.entries) entry.id};
  return visible.copyWith(
    comments: data.comments
        .where((comment) => entryIds.contains(comment.entryId))
        .toList(),
    reactions: data.reactions
        .where((reaction) => entryIds.contains(reaction.entryId))
        .toList(),
  );
}

bool _isSharedTrash(MemoryEntry entry, String currentUserId) =>
    entry.isDeleted &&
    (entry.authorId.isEmpty || !isOwnMemory(entry.authorId, currentUserId));

bool isPartnerPerspectiveVisible(Perspective? mine, Perspective? theirs) =>
    (theirs?.revealedEarly ?? false) ||
    ((mine?.ready ?? false) && (theirs?.ready ?? false));
