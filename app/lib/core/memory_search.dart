import '../data/models.dart';
import 'date_logic.dart';

const _foldedLetters = {
  'ă': 'a',
  'â': 'a',
  'î': 'i',
  'ș': 's',
  'ş': 's',
  'ț': 't',
  'ţ': 't',
};

final _foldable = RegExp('[${_foldedLetters.keys.join()}\u0300-\u036f]');
final _whitespace = RegExp(r'\s+');

String foldForSearch(String text) => text.toLowerCase().replaceAllMapped(
  _foldable,
  (match) => _foldedLetters[match[0]] ?? '',
);

bool isPartnerPerspectiveVisible(Perspective? mine, Perspective? theirs) =>
    (theirs?.revealedEarly ?? false) ||
    ((mine?.ready ?? false) && (theirs?.ready ?? false));

class MemoryDocument {
  final String day;
  final String authorId;
  final Visibility visibility;
  final MemoryEntry? entry;
  final Perspective? perspective;
  final bool readable;
  final String searchText;

  MemoryDocument._({
    required this.day,
    required this.authorId,
    required this.visibility,
    required this.readable,
    required Iterable<String> texts,
    this.entry,
    this.perspective,
  }) : searchText = foldForSearch([day, ...texts].join('\n'));

  bool get hasPhotos {
    final photos = entry;
    return readable &&
        photos != null &&
        (photos.photos.isNotEmpty || photos.photoUrls.isNotEmpty);
  }

  bool get isMilestone => entry?.kind == EntryKind.milestone;
}

class MemoryFilters {
  final String query;
  final String? fromDay;
  final String? toDay;
  final bool? mine;
  final Visibility? visibility;
  final bool photosOnly;
  final bool milestonesOnly;

  const MemoryFilters({
    this.query = '',
    this.fromDay,
    this.toDay,
    this.mine,
    this.visibility,
    this.photosOnly = false,
    this.milestonesOnly = false,
  });

  bool get isEmpty =>
      query.trim().isEmpty &&
      fromDay == null &&
      toDay == null &&
      mine == null &&
      visibility == null &&
      !photosOnly &&
      !milestonesOnly;
}

List<MemoryDocument> buildMemoryIndex({
  required Iterable<MemoryEntry> entries,
  required Iterable<Perspective> perspectives,
  required Iterable<String> openedCapsuleIds,
  required DateTime today,
  required String currentUserId,
  required String Function(String text, String? key) localizeText,
  required String Function(String text, String? key) localizeTitle,
}) {
  final opened = openedCapsuleIds.toSet();
  final documents = <MemoryDocument>[];

  for (final entry in entries) {
    if (entry.isDeleted) continue;
    final own = entry.authorId == currentUserId;
    final revealed = isCapsuleRevealed(entry, opened, today);
    final secret =
        entry.visibility == Visibility.secretCapsule ||
        (entry.kind == EntryKind.capsule && !entry.capsuleVisibleToPartner);
    if (!own &&
        (entry.visibility == Visibility.private || (secret && !revealed))) {
      continue;
    }
    final readable = revealed && (own || entry.visibility != Visibility.sealed);
    documents.add(
      MemoryDocument._(
        day: entry.day,
        authorId: entry.authorId,
        visibility: entry.visibility,
        readable: readable,
        entry: entry,
        texts: readable
            ? [
                entry.title,
                localizeTitle(entry.title, entry.titleKey),
                entry.body,
                localizeText(entry.body, entry.bodyKey),
              ]
            : const [],
      ),
    );
  }

  final mineByDay = {
    for (final perspective in perspectives)
      if (perspective.authorId == currentUserId) perspective.day: perspective,
  };
  for (final perspective in perspectives) {
    final own = perspective.authorId == currentUserId;
    if (!own &&
        !isPartnerPerspectiveVisible(mineByDay[perspective.day], perspective)) {
      continue;
    }
    documents.add(
      MemoryDocument._(
        day: perspective.day,
        authorId: perspective.authorId,
        visibility: Visibility.sealed,
        readable: true,
        perspective: perspective,
        texts: [
          perspective.body,
          localizeText(perspective.body, perspective.bodyKey),
        ],
      ),
    );
  }

  return documents..sort((a, b) => b.day.compareTo(a.day));
}

List<MemoryDocument> searchMemories(
  List<MemoryDocument> index,
  MemoryFilters filters,
  String currentUserId,
) {
  if (filters.isEmpty) {
    return index.where((document) => document.entry != null).toList();
  }
  final terms = foldForSearch(
    filters.query,
  ).split(_whitespace).where((term) => term.isNotEmpty).toList();
  final from = filters.fromDay;
  final to = filters.toDay;
  return index.where((document) {
    if (from != null && document.day.compareTo(from) < 0) return false;
    if (to != null && document.day.compareTo(to) > 0) return false;
    if (filters.mine != null &&
        (document.authorId == currentUserId) != filters.mine) {
      return false;
    }
    if (filters.visibility != null &&
        document.visibility != filters.visibility) {
      return false;
    }
    if (filters.photosOnly && !document.hasPhotos) return false;
    if (filters.milestonesOnly && !document.isMilestone) return false;
    return terms.every(document.searchText.contains);
  }).toList();
}
