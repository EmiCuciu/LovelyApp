import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_channel.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/pick_zip.dart';
import 'package:lovely_app/core/restore_archive.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/data/sync/sync_providers.dart';
import 'package:lovely_app/ui/restore_button.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _entryId = '22222222-2222-4222-8222-222222222222';
const _partnerEntryId = '33333333-3333-4333-8333-333333333333';
const _partnerId = '77777777-7777-4777-8777-777777777777';
const _day = '2026-12-20';

final _created = DateTime.utc(2026, 12, 20);
final _now = DateTime.utc(2026, 12, 29);

RestoreArchive _archive({
  String authorId = localProfileId,
  String exportedBy = testUserId,
  DateTime? deletedAt,
}) {
  final data = AppData(
    profiles: const [
      Profile(id: localProfileId),
      Profile(id: _partnerId),
    ],
    entries: [
      MemoryEntry(
        id: _entryId,
        day: _day,
        authorId: authorId,
        body: 'From the export',
        createdAt: _created,
        deletedAt: deletedAt,
      ),
      MemoryEntry(
        id: _partnerEntryId,
        day: _day,
        authorId: _partnerId,
        body: 'Partner from the export',
        createdAt: _created,
      ),
    ],
  );
  final zip = Archive()
    ..addFile(
      ArchiveFile.bytes(
        'data.json',
        utf8.encode(buildExportData(data, exportedBy: exportedBy)),
      ),
    );
  return RestoreArchive.parse(InputMemoryStream(ZipEncoder().encodeBytes(zip)));
}

Future<(ProviderContainer, AppDatabase, FakeRemote, FakeConnectivity)>
_app() async {
  final db = await openMemoryDatabase(seed: const AppData());
  await db.delete(db.syncOperations).go();
  final remote = FakeRemote();
  final connectivity = FakeConnectivity();
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(const AppData()),
      clockProvider.overrideWithValue(() => _now),
      syncRemoteProvider.overrideWithValue(remote),
      connectivityMonitorProvider.overrideWithValue(connectivity),
    ],
  );
  addTearDown(container.dispose);
  return (container, db, remote, connectivity);
}

Future<void> _signIn(AppDatabase db) async {
  await SyncAccount(db).claimUser(testUserId);
  await confirmPairing(db);
}

