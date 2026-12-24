import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
