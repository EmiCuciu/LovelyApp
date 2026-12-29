import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/pick_zip.dart';
import 'package:lovely_app/core/restore_archive.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/profiles_repository.dart';
import 'package:lovely_app/data/repositories/restore_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/restore_button.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _entryId = '22222222-2222-4222-8222-222222222222';
const _partnerEntryId = '33333333-3333-4333-8333-333333333333';
const _milestoneId = '44444444-4444-4444-8444-444444444444';
const _photoId = '55555555-5555-4555-8555-555555555555';
const _loosePhotoId = '66666666-6666-4666-8666-666666666666';
const _partnerId = '77777777-7777-4777-8777-777777777777';
const _day = '2026-12-20';
const _myCommentId = '88888888-8888-4888-8888-888888888888';
const _theirCommentId = '99999999-9999-4999-8999-999999999999';
const _ideaId = 'dddddddd-dddd-4ddd-8ddd-dddddddddddd';

final _jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 1, 2, 3]);
final _inline = base64Encode(_jpeg);
final _created = DateTime.utc(2026, 12, 20, 10);
final _now = DateTime.utc(2026, 12, 29);

MemoryEntry _entry({
  String id = _entryId,
  String authorId = localProfileId,
  String body = 'Mine',
  List<String>? photos,
  DateTime? deletedAt,
  String day = _day,
}) => MemoryEntry(
  id: id,
  day: day,
  authorId: authorId,
  body: body,
  photos: photos ?? [mediaRef(_photoId), _inline],
  createdAt: _created,
  deletedAt: deletedAt,
);

AppData _source() => AppData(
  profiles: const [Profile(id: localProfileId, displayName: 'Ana')],
  entries: [
    _entry(),
    _entry(
      id: _partnerEntryId,
      authorId: _partnerId,
      body: 'Theirs',
      photos: const [],
    ),
    MemoryEntry(
      id: _milestoneId,
      day: _day,
      kind: EntryKind.milestone,
      title: 'Trip',
      createdAt: _created,
    ),
  ],
  perspectives: const [
    Perspective(
      day: _day,
      authorId: localProfileId,
      body: 'My view',
      ready: true,
    ),
    Perspective(day: _day, authorId: _partnerId, body: 'Their view'),
  ],
  openedCapsules: const [_entryId],
  comments: [
    Comment(
      id: _myCommentId,
      entryId: _partnerEntryId,
      authorId: localProfileId,
      body: 'My comment',
      createdAt: _created,
    ),
    Comment(
      id: _theirCommentId,
      entryId: _entryId,
      authorId: _partnerId,
      body: 'Their comment',
      createdAt: _created,
    ),
  ],
  reactions: const [Reaction(entryId: _entryId, authorId: _partnerId)],
  dateIdeas: [
    DateIdea(
      id: _ideaId,
      title: 'Picnic',
      details: 'By the lake',
      plannedDate: _day,
      createdAt: _created,
    ),
  ],
  covers: {_day: mediaRef(_photoId)},
  moods: const {_day: 'calm'},
  locations: const {_day: 'Sinaia'},
  anniversaryDate: '2024-04-08',
  coupleTimezone: 'Europe/Bucharest',
);

Uint8List _zip(Map<String, List<int>> files) {
  final archive = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    archive.addFile(ArchiveFile.bytes(key, value));
  }
  return ZipEncoder().encodeBytes(archive);
}

Map<String, dynamic> _json([AppData? data]) =>
    jsonDecode(buildExportData(data ?? _source(), exportedBy: localProfileId))
        as Map<String, dynamic>;

Uint8List _export([Map<String, dynamic>? json]) => _zip({
  'data.json': utf8.encode(jsonEncode(json ?? _json())),
  'manifest.json': utf8.encode(jsonEncode({'schemaVersion': 1})),
  'media/$_day/$_entryId-$_photoId.jpg': _jpeg,
  'unattached/$_loosePhotoId.jpg': _jpeg,
});

Future<AppDatabase> _emptyDatabase() async {
  final db = await openMemoryDatabase(seed: const AppData());
  await db.delete(db.syncOperations).go();
  return db;
}

