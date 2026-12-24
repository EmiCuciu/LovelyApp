import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/memory_search.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';

const _me = 'me';
const _partner = 'partner';
final _today = DateTime(2026, 12, 12);

MemoryEntry _entry(
  String id, {
  String day = '2026-06-01',
  String author = _me,
  EntryKind kind = EntryKind.note,
  Visibility visibility = Visibility.shared,
  String body = '',
  String title = '',
  String? revealDate,
  bool capsuleVisibleToPartner = true,
  List<String> photos = const [],
  DateTime? deletedAt,
}) => MemoryEntry(
  id: id,
  day: day,
  authorId: author,
  kind: kind,
  visibility: visibility,
  body: body,
  title: title,
  revealDate: revealDate,
  capsuleVisibleToPartner: capsuleVisibleToPartner,
  photos: photos,
  createdAt: _today,
  deletedAt: deletedAt,
);

List<MemoryDocument> _index(
  List<MemoryEntry> entries, {
  List<Perspective> perspectives = const [],
  List<String> opened = const [],
}) => buildMemoryIndex(
  entries: entries,
  perspectives: perspectives,
  openedCapsuleIds: opened,
  today: _today,
  currentUserId: _me,
  localizeText: (text, _) => text,
  localizeTitle: (text, _) => text,
);

List<String> _ids(List<MemoryDocument> index, MemoryFilters filters) => [
  for (final document in searchMemories(index, filters, _me))
    document.entry?.id ?? 'perspective-${document.authorId}',
];

List<String> _find(List<MemoryDocument> index, String query) =>
    _ids(index, MemoryFilters(query: query));