Future<MemoryEntry?> _entry(AppDatabase db, String id) async =>
    (await EntriesRepository(db).byIds([id])).firstOrNull;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a signed-in restore is refused when the pull fails', () async {
    final (container, db, remote, connectivity) = await _app();
    await _signIn(db);
    final run = container.read(restoreRunnerProvider);
    final refused = throwsA(
      isA<RestoreException>().having(
        (e) => e.failure,
        'failure',
        RestoreFailure.notSynced,
      ),
    );

    connectivity.online = false;
    await expectLater(run(_archive(), mine: true), refused);
    connectivity.online = true;
    remote.currentSession = null;
    await expectLater(run(_archive(), mine: true), refused);

    expect(await _entry(db, _entryId), isNull);
  });

  test('an older export does not undo what the server has', () async {
    final (container, db, remote, _) = await _app();
    await _signIn(db);
    remote.rows[_entryId] = RemoteEntry(
      id: _entryId,
      authorId: testUserId,
      localDate: _day,
      createdAt: _created,
      updatedAt: _now,
      visibility: Visibility.private,
      body: 'Now private',
    );

    await container.read(restoreRunnerProvider)(_archive(), mine: true);

    final kept = (await _entry(db, _entryId))!;
    expect(kept.visibility, Visibility.private);
    expect(kept.body, 'Now private');
  });

  test('in the same space, the server decides on partner entries', () async {
    final (container, db, remote, _) = await _app();
    await _signIn(db);
    remote.remoteProfiles = const [Profile(id: _partnerId)];

    await container.read(restoreRunnerProvider)(_archive(), mine: true);

    expect(await _entry(db, _partnerEntryId), isNull);
    expect((await _entry(db, _entryId))!.authorId, localProfileId);
  });

  test('in a new space, partner entries are restored', () async {
    final (container, db, _, _) = await _app();
    await _signIn(db);

    await container.read(restoreRunnerProvider)(_archive(), mine: true);

    expect(
      (await _entry(db, _partnerEntryId))!.authorId,
      localPartnerProfileId,
    );
  });

  test('a device that never signed in restores without a pull', () async {
    final (container, db, remote, connectivity) = await _app();
    remote.currentSession = null;
    connectivity.online = false;

    await container.read(restoreRunnerProvider)(_archive(), mine: true);

    expect(await _entry(db, _entryId), isNotNull);
  });

  test('content under the account id is restored as your own', () async {
    final (container, db, _, _) = await _app();
    await _signIn(db);

    await container.read(restoreRunnerProvider)(
      _archive(authorId: testUserId, exportedBy: localProfileId),
      mine: false,
    );

    expect((await _entry(db, _entryId))!.authorId, localProfileId);
    expect(container.read(currentUserIdProvider), localProfileId);
  });

  test('a trashed entry keeps its photos', () async {
    final (container, db, remote, _) = await _app();
    remote.currentSession = null;
    final jpeg = base64Encode([0xff, 0xd8, 0xff, 1]);
    final zip = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'data.json',
          utf8.encode(
            buildExportData(
              AppData(
                entries: [
                  MemoryEntry(
                    id: _entryId,
                    day: _day,
                    authorId: localProfileId,
                    photos: [jpeg],
                    createdAt: _created,
                    deletedAt: _now,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

    await container.read(restoreRunnerProvider)(
      RestoreArchive.parse(InputMemoryStream(ZipEncoder().encodeBytes(zip))),
      mine: true,
    );

    final entry = (await _entry(db, _entryId))!;
    expect(entry.deletedAt, isNotNull);
    expect(entry.photos, [jpeg]);
  });

  test('the export names the account that made it', () async {
    SharedPreferences.setMockInitialValues({});
    final db = await openMemoryDatabase(seed: const AppData());
    await SyncAccount(db).claimUser(testUserId);
    late String content;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(const AppData()),
        exportSaverProvider.overrideWithValue((data, _, _) async {
          content = data;
          return 'lovely.zip';
        }),
      ],
    );
    addTearDown(container.dispose);

    await container.read(exportProgressProvider.notifier).run();

    expect((jsonDecode(content) as Map)['exportedBy'], testUserId);
  });

  group('demo content the user changed is not replaced', () {
    final seed = AppData.seed().entries.firstWhere((e) => e.bodyKey != null);
    final incoming = AppData(entries: [seed.copyWith(body: 'Older text')]);
    for (final (name, edit) in <(String, MemoryEntry)>[
      ('photo', seed.copyWith(photos: const ['aGk='])),
      ('visibility', seed.copyWith(visibility: Visibility.private)),
      ('trash', seed.copyWith(deletedAt: _now)),
    ]) {
      test('by $name', () async {
        final (container, db, remote, _) = await _app();
        remote.currentSession = null;
        await EntriesRepository(db).save(seed);
        await EntriesRepository(db).save(edit);
        final zip = Archive()
          ..addFile(
            ArchiveFile.bytes(
              'data.json',
              utf8.encode(buildExportData(incoming)),
            ),
          );

        final summary = await container.read(restoreRunnerProvider)(
          RestoreArchive.parse(
            InputMemoryStream(ZipEncoder().encodeBytes(zip)),
          ),
          mine: true,
        );

        expect(summary.added, 0);
        expect((await _entry(db, seed.id))!.body, seed.body);
      });
    }

    test('by marking a perspective differently', () async {
      final (container, db, remote, _) = await _app();
      remote.currentSession = null;
      final demo = AppData.seed().perspectives.first;
      await EntriesRepository(
        db,
      ).savePerspective(demo.copyWith(revealedEarly: true));
      final zip = Archive()
        ..addFile(
          ArchiveFile.bytes(
            'data.json',
            utf8.encode(
              buildExportData(
                AppData(
                  perspectives: [
                    Perspective(
                      day: demo.day,
                      authorId: localProfileId,
                      body: 'Older view',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

      final summary = await container.read(restoreRunnerProvider)(
        RestoreArchive.parse(InputMemoryStream(ZipEncoder().encodeBytes(zip))),
        mine: true,
      );

      expect(summary.skipped, 1);
    });
  });

  group('picking on Android', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    void answer(Future<Object?> Function(MethodCall call) handler) {
      messenger.setMockMethodCallHandler(exportChannel, handler);
      addTearDown(
        () => messenger.setMockMethodCallHandler(exportChannel, null),
      );
    }

    File copy(List<int> bytes) {
      final directory = Directory.systemTemp.createTempSync('lovely-restore');
      addTearDown(() => directory.deleteSync(recursive: true));
      return File('${directory.path}/restore.zip')..writeAsBytesSync(bytes);
    }

    final tooLarge = throwsA(
      isA<RestoreException>().having(
        (e) => e.failure,
        'failure',
        RestoreFailure.tooLarge,
      ),
    );

    test('reads the native copy from disk and removes it', () async {
      final file = copy(Uint8List(8));
      answer((call) async {
        expect(call.method, openDocumentMethod);
        expect(call.arguments, {'maxBytes': 100});
        return file.path;
      });

      final picked = (await pickZip(
        const RestoreLimits(maxArchiveBytes: 100),
      ))!;
      expect(picked.input.length, 8);
      await picked.close();

      expect(file.existsSync(), isFalse);
    });

    test('returns nothing when cancelled', () async {
      answer((call) async => null);

      expect(await pickZip(const RestoreLimits()), isNull);
    });

    test('refuses a copy over the limit and removes it', () async {
      final file = copy(Uint8List(8));
      answer((call) async => file.path);

      await expectLater(
        pickZip(const RestoreLimits(maxArchiveBytes: 4)),
        tooLarge,
      );
      expect(file.existsSync(), isFalse);
    });

    test('reports a file the native side found too large', () async {
      answer((call) async => throw PlatformException(code: 'too_large'));

      await expectLater(pickZip(const RestoreLimits()), tooLarge);
    });

    test('passes other native failures on', () async {
      answer((call) async => throw PlatformException(code: 'import_failed'));

      await expectLater(
        pickZip(const RestoreLimits()),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}