Future<RestoreSummary> _restore(
  AppDatabase db, {
  Uint8List? bytes,
  bool mine = true,
  String userId = localProfileId,
  bool live = false,
}) async {
  if (userId != localProfileId) await SyncAccount(db).claimUser(userId);
  return RestoreRepository(
    db,
  ).restore(_parse(bytes ?? _export()), mine: mine, live: live, now: _now);
}

RestoreArchive _parse(
  Uint8List bytes, {
  RestoreLimits limits = const RestoreLimits(),
}) => RestoreArchive.parse(InputMemoryStream(bytes), limits: limits);

PickedZip _picked([Uint8List? bytes]) =>
    (input: InputMemoryStream(bytes ?? _export()), close: () async {});

Future<Set<String>> _queued(AppDatabase db) async => {
  for (final op in await SyncQueueRepository(db).pending()) op.entityId,
};

Matcher _fails(RestoreFailure failure) => throwsA(
  isA<RestoreException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  test('export, wipe, import and export again gives the same data', () async {
    final db = await _emptyDatabase();
    await _restore(db);
    final first = (await loadAppData(db))!;
    final wiped = await _emptyDatabase();
    final content = buildExportData(first, exportedBy: localProfileId);

    await _restore(
      wiped,
      bytes: _zip({
        'data.json': utf8.encode(content),
        'media/$_day/$_entryId-$_photoId.jpg': _jpeg,
      }),
    );

    expect(
      jsonDecode(
        buildExportData(
          (await loadAppData(wiped))!,
          exportedBy: localProfileId,
        ),
      ),
      jsonDecode(content),
    );
  });

  test('a date idea is limited in code points', () {
    final json = _json();
    final idea = (json['dateIdeas'] as List).single as Map;

    idea['title'] = '\u{1F600}' * maxDateIdeaTitleLength;
    idea['details'] = '\u{1F600}' * maxDateIdeaDetailsLength;
    expect(_parse(_export(json)).dateIdeas, hasLength(1));

    idea['title'] = '\u{1F600}' * (maxDateIdeaTitleLength + 1);
    expect(() => _parse(_export(json)), _fails(RestoreFailure.invalid));
  });

  test('a comment is limited in code points', () {
    final json = _json();
    final comment = (json['comments'] as List).first as Map;

    comment['body'] = '\u{1F600}' * maxCommentLength;
    expect(_parse(_export(json)).comments, hasLength(2));

    comment['body'] = '\u{1F600}' * (maxCommentLength + 1);
    expect(() => _parse(_export(json)), _fails(RestoreFailure.invalid));
  });

  test('restores ids, photos, couple details and profile name', () async {
    final db = await _emptyDatabase();

    final summary = await _restore(db);

    expect(summary, (added: 6, skipped: 0, missingPhotos: 0));
    final data = (await loadAppData(db))!;
    final mine = data.entries.firstWhere((e) => e.id == _entryId);
    expect(mine.photos, [mediaRef(_photoId), _inline]);
    expect(data.covers[_day], mediaRef(_photoId));
    expect(data.moods, {_day: 'calm'});
    expect(data.locations, {_day: 'Sinaia'});
    expect(data.openedCapsules, [_entryId]);
    expect(data.anniversaryDate, '2024-04-08');
    expect(data.coupleTimezone, 'Europe/Bucharest');
    expect(data.profiles.single.displayName, 'Ana');
    expect(
      {for (final c in data.comments) c.body: c.authorId},
      {'My comment': localProfileId, 'Their comment': localPartnerProfileId},
    );
    expect(data.reactions.single.authorId, localPartnerProfileId);
    expect(data.dateIdeas.single.title, 'Picnic');
    expect(data.dateIdeas.single.plannedDate, _day);
    final queued = await _queued(db);
    expect(queued, isNot(contains(_myCommentId)));
    expect(queued, isNot(contains(_theirCommentId)));
    expect(
      await MediaLibrary(db).bytes(_photoId, MediaVariant.original),
      _jpeg,
    );
    expect(await MediaLibrary(db).unattachedRefs(), [mediaRef(_loosePhotoId)]);
  });

  test('importing twice creates no duplicates and changes nothing', () async {
    final db = await _emptyDatabase();
    await _restore(db);
    final before = (await loadAppData(db))!.encode();
    final queued = (await SyncQueueRepository(db).pending()).length;

    final summary = await _restore(db);

    expect(summary.added, 0);
    expect((await loadAppData(db))!.encode(), before);
    expect((await SyncQueueRepository(db).pending()).length, queued);
  });

  test('never overwrites an entry, perspective or anniversary', () async {
    final db = await _emptyDatabase();
    await _restore(db);
    final changed = _json();
    (changed['entries'] as List).first['body'] = 'Rewritten';
    (changed['perspectives'] as List).first['body'] = 'Rewritten';
    (changed['couple'] as Map)['anniversaryDate'] = '2000-01-01';

    await _restore(db, bytes: _export(changed));

    final data = (await loadAppData(db))!;
    expect(data.entries.firstWhere((e) => e.id == _entryId).body, 'Mine');
    expect(
      data.perspectives.firstWhere((p) => p.authorId == localProfileId).body,
      'My view',
    );
    expect(data.anniversaryDate, '2024-04-08');
  });

  test('partner content stays on the device as the partner\'s', () async {
    final db = await _emptyDatabase();

    await _restore(db);

    final data = (await loadAppData(db))!;
    final theirs = data.entries.firstWhere((e) => e.id == _partnerEntryId);
    expect(theirs.authorId, localPartnerProfileId);
    expect(await _queued(db), isNot(contains(_partnerEntryId)));
    final view = await (db.select(
      db.perspectives,
    )..where((t) => t.authorId.equals(localPartnerProfileId))).getSingle();
    expect(await _queued(db), isNot(contains(view.id)));
    expect(await _queued(db), contains(_entryId));
  });

  test('nothing from someone else\'s export is uploaded', () async {
    final db = await _emptyDatabase();

    await _restore(db, mine: false, userId: testUserId);

    expect(await _queued(db), isEmpty);
    final data = (await loadAppData(db))!;
    expect(
      data.entries.where((e) => e.authorId.isNotEmpty).map((e) => e.authorId),
      everyElement(localPartnerProfileId),
    );
    expect(data.anniversaryDate, isNull);
    expect(await MediaLibrary(db).unattachedRefs(), isEmpty);
  });

  test('a date idea is left to the server in the same live space', () async {
    final db = await _emptyDatabase();
    await ProfilesRepository(db).save(const Profile(id: _partnerId));
    await db.delete(db.syncOperations).go();
    final source = _source().copyWith(
      profiles: const [Profile(id: _partnerId)],
    );

    await _restore(
      db,
      bytes: _export(_json(source)),
      userId: testUserId,
      live: true,
    );

    expect((await loadAppData(db))!.dateIdeas, isEmpty);
    expect(await _queued(db), isNot(contains(_ideaId)));
  });

  test('a date idea from someone else stays on this device', () async {
    final db = await _emptyDatabase();

    await _restore(db, mine: false, userId: testUserId);

    expect((await loadAppData(db))!.dateIdeas.single.id, _ideaId);
    expect(await _queued(db), isNot(contains(_ideaId)));
  });

  test('content with the signed-in user\'s id is theirs', () async {
    final db = await _emptyDatabase();

    await _restore(db, mine: false, userId: _partnerId);

    final data = (await loadAppData(db))!;
    expect(
      data.entries.firstWhere((e) => e.id == _partnerEntryId).authorId,
      localProfileId,
    );
    expect(await _queued(db), contains(_partnerEntryId));
  });

  test('leaves out expired trash and the partner\'s trash', () async {
    final db = await _emptyDatabase();
    final data = _source().copyWith(
      entries: [
        _entry(deletedAt: _now.subtract(const Duration(days: 31))),
        _entry(id: _partnerEntryId, authorId: _partnerId, deletedAt: _now),
        _entry(id: _milestoneId, deletedAt: _now, photos: const []),
      ],
    );

    final summary = await _restore(db, bytes: _export(_json(data)));

    expect(summary.skipped, 2);
    expect((await loadAppData(db))!.entries.single.id, _milestoneId);
  });

  test('counts photos that are missing or not images', () async {
    final db = await _emptyDatabase();
    final data = _source().copyWith(
      entries: [
        _entry(
          photos: [
            mediaRef(_loosePhotoId),
            base64Encode([1, 2, 3]),
            'not base64!',
          ],
        ),
      ],
    );

    final summary = await _restore(db, bytes: _export(_json(data)));

    expect(summary.missingPhotos, 3);
  });

  test('a media id already in use gets a new one', () async {
    final db = await _emptyDatabase();
    await db
        .into(db.mediaAttachments)
        .insert(
          MediaAttachmentsCompanion.insert(
            id: _photoId,
            createdAt: _now,
            updatedAt: _now,
            coupleId: localCoupleId,
            syncState: const Value('detached'),
          ),
        );

    await _restore(db);

    final entry = (await loadAppData(
      db,
    ))!.entries.firstWhere((e) => e.id == _entryId);
    expect(entry.photos.first, isNot(mediaRef(_photoId)));
    expect(entry.photos, hasLength(2));
  });

  test('replaces untouched demo content with the edited export', () async {
    final db = await openMemoryDatabase(seed: AppData.seed());
    final seeded = AppData.seed().entries.firstWhere((e) => e.bodyKey != null);
    final data = AppData(
      profiles: const [Profile(id: localProfileId)],
      entries: [seeded.copyWith(body: 'Edited by us')],
      perspectives: const [
        Perspective(day: '2026-12-12', authorId: localProfileId, body: 'Real'),
      ],
    );

    await _restore(db, bytes: _export(_json(data)));

    final restored = (await loadAppData(db))!;
    expect(
      restored.entries.firstWhere((e) => e.id == seeded.id).body,
      'Edited by us',
    );
    expect(
      restored.perspectives
          .firstWhere((p) => p.authorId == localProfileId)
          .body,
      'Real',
    );
  });

  test('drops photo links the app did not create', () async {
    final db = await _emptyDatabase();
    final json = _json();
    (json['entries'] as List).first['photoUrls'] = ['https://evil.example/p'];

    await _restore(db, bytes: _export(json));

    expect(
      (await loadAppData(db))!.entries.expand((e) => e.photoUrls),
      isEmpty,
    );
  });

  test('refuses a newer schema version', () {
    expect(
      () => _parse(_export(_json()..['schemaVersion'] = 2)),
      _fails(RestoreFailure.newerVersion),
    );
    expect(
      () => _parse(
        _zip({
          'data.json': utf8.encode(jsonEncode(_json())),
          'manifest.json': utf8.encode('{"schemaVersion":2}'),
        }),
      ),
      _fails(RestoreFailure.newerVersion),
    );
  });

  test('refuses files that are not a valid export', () {
    Map<String, dynamic> broken(String key, Object? value) {
      final json = _json();
      (json['entries'] as List).first[key] = value;
      return json;
    }

    final data = utf8.encode(jsonEncode(_json()));
    for (final bytes in [
      Uint8List.fromList(utf8.encode('not a zip')),
      _zip({'other.txt': data}),
      _zip({'data.json': utf8.encode('{')}),
      _zip({'data.json': utf8.encode('[]')}),
      _zip({'data.json': data, '../evil': data}),
      _zip({'data.json': data, '/evil': data}),
      Uint8List.fromList(
        latin1.encode(
          latin1
              .decode(_zip({'data.json': data, 'a~evil': data}))
              .replaceAll('a~evil', r'a\evil'),
        ),
      ),
      _zip({'data.json': data, 'c:evil': data}),
      _export(_json()..['schemaVersion'] = 'one'),
      _export(_json()..remove('entries')),
      _export(broken('id', '')),
      _export(broken('id', 'a/b')),
      _export(broken('day', '2026-02-31')),
      _export(broken('kind', 'secret')),
      _export(broken('visibility', 'public')),
      _export(broken('recurrence', 'daily')),
      _export(broken('createdAt', 'yesterday')),
      _export(broken('photos', [1])),
      _export(broken('photos', ['media:../x'])),
    ]) {
      expect(() => _parse(bytes), _fails(RestoreFailure.invalid));
    }
  });

  test('refuses oversized archives, data and photos', () {
    for (final limits in const [
      RestoreLimits(maxArchiveBytes: 10),
      RestoreLimits(maxFiles: 1),
      RestoreLimits(maxDataBytes: 10),
      RestoreLimits(maxTotalBytes: 10),
    ]) {
      expect(
        () => _parse(_export(), limits: limits),
        _fails(RestoreFailure.tooLarge),
      );
    }
    final archive = _parse(
      _export(),
      limits: const RestoreLimits(maxPhotoBytes: 3),
    );
    expect(
      () => archive.photo('unattached/$_loosePhotoId'),
      _fails(RestoreFailure.tooLarge),
    );
    expect(
      () => archive.inlinePhoto('A' * 100),
      _fails(RestoreFailure.tooLarge),
    );
  });

  test('refuses a file that unpacks past its declared size', () {
    final bytes = _zip({'data.json': utf8.encode(' ' * 4096)});
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i + 4 < bytes.length; i++) {
      final signature = data.getUint32(i, Endian.little);
      if (signature == 0x04034b50) data.setUint32(i + 22, 8, Endian.little);
      if (signature == 0x02014b50) data.setUint32(i + 24, 8, Endian.little);
    }

    expect(() => _parse(bytes), _fails(RestoreFailure.invalid));
  });

  test('recognises the image formats the app exports', () {
    expect(isImage(_jpeg), isTrue);
    expect(isImage(Uint8List.fromList([0x89, 0x50, 0x4e, 0x47])), isTrue);
    expect(isImage(Uint8List.fromList('RIFF0000WEBP'.codeUnits)), isTrue);
    expect(isImage(Uint8List.fromList('0000ftyp'.codeUnits)), isTrue);
    expect(isImage(Uint8List.fromList([1])), isFalse);
  });

  group('restore button', () {
    Future<AppDatabase> show(
      WidgetTester tester,
      RestorePicker picker, {
      String locale = 'en',
    }) async {
      final db = await _emptyDatabase();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(const AppData()),
            clockProvider.overrideWithValue(() => _now),
            restorePickerProvider.overrideWithValue(picker),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: RestoreButton()),
          ),
        ),
      );
      await tester.tap(find.byType(OutlinedButton));
      await tester.pumpAndSettle();
      return db;
    }

    testWidgets('restores after asking whose export it is', (tester) async {
      final db = await show(tester, (_) async => _picked());

      await tester.tap(find.text('I made it'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Restored: 6.'), findsOneWidget);
      expect((await loadAppData(db))!.entries, hasLength(3));
    });

    testWidgets('imports someone else\'s export without queueing', (
      tester,
    ) async {
      final db = await show(tester, (_) async => _picked());

      await tester.tap(find.text('Someone else did'));
      await tester.pumpAndSettle();

      expect(await _queued(db), isEmpty);
    });

    testWidgets('cancelling changes nothing', (tester) async {
      final db = await show(tester, (_) async => _picked());

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect((await loadAppData(db))?.entries ?? const [], isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('does nothing when no file is picked', (tester) async {
      await show(tester, (_) async => null);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final (name, picker, message) in <(String, RestorePicker, String)>[
      (
        'invalid file',
        (_) async => _picked(Uint8List(3)),
        'This file is not a valid Lovely export.',
      ),
      (
        'large file',
        (_) async => throw const RestoreException(RestoreFailure.tooLarge),
        'This file is too large to restore.',
      ),
      (
        'newer export',
        (_) async => _picked(_export(_json()..['schemaVersion'] = 2)),
        'This export was made by a newer version of Lovely. '
            'Update the app first.',
      ),
      (
        'unreadable file',
        (_) async => throw StateError('read'),
        'Could not restore the export.',
      ),
    ]) {
      testWidgets('explains a $name', (tester) async {
        await show(tester, picker);

        expect(find.text(message), findsOneWidget);
      });
    }

    testWidgets('is translated to Romanian', (tester) async {
      await show(tester, (_) async => null, locale: 'ro');

      expect(find.text('Restaurează din export'), findsOneWidget);
    });
  });
}