void main() {
  group('diacritics', () {
    final index = _index([
      _entry('comma', body: 'Plimbare în oraș, țuică și mămăligă la țară'),
      _entry('cedilla', body: 'Şi ţara'),
      _entry('decomposed', body: 'bra\u0306nza\u0306'),
      _entry('plain', body: 'Mamaliga fara semne'),
    ]);

    test('matches accented text from an unaccented query', () {
      expect(_find(index, 'oras'), ['comma']);
      expect(_find(index, 'TUICA'), ['comma']);
      expect(_find(index, 'in oras'), ['comma']);
      expect(_find(index, 'si tara'), unorderedEquals(['comma', 'cedilla']));
      expect(_find(index, 'branza'), ['decomposed']);
    });

    test('matches unaccented text from an accented query', () {
      expect(_find(index, 'mămăligă'), unorderedEquals(['comma', 'plain']));
      expect(_find(index, 'fără'), ['plain']);
    });

    test('requires every word', () {
      expect(_find(index, 'oras semne'), isEmpty);
    });
  });

  group('visibility', () {
    final index = _index([
      _entry('mine-private', visibility: Visibility.private, body: 'secret'),
      _entry(
        'their-private',
        author: _partner,
        visibility: Visibility.private,
        body: 'secret',
      ),
      _entry('mine-sealed', visibility: Visibility.sealed, body: 'secret'),
      _entry(
        'their-sealed',
        day: '2026-05-01',
        author: _partner,
        visibility: Visibility.sealed,
        body: 'secret',
        photos: const ['photo'],
      ),
      _entry('their-shared', author: _partner, body: 'secret'),
      _entry('trashed', body: 'secret', deletedAt: _today),
    ]);

    test('words only match bodies the reader may read', () {
      expect(
        _find(index, 'secret'),
        unorderedEquals(['mine-private', 'mine-sealed', 'their-shared']),
      );
    });

    test('a partner sealed entry is listed without content or photos', () {
      expect(_ids(index, const MemoryFilters()), contains('their-sealed'));
      expect(_find(index, '2026-05-01'), ['their-sealed']);
      expect(_ids(index, const MemoryFilters(photosOnly: true)), isEmpty);
    });

    test('entries without an author stay readable by the owner', () {
      final legacy = _index([
        _entry(
          'legacy',
          author: '',
          visibility: Visibility.private,
          body: 'old',
        ),
      ]);

      expect(_ids(legacy, const MemoryFilters(query: 'old', mine: true)), [
        'legacy',
      ]);
    });

    test('entries of the local profile stay own after sign-in', () {
      final local = _index([
        _entry(
          'offline',
          author: localProfileId,
          visibility: Visibility.private,
          body: 'old',
        ),
      ]);

      expect(_find(local, 'old'), ['offline']);
    });

    test('partner private and trashed entries never appear', () {
      final ids = _ids(index, const MemoryFilters());

      expect(ids, isNot(contains('their-private')));
      expect(ids, isNot(contains('trashed')));
    });
  });

  group('capsules', () {
    MemoryEntry capsule(
      String id, {
      String author = _me,
      Visibility visibility = Visibility.shared,
      bool visibleToPartner = true,
      String revealDate = '2027-01-01',
    }) => _entry(
      id,
      author: author,
      kind: EntryKind.capsule,
      visibility: visibility,
      capsuleVisibleToPartner: visibleToPartner,
      revealDate: revealDate,
      body: 'surprise',
      photos: const ['photo'],
    );

    test('a locked capsule matches its date only', () {
      final index = _index([capsule('locked')]);

      expect(_find(index, 'surprise'), isEmpty);
      expect(_find(index, '2026-06'), ['locked']);
      expect(_ids(index, const MemoryFilters(photosOnly: true)), isEmpty);
    });

    test('a locked partner secret capsule does not exist', () {
      final index = _index([
        capsule(
          'secret',
          author: _partner,
          visibility: Visibility.secretCapsule,
          visibleToPartner: false,
        ),
        capsule('hidden-flag', author: _partner, visibleToPartner: false),
      ]);

      expect(index, isEmpty);
    });

    test('revealed and opened capsules are searchable', () {
      final index = _index(
        [
          capsule(
            'revealed',
            author: _partner,
            visibility: Visibility.secretCapsule,
            visibleToPartner: false,
            revealDate: '2026-12-12',
          ),
          capsule('opened'),
        ],
        opened: ['opened'],
      );

      expect(_find(index, 'surprise'), unorderedEquals(['revealed', 'opened']));
    });
  });

  group('perspectives', () {
    Perspective perspective(
      String author, {
      bool ready = false,
      bool revealedEarly = false,
    }) => Perspective(
      day: '2026-06-01',
      authorId: author,
      body: 'picnic',
      ready: ready,
      revealedEarly: revealedEarly,
    );

    List<String> found(List<Perspective> perspectives) =>
        _find(_index(const [], perspectives: perspectives), 'picnic');

    test('a sealed partner perspective stays unsearchable', () {
      expect(found([perspective(_partner, ready: true)]), isEmpty);
      expect(found([perspective(_me), perspective(_partner, ready: true)]), [
        'perspective-me',
      ]);
    });

    test('mutual readiness or an early reveal unlocks it', () {
      expect(
        found([
          perspective(_me, ready: true),
          perspective(_partner, ready: true),
        ]),
        hasLength(2),
      );
      expect(found([perspective(_partner, revealedEarly: true)]), [
        'perspective-partner',
      ]);
    });

    test('empty perspectives are not listed', () {
      final index = _index(
        const [],
        perspectives: const [
          Perspective(day: '2026-06-01', authorId: _me, ready: true),
        ],
      );

      expect(index, isEmpty);
    });

    test('the unfiltered feed lists entries only', () {
      final index = _index(const [], perspectives: [perspective(_me)]);

      expect(_ids(index, const MemoryFilters()), isEmpty);
      expect(_ids(index, const MemoryFilters(visibility: Visibility.sealed)), [
        'perspective-me',
      ]);
    });
  });

  group('filters', () {
    final index = _index([
      _entry('january', day: '2026-01-31', body: 'walk'),
      _entry('february', day: '2026-02-01', author: _partner, body: 'walk'),
      _entry('march', day: '2026-03-15', photos: const ['photo']),
      _entry(
        'milestone',
        day: '2026-04-01',
        kind: EntryKind.milestone,
        title: 'Aniversare',
      ),
    ]);

    test('date range includes both ends', () {
      expect(
        _ids(
          index,
          const MemoryFilters(fromDay: '2026-02-01', toDay: '2026-03-15'),
        ),
        ['march', 'february'],
      );
    });

    test('author, photos and milestones narrow the list', () {
      expect(_ids(index, const MemoryFilters(mine: false)), ['february']);
      expect(_ids(index, const MemoryFilters(mine: true)), hasLength(3));
      expect(_ids(index, const MemoryFilters(photosOnly: true)), ['march']);
      expect(_ids(index, const MemoryFilters(milestonesOnly: true)), [
        'milestone',
      ]);
    });

    test('filters combine with words', () {
      expect(_ids(index, const MemoryFilters(query: 'walk', mine: true)), [
        'january',
      ]);
    });
  });

  test('5,000 entries are indexed and searched quickly', () {
    final entries = [
      for (var i = 0; i < 5000; i++)
        _entry(
          'entry-$i',
          day: '2026-${(i % 12 + 1).toString().padLeft(2, '0')}-01',
          body: 'Plimbare lungă în oraș și cafea lângă râu. ' * 5 + 'nr $i',
        ),
    ];
    final watch = Stopwatch()..start();

    final results = _find(_index(entries), 'oras 4999');

    expect(watch.elapsedMilliseconds, lessThan(1000));
    expect(results, ['entry-4999']);
  });
}
