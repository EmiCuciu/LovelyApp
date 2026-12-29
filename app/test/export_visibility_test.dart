import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_env.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';

final _today = DateTime(2026, 12, 12);

class _FixedToday extends TodayNotifier {
  @override
  DateTime build() => _today;
}

MemoryEntry _entry(
  String body, {
  String author = localPartnerProfileId,
  EntryKind kind = EntryKind.note,
  Visibility visibility = Visibility.shared,
  String? revealDate,
  DateTime? deletedAt,
}) => MemoryEntry(
  id: body,
  day: '2026-12-01',
  authorId: author,
  kind: kind,
  visibility: visibility,
  body: body,
  revealDate: revealDate,
  createdAt: _today,
  deletedAt: deletedAt,
);

void main() {
  test('the export holds only what the signed-in member may read', () {
    final data = AppData(
      entries: [
        _entry('their-private', visibility: Visibility.private),
        _entry(
          'their-binned',
          visibility: Visibility.private,
          deletedAt: _today,
        ),
        _entry('their-sealed', visibility: Visibility.sealed),
        _entry(
          'their-capsule',
          kind: EntryKind.capsule,
          revealDate: '2027-01-01',
        ),
        _entry('their-shared'),
        _entry(
          'their-revealed',
          kind: EntryKind.capsule,
          revealDate: '2026-12-01',
        ),
        _entry(
          'my-capsule',
          author: localProfileId,
          kind: EntryKind.capsule,
          revealDate: '2027-01-01',
        ),
        _entry(
          'my-private',
          author: localProfileId,
          visibility: Visibility.private,
        ),
      ],
      perspectives: const [
        Perspective(
          day: '2026-12-01',
          authorId: localPartnerProfileId,
          body: 'their-perspective',
          ready: true,
        ),
        Perspective(
          day: '2026-12-01',
          authorId: localProfileId,
          body: 'my-perspective',
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _today),
        todayProvider.overrideWith(_FixedToday.new),
      ],
    );
    addTearDown(container.dispose);

    final visible = container.read(exportDataProvider);
    final archive = ZipDecoder().decodeBytes(
      buildExportArchive(visible.encode(), visible),
    );

    for (final name in const ['data.json', 'journal.md']) {
      final text = utf8.decode(archive.findFile(name)!.content);
      for (final hidden in const [
        'their-private',
        'their-binned',
        'their-sealed',
        'their-capsule',
        'their-perspective',
      ]) {
        expect(text, isNot(contains(hidden)), reason: '$name $hidden');
      }
      for (final kept in const [
        'their-shared',
        'their-revealed',
        'my-capsule',
        'my-private',
        'my-perspective',
      ]) {
        expect(text, contains(kept), reason: '$name $kept');
      }
    }
  });

  test('data.json matches the documented schema and leaks no reference', () {
    final data = AppData(
      entries: [
        _entry('their-shared'),
        _entry('my-milestone', kind: EntryKind.milestone),
      ],
      profiles: const [Profile(id: localProfileId)],
      anniversaryDate: '2024-05-01',
      openedCapsules: const ['their-shared', 'hidden-capsule'],
      comments: [
        for (final entryId in const ['their-shared', 'hidden-capsule'])
          Comment(
            id: 'note on $entryId',
            entryId: entryId,
            authorId: localProfileId,
            body: 'body',
            createdAt: DateTime.utc(2026, 12, 12),
          ),
      ],
      dateIdeas: [
        DateIdea(
          id: 'idea',
          title: 'Picnic',
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      ],
      reactions: const [
        Reaction(entryId: 'their-shared', authorId: localProfileId),
        Reaction(entryId: 'hidden-capsule', authorId: localProfileId),
      ],
      covers: const {'2026-12-02': 'media:hidden-photo'},
    );
    final schema = jsonDecode(
      File('../docs/export-data.schema.json').readAsStringSync(),
    );

    final text = buildExportData(data);

    expect(_violations(jsonDecode(text), schema, r'$'), isEmpty);
    expect(text, isNot(contains('hidden-')));
  });

  test('the manifest version follows pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $appVersion'),
    );
  });
}

List<String> _violations(
  Object? value,
  Map<String, dynamic> schema,
  String at,
) {
  final types = [schema['type']].expand((type) => type is List ? type : [type]);
  final actual = switch (value) {
    null => 'null',
    bool() => 'boolean',
    int() => 'integer',
    String() => 'string',
    List() => 'array',
    Map() => 'object',
    _ => 'unknown',
  };
  if (!types.contains(actual)) return ['$at is $actual'];
  if (value is List) {
    return [
      for (final item in value)
        if (schema['items'] case final Map<String, dynamic> items)
          ..._violations(item, items, '$at[]'),
    ];
  }
  if (value is! Map) return const [];
  final properties = schema['properties'] as Map<String, dynamic>;
  return [
    for (final key in schema['required'] as List)
      if (!value.containsKey(key)) '$at.$key is absent',
    for (final MapEntry(:key, value: child) in value.entries)
      if (properties[key] case final Map<String, dynamic> property)
        ..._violations(child, property, '$at.$key')
      else
        '$at.$key is undocumented',
  ];
}
