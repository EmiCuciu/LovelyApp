import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/storage_quota.dart';
import 'package:lovely_app/data/local/converters.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/media/media_config.dart';
import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/data/media/photo_processor.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/day_pages_repository.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/settings_repository.dart';
import 'package:lovely_app/data/repositories/storage_usage_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _entryId = 'eeeeeeee-0000-4000-8000-000000000001';

Uint8List _photo({
  int width = 2400,
  int height = 1800,
  int seed = 1,
  int orientation = 1,
}) {
  final random = Random(seed);
  final image = img.Image(width: width, height: height);
  for (final pixel in image) {
    final grain = random.nextInt(24);
    pixel
      ..r = (pixel.x * 255 ~/ width + grain) % 256
      ..g = (pixel.y * 255 ~/ height + grain) % 256
      ..b = ((pixel.x + pixel.y) ~/ 12 + grain) % 256;
  }
  image.exif.imageIfd.orientation = orientation;
  image.exif.exifIfd[0x9003] = img.IfdValueAscii('2025:05:01 12:30:00');
  image.exif.gpsIfd[0x0001] = img.IfdValueAscii('N');
  image.exif.gpsIfd[0x0002] = img.IfdValueRational(46, 1);
  return img.encodeJpg(image, quality: 95);
}

MemoryEntry _entry({
  List<String> photos = const [],
  Visibility visibility = Visibility.shared,
  DateTime? deletedAt,
}) => MemoryEntry(
  id: _entryId,
  day: '2026-12-12',
  authorId: localProfileId,
  body: 'hello',
  visibility: visibility,
  photos: photos,
  createdAt: DateTime.utc(2026, 12, 12),
  deletedAt: deletedAt,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late FakeRemote remote;
  late FakeConnectivity connectivity;
  late EntriesRepository entries;
  late MediaLibrary library;
  late DateTime now;
  late Uint8List source;

  setUpAll(() => source = _photo());

  setUp(() async {
    db = await openMemoryDatabase();
    await confirmPairing(db);
    remote = FakeRemote();
    connectivity = FakeConnectivity();
    entries = EntriesRepository(db);
    library = MediaLibrary(db, remote: remote);
    now = DateTime.utc(2026, 12, 24, 12);
  });

  SyncEngine engineFor(AppDatabase database, MediaLibrary media) {
    final engine = SyncEngine(
      database: database,
      remote: remote,
      connectivity: connectivity,
      clock: () => now,
      random: Random(1),
      media: media,
    );
    addTearDown(engine.dispose);
    return engine;
  }

  Future<MediaAttachmentRow> photoRow() =>
      db.select(db.mediaAttachments).getSingle();

  Future<Set<String>> variants(AppDatabase database) async => {
    for (final blob in await database.select(database.mediaBlobs).get())
      blob.variant,
  };

  Future<String> addPhoto() async {
    final ref = await library.ingest(source);
    await entries.save(_entry(photos: [ref]));
    return mediaIdOf(ref)!;
  }

  Iterable<MediaUpsert> uploads() => remote.attempts.whereType<MediaUpsert>();

  group('day header photo', () {
    Future<String> chooseCover() async {
      final id = await addPhoto();
      await DayPagesRepository(db).setCover('2026-12-12', mediaRef(id));
      return id;
    }

    Iterable<DayCoverUpsert> coverPushes() =>
        remote.attempts.whereType<DayCoverUpsert>();

    test('is pushed after its photo', () async {
      final id = await chooseCover();

      await engineFor(db, library).push();

      expect(
        remote.attempts.indexWhere((m) => m is DayCoverUpsert),
        greaterThan(remote.attempts.indexWhere((m) => m is MediaUpsert)),
      );
      expect(coverPushes().single.id, '2026-12-12');
      expect(coverPushes().single.mediaId, id);
      expect(await SyncQueueRepository(db).pending(), isEmpty);
    });

    test('waits while its photo is not uploaded', () async {
      await chooseCover();
      await SettingsRepository(
        db,
      ).setWifiOnlyUploads(true, const AppSettings());
      connectivity.unmetered = false;
      final engine = engineFor(db, library);

      await engine.push();
      expect(coverPushes(), isEmpty);

      connectivity.unmetered = true;
      await engine.push();
      expect(coverPushes(), hasLength(1));
    });

    test('is not sent for a photo the server never gets', () async {
      await entries.save(_entry(photos: ['https://example.test/a.jpg']));
      await SyncQueueRepository(db).discard(EntriesRepository.mediaEntityType);
      await DayPagesRepository(
        db,
      ).setCover('2026-12-12', 'https://example.test/a.jpg');

      await engineFor(db, library).push();

      expect(coverPushes(), isEmpty);
      expect(await SyncQueueRepository(db).pending(), isEmpty);
    });

    test('reaches another device, even before the photo is visible', () async {
      final id = await chooseCover();
      await engineFor(db, library).push();
      final other = await openMemoryDatabase();
      await confirmPairing(other);
      remote.rows[_entryId] = RemoteEntry(
        id: _entryId,
        authorId: testUserId,
        localDate: '2026-12-12',
        createdAt: now,
        updatedAt: now,
      );
      final hidden = remote.remoteMedia.remove(id)!;
      final engine = engineFor(other, MediaLibrary(other, remote: remote));
      final days = DayPagesRepository(other);

      await engine.pull();
      expect(await days.covers(), isEmpty);

      remote.remoteMedia[id] = hidden;
      await engine.pull();
      expect(await days.covers(), {'2026-12-12': mediaRef(id)});
    });

    test('a queued choice is not overwritten by a pull', () async {
      final id = await chooseCover();
      remote.remoteCovers['2026-12-12'] = const RemoteDayCover(
        id: '2026-12-12',
        localDate: '2026-12-12',
        mediaId: 'eeeeeeee-0000-4000-8000-000000000009',
      );
      remote.before = (mutation) async {
        if (mutation is DayCoverUpsert) {
          throw const AppException(AppErrorCode.unknown);
        }
      };

      await engineFor(db, library).pull();

      expect((await db.select(db.dayPages).getSingle()).coverMediaId, id);
    });
  });

  group('processing', () {
    test('strips location and keeps the capture time and size', () async {
      final photo = await const PhotoProcessor().process(source);

      for (final bytes in [photo.display, photo.thumb]) {
        final exif = img.decodeJpgExif(bytes);
        expect(exif?.gpsIfd.isEmpty ?? true, isTrue);
        expect(exif?.exifIfd.isEmpty ?? true, isTrue);
      }
      expect((photo.width, photo.height), (2400, 1800));
      expect(photo.takenAt, DateTime(2025, 5, 1, 12, 30).toUtc());
      final display = img.decodeJpg(photo.display)!;
      final thumb = img.decodeJpg(photo.thumb)!;
      expect((display.width, display.height), (1600, 1200));
      expect((thumb.width, thumb.height), (320, 240));
      printOnFailure('display ${photo.display.length}');
      expect(
        photo.display.length + photo.thumb.length,
        lessThan(const MediaConfig().derivativeBudget),
      );
    });

    test('applies the camera orientation before resizing', () async {
      final photo = await const PhotoProcessor().process(
        _photo(width: 2000, height: 1000, orientation: 6),
      );

      final display = img.decodeJpg(photo.display)!;
      expect((display.width, display.height), (800, 1600));
      expect((photo.width, photo.height), (1000, 2000));
    });

    test('rejects a file that is not an image', () async {
      await expectLater(
        library.ingest(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<AppException>()),
      );
      expect(await db.select(db.mediaAttachments).get(), isEmpty);
    });
  });

  test('a picked photo is kept whole and deduplicated by checksum', () async {
    final ref = await library.ingest(source);
    final again = await library.ingest(source, attached: [ref]);

    expect(again, ref);
    expect(await variants(db), {'original', 'display', 'thumb'});
    expect(await library.bytes(mediaIdOf(ref)!, MediaVariant.original), source);
    expect((await photoRow()).checksum, hasLength(64));
  });

  test('a saved photo is listed on its entry and queued for upload', () async {
    final id = await addPhoto();

    expect((await entries.all()).single.photos, [mediaRef(id)]);
    final operations = await SyncQueueRepository(db).pending();
    expect(
      operations.map((operation) => operation.entityType),
      contains(EntriesRepository.mediaEntityType),
    );
  });

  test('pruning drops only photos that were never attached', () async {
    final kept = await addPhoto();
    await library.ingest(_photo(width: 40, height: 40, seed: 2));

    await library.prune();

    expect((await photoRow()).id, kept);
    expect(
      (await db.select(db.mediaBlobs).get()).map((blob) => blob.mediaId),
      everyElement(kept),
    );
  });

  test('an upload cut off by airplane mode completes once', () async {
    final id = await addPhoto();
    remote.before = (mutation) async {
      if (mutation is! MediaUpsert) return;
      connectivity.online = false;
      throw const AppException(AppErrorCode.unknown);
    };
    final engine = engineFor(db, library);

    await engine.push();

    expect((await photoRow()).storagePath, isNull);
    expect(remote.objects, isEmpty);
    expect(
      (await loadSyncOverview(db, const {})).entries[_entryId],
      SyncItemState.savedOnDevice,
    );

    remote.before = null;
    connectivity.online = true;
    await engine.resume();

    final row = await photoRow();
    expect(row.storagePath, '$testCoupleId/$testUserId/$id/display.jpg');
    expect(row.thumbPath, '$testCoupleId/$testUserId/$id/thumb.jpg');
    expect(remote.objects.keys, {row.storagePath, row.thumbPath});
    expect(remote.remoteMedia.keys, [id]);
    expect(
      (await loadSyncOverview(db, const {})).entries[_entryId],
      SyncItemState.synced,
    );
    expect(await variants(db), contains('original'));

    final sent = uploads().length;
    await engine.resume();
    expect(uploads(), hasLength(sent));
  });

  test('the entry reaches the server before its photo', () async {
    await addPhoto();

    await engineFor(db, library).push();

    expect(remote.attempts.map((mutation) => mutation.runtimeType), [
      EntryUpsert,
      MediaUpsert,
    ]);
  });

  test('a photo waits while its entry cannot be pushed', () async {
    await addPhoto();
    remote.before = (_) async => throw const AppException(AppErrorCode.unknown);

    await engineFor(db, library).push();

    expect(uploads(), isEmpty);
  });

  test('Wi-Fi only holds uploads until the network allows them', () async {
    await SettingsRepository(db).setWifiOnlyUploads(true, const AppSettings());
    connectivity.unmetered = false;
    await addPhoto();
    final engine = engineFor(db, library);

    await engine.push();

    expect(remote.server, contains(_entryId));
    expect(uploads(), isEmpty);

    connectivity.unmetered = true;
    await engine.resume();

    expect(uploads(), hasLength(1));
  });

  test('a description change is sent without the files again', () async {
    final id = await addPhoto();
    final engine = engineFor(db, library);
    await engine.push();

    await library.describe(id, 'Us by the lake');
    await engine.push();

    expect(uploads().last.files, isNull);
    expect(remote.remoteMedia[id]!.description, 'Us by the lake');
    expect(remote.objects, hasLength(2));
  });

  test('a photo saved before derivatives existed still uploads', () async {
    await entries.save(_entry(photos: [base64Encode(source)]));

    await engineFor(db, library).push();

    final row = await photoRow();
    expect(row.storagePath, isNotNull);
    expect(row.localBase64, base64Encode(source));
    expect(row.checksum, hasLength(64));
  });

  test('removing a photo deletes it here and on the server', () async {
    final id = await addPhoto();
    final engine = engineFor(db, library);
    await engine.push();

    await entries.save(_entry());
    await engine.push();

    expect(await db.select(db.mediaBlobs).get(), isEmpty);
    expect(remote.attempts.whereType<MediaDelete>().single.id, id);
    expect(remote.remoteMedia, isEmpty);
  });

  test('trashing an entry keeps its photos', () async {
    final id = await addPhoto();

    await entries.save(_entry(deletedAt: now));

    expect((await photoRow()).id, id);
  });

  test('deleting forever removes the server photos', () async {
    await addPhoto();
    final engine = engineFor(db, library);
    await engine.push();

    await entries.deleteForever(_entryId);
    await engine.push();

    final delete = remote.attempts.whereType<MediaDelete>().single;
    expect(delete.expiredEntryId, isNull);
  });

  test('expired trash deletes photos only if the purge holds', () async {
    await addPhoto();
    final engine = engineFor(db, library);
    await engine.push();
    await entries.save(_entry(deletedAt: DateTime.utc(2026, 1, 1)));
    await engine.push();

    await entries.purgeTrash(now);
    await engine.push();

    expect(
      remote.attempts.whereType<MediaDelete>().single.expiredEntryId,
      _entryId,
    );
  });

  group('pull', () {
    late String id;

    setUp(() async {
      id = await addPhoto();
      await engineFor(db, library).push();
      remote.rows[_entryId] = RemoteEntry(
        id: _entryId,
        authorId: testUserId,
        localDate: '2026-12-12',
        body: 'hello',
        createdAt: DateTime.utc(2026, 12, 12),
        updatedAt: DateTime.utc(2026, 12, 13),
      );
    });

    Future<(AppDatabase, MediaLibrary, SyncEngine)> reinstall({
      MediaConfig config = const MediaConfig(),
    }) async {
      final fresh = await openMemoryDatabase();
      await confirmPairing(fresh);
      final media = MediaLibrary(fresh, remote: remote, config: config);
      final engine = engineFor(fresh, media);
      await engine.pull();
      return (fresh, media, engine);
    }

    test('restores photos, thumbnails first and display on demand', () async {
      final (fresh, media, _) = await reinstall();

      final entry = (await EntriesRepository(fresh).all()).single;
      expect(entry.photos, [mediaRef(id)]);
      expect(remote.downloads, isEmpty);

      expect(await media.prefetchThumbnails(), isTrue);
      expect(remote.downloads.single, endsWith('thumb.jpg'));

      expect(await media.bytes(id, MediaVariant.display), isNotNull);
      await media.bytes(id, MediaVariant.display);
      expect(remote.downloads, hasLength(2));
      expect(await variants(fresh), {'thumb', 'display'});
    });

    test('a pulled photo survives an edit of its entry', () async {
      final (fresh, _, _) = await reinstall();
      final repository = EntriesRepository(fresh);
      final entry = (await repository.all()).single;

      await repository.save(entry.copyWith(body: 'edited'));

      expect((await fresh.select(fresh.mediaAttachments).getSingle()).id, id);
    });

    test('a photo removed elsewhere is removed here', () async {
      final (fresh, _, engine) = await reinstall();
      remote.remoteMedia.clear();

      await engine.pull();

      expect(await fresh.select(fresh.mediaAttachments).get(), isEmpty);
    });

    test('the device that took a photo never loses the original', () async {
      remote.remoteMedia.clear();

      await engineFor(db, library).pull();
      await library.prune();

      expect((await entries.all()).single.photos, isEmpty);
      expect(await library.unattachedRefs(), [mediaRef(id)]);
      expect(await library.bytes(id, MediaVariant.original), source);
    });

    test('the cache stays under its limit', () async {
      final (fresh, media, _) = await reinstall(
        config: const MediaConfig(cacheLimit: 1),
      );
      await media.bytes(id, MediaVariant.thumb);
      await media.bytes(id, MediaVariant.display);

      expect(await variants(fresh), {'thumb', 'display'});

      await fresh
          .into(fresh.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'other',
              createdAt: now,
              updatedAt: now,
              coupleId: localCoupleId,
              entryId: const Value(_entryId),
              storagePath: const Value('other/display.jpg'),
            ),
          );
      remote.objects['other/display.jpg'] = Uint8List.fromList([1, 2, 3]);
      await media.bytes('other', MediaVariant.display);

      expect(
        (await fresh.select(fresh.mediaBlobs).get()).map((b) => b.mediaId),
        ['other'],
      );
    });

    test('signing out clears the cache but never an original', () async {
      final (fresh, media, engine) = await reinstall();
      await media.bytes(id, MediaVariant.display);
      remote.currentSession = null;

      await engine.pull();
      expect(await variants(fresh), isEmpty);

      final own = engineFor(db, library);
      await own.pull();
      expect(await variants(db), {'original'});
    });
  });

  test('the export carries the original of every photo', () async {
    final id = await addPhoto();
    final data = AppData(entries: await entries.all());

    final files = await buildMediaFiles(
      data,
      ExportMedia(load: library.exportBytes),
    ).toList();

    expect(files.map((file) => file.name), [
      'media/2026-12-12/$_entryId-$id.jpg',
      'manifest.json',
    ]);
    expect(files.first.content, source);
  });

  test('a cancelled export stops and a retry packs every photo', () async {
    final id = await addPhoto();
    final data = AppData(
      entries: [
        _entry(photos: [mediaRef(id), mediaRef('gone')]),
      ],
    );
    var cancelled = false;
    final progress = <(int, int)>[];

    await expectLater(
      buildMediaFiles(
        data,
        ExportMedia(
          load: library.exportBytes,
          onProgress: (done, total) {
            progress.add((done, total));
            cancelled = true;
          },
          isCancelled: () => cancelled,
        ),
      ).toList(),
      throwsA(isA<ExportCancelled>()),
    );
    final retried = await buildMediaFiles(
      data,
      ExportMedia(load: library.exportBytes),
    ).toList();

    expect(progress, [(0, 2)]);
    expect(retried.first.content, source);
  });

  test('a missing photo is listed and does not stop the export', () async {
    final id = await addPhoto();
    final data = AppData(
      entries: [
        _entry(photos: [mediaRef('gone'), mediaRef(id)]),
      ],
    );
    var missing = 0;

    final files = await buildMediaFiles(
      data,
      ExportMedia(load: library.exportBytes, onMissing: (n) => missing = n),
    ).toList();

    expect(missing, 1);
    expect(files.map((file) => file.name), [
      'media/2026-12-12/$_entryId-$id.jpg',
      'manifest.json',
    ]);
    expect(
      utf8.decode(files.last.content),
      contains('media/2026-12-12/$_entryId-gone'),
    );
  });

  test('an offline export falls back to the cached thumbnail', () async {
    await db
        .into(db.mediaAttachments)
        .insert(
          MediaAttachmentsCompanion.insert(
            id: 'theirs',
            createdAt: now,
            updatedAt: now,
            coupleId: localCoupleId,
            entryId: const Value(_entryId),
            storagePath: const Value('a/display.jpg'),
            thumbPath: const Value('a/thumb.jpg'),
          ),
        );
    remote.objects['a/thumb.jpg'] = Uint8List.fromList([7]);
    await library.bytes('theirs', MediaVariant.thumb);
    remote.objects.clear();

    expect(await library.exportBytes(mediaRef('theirs')), [7]);
  });

  test('one failed thumbnail does not stop the others', () async {
    for (final id in ['a', 'b']) {
      await db
          .into(db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: id,
              createdAt: now,
              updatedAt: now,
              coupleId: localCoupleId,
              thumbPath: Value('$id/thumb.jpg'),
            ),
          );
    }
    remote.objects['b/thumb.jpg'] = Uint8List.fromList([1]);

    expect(await library.prefetchThumbnails(), isTrue);
    expect(remote.downloads, ['a/thumb.jpg', 'b/thumb.jpg']);
  });

  group('photos on a partner entry', () {
    const partner = '22222222-2222-4222-8222-222222222222';

    Future<String> onPartnerEntry({bool uploaded = true}) async {
      final id = await addPhoto();
      if (uploaded) await engineFor(db, library).push();
      await (db.update(db.memoryEntries)..where((t) => t.id.equals(_entryId)))
          .write(const MemoryEntriesCompanion(authorId: Value(partner)));
      return id;
    }

    Future<void> expectDetached(String id) async {
      await library.prune();
      expect(await library.unattachedRefs(), [mediaRef(id)]);
      expect(await library.bytes(id, MediaVariant.original), source);
      final files = await buildMediaFiles(
        const AppData(),
        ExportMedia(
          load: library.exportBytes,
          unattached: await library.unattachedRefs(),
        ),
      ).toList();
      expect(files.first.name, 'unattached/$id.jpg');
    }

    test('are detached when the entry is hidden', () async {
      final id = await onPartnerEntry();

      await engineFor(db, library).pull();

      expect(await entries.all(), isEmpty);
      await expectDetached(id);
    });

    test('are detached when the entry is purged', () async {
      final id = await onPartnerEntry();
      remote.rows[_entryId] = RemoteEntry(
        id: _entryId,
        authorId: partner,
        localDate: '2026-12-12',
        createdAt: DateTime.utc(2026, 12, 12),
        updatedAt: DateTime.utc(2027),
        purgedAt: DateTime.utc(2027),
      );

      await engineFor(db, library).pull();

      expect(await entries.all(), isEmpty);
      await expectDetached(id);
    });

    test('are detached when their trash expires here', () async {
      final id = await onPartnerEntry();

      await entries.deleteForever(_entryId);
      await engineFor(db, library).push();

      expect(remote.attempts.whereType<MediaDelete>(), isEmpty);
      await expectDetached(id);
    });

    test('stay detached when the upload was still queued', () async {
      final id = await onPartnerEntry(uploaded: false);
      await entries.removeRows(_entryId);

      await engineFor(db, library).push();

      await expectDetached(id);
    });
  });

  test('deleting my own entry forever deletes the original', () async {
    await addPhoto();

    await entries.deleteForever(_entryId);
    await library.prune();

    expect(await db.select(db.mediaBlobs).get(), isEmpty);
    expect(await library.unattachedRefs(), isEmpty);
  });

  test('photo descriptions are part of data.json', () async {
    final id = await addPhoto();
    await library.describe(id, 'Lake');

    final content = withPhotoDescriptions(
      '{"version":1}',
      await library.descriptionsOf([mediaRef(id)]),
    );

    expect(jsonDecode(content), {
      'version': 1,
      'photoDescriptions': {mediaRef(id): 'Lake'},
    });
  });

  test('uploaded bytes are counted per attachment', () async {
    await addPhoto();

    await engineFor(db, library).push();

    final sent = remote.objects.values.fold<int>(0, (n, b) => n + b.length);
    expect((await StorageUsageRepository(db).read()).uploadedBytes, sent);
  });

  test('a full quota holds the upload and keeps the original', () async {
    final id = await addPhoto();
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: connectivity,
      media: library,
      quota: const StorageQuota(limitBytes: 100, warningBytes: 50),
    );
    addTearDown(engine.dispose);

    await engine.push();

    expect(remote.server, contains(_entryId));
    expect(uploads(), isEmpty);
    final overview = await loadSyncOverview(db, const {});
    expect(overview.entries[_entryId], SyncItemState.needsAttention);
    expect(overview.failure, AppErrorCode.storageFull);
    expect(await library.bytes(id, MediaVariant.original), source);
  });

  test('an uploaded state is stored as synced', () async {
    await addPhoto();

    await engineFor(db, library).push();

    expect((await photoRow()).syncState, SyncStates.synced);
  });
}
