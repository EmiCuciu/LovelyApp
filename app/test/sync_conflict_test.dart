import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/repositories/text_versions_repository.dart';
import 'package:lovely_app/data/sync/conflict_keeper.dart';
import 'package:lovely_app/data/sync/conflict_resolver.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/text_versions_screen.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _id = 'eeeeeeee-0000-4000-8000-000000000001';
const _other = 'eeeeeeee-0000-4000-8000-000000000002';

/// Applies the revision rules of `0018_text_revisions.sql`.
class RevisionRemote extends FakeRemote {
  var _clock = DateTime.utc(2026, 12, 20);

  DateTime _tick() => _clock = _clock.add(const Duration(minutes: 1));

  void _refuseStale(bool stale, int? base) {
    if (stale && base != null) {
      throw const AppException(AppErrorCode.revisionConflict);
    }
  }

  @override
  Future<PushRevisions> push(PushMutation mutation, SyncSession session) async {
    attempts.add(mutation);
    await before?.call(mutation);
    final row = rows[mutation.id];
    final revision = row?.revision ?? 0;
    switch (mutation) {
      case EntryUpsert():
        final changed =
            row == null ||
            row.body != mutation.body ||
            row.title != mutation.title;
        _refuseStale(
          row != null && changed && revision != mutation.baseRevision,
          mutation.baseRevision,
        );
        return _store(
          mutation.id,
          body: mutation.body,
          title: mutation.title,
          visibility: mutation.visibility,
          deletedAt: mutation.deletedAt,
          revision: changed ? revision + 1 : revision,
        );
      case PerspectiveUpsert():
        final changed = row?.body != mutation.body;
        _refuseStale(
          row != null && changed && revision != mutation.baseRevision,
          mutation.baseRevision,
        );
        return _store(
          mutation.id,
          body: mutation.body,
          kind: 'perspective',
          revision: changed ? revision + 1 : revision,
        );
      case EntryPurge():
        _refuseStale(
          row != null &&
              row.purgedAt == null &&
              revision != mutation.baseRevision,
          mutation.baseRevision,
        );
        _store(
          mutation.id,
          purgedAt: _tick(),
          deletedAt: _clock,
          revision: revision,
        );
      case MilestoneUpsert():
        final stored = remoteMilestones[mutation.id];
        final current = stored?.revision ?? 0;
        final title = mutation.deletedAt == null ? mutation.title : '';
        final changed = title.isNotEmpty && title != stored?.title;
        _refuseStale(
          stored != null &&
              stored.title.isNotEmpty &&
              stored.title != title &&
              current != mutation.baseRevision,
          mutation.baseRevision,
        );
        remoteMilestones[mutation.id] = RemoteMilestone(
          id: mutation.id,
          title: title,
          localDate: mutation.localDate,
          createdAt: mutation.createdAt,
          updatedAt: _tick(),
          deletedAt: mutation.deletedAt,
          revision: changed ? current + 1 : current,
        );
        return PushRevisions(title: remoteMilestones[mutation.id]!.revision);
      default:
    }
    return const PushRevisions();
  }

  PushRevisions _store(
    String id, {
    required int revision,
    String body = '',
    String title = '',
    String kind = 'memory',
    DateTime? deletedAt,
    DateTime? purgedAt,
    Visibility? visibility,
  }) {
    rows[id] = RemoteEntry(
      id: id,
      authorId: testUserId,
      localDate: '2026-12-12',
      createdAt: DateTime.utc(2026, 12, 12),
      updatedAt: _tick(),
      kind: kind,
      visibility:
          visibility ??
          (kind == 'perspective' ? Visibility.sealed : Visibility.shared),
      body: purgedAt == null ? body : null,
      title: title,
      deletedAt: deletedAt,
      purgedAt: purgedAt,
      revision: revision,
    );
    return PushRevisions(text: revision);
  }
}

class Device {
  Device(this.db, RevisionRemote remote)
    : entries = EntriesRepository(db),
      versions = TextVersionsRepository(db),
      engine = SyncEngine(
        database: db,
        remote: remote,
        connectivity: FakeConnectivity(),
      );

  final AppDatabase db;
  final EntriesRepository entries;
  final TextVersionsRepository versions;
  final SyncEngine engine;

  Future<void> sync() => engine.pull();

  Future<MemoryEntry?> entry([String id = _id]) async =>
      (await entries.byIds([id])).firstOrNull;

  Future<void> write(
    String body, {
    String id = _id,
    DateTime? deletedAt,
  }) async {
    final current = await entry(id);
    await entries.save(
      MemoryEntry.fromJson({
        ...(current ??
                MemoryEntry(
                  id: id,
                  day: '2026-12-12',
                  authorId: testUserId,
                  createdAt: DateTime.utc(2026, 12, 12),
                ))
            .toJson(),
        'body': body,
        'deletedAt': deletedAt?.toIso8601String(),
      }),
    );
  }

  Future<void> trash() async =>
      write((await entry())!.body, deletedAt: DateTime.now().toUtc());

  Future<List<TextVersionRow>> kept(TextVersionKind kind) async => [
    for (final row in await db.select(db.textVersions).get())
      if (row.kind == kind.name) row,
  ];

  Future<bool> holds(String body) async =>
      (await entry())?.body == body ||
      (await db.select(db.textVersions).get()).any((row) => row.body == body);
}

void main() {
  late RevisionRemote remote;
  late Device first;
  late Device second;

  Future<Device> device() async {
    final db = await openMemoryDatabase();
    await confirmPairing(db);
    final created = Device(db, remote);
    addTearDown(created.engine.dispose);
    return created;
  }

  setUp(() async {
    remote = RevisionRemote();
    first = await device();
    second = await device();
    await first.write('start');
    await first.sync();
    await second.sync();
  });

  test('edit then edit keeps the server text and a copy', () async {
    await first.write('from first');
    await second.write('from second');

    await first.sync();
    await second.sync();

    expect((await second.entry())!.body, 'from first');
    final copy = (await second.kept(TextVersionKind.conflict)).single;
    expect(copy.body, 'from second');
    expect(await SyncQueueRepository(second.db).pending(), isEmpty);
    expect(await second.kept(TextVersionKind.notice), isEmpty);
  });

  for (final (choice, expected) in [
    (ConflictChoice.mine, 'from second'),
    (ConflictChoice.theirs, 'from first'),
    (ConflictChoice.both, 'from first\n\nfrom second'),
  ]) {
    test('resolving with ${choice.name} reaches both devices', () async {
      await first.write('from first');
      await second.write('from second');
      await first.sync();
      await second.sync();

      await ConflictResolver(
        second.db,
      ).resolve((await second.kept(TextVersionKind.conflict)).single, choice);
      await second.sync();
      await first.sync();

      expect((await first.entry())!.body, expected);
      expect((await second.entry())!.body, expected);
      expect(await second.kept(TextVersionKind.conflict), isEmpty);
      expect(await second.holds('from first'), isTrue);
    });
  }

  Future<void> makePrivate(Device device, String body) async {
    final current = (await device.entry())!;
    await device.entries.save(
      MemoryEntry.fromJson({
        ...current.toJson(),
        'body': body,
        'visibility': Visibility.private.name,
      }),
    );
  }

  for (final choice in ConflictChoice.values) {
    test('private survives a conflict resolved with ${choice.name}', () async {
      await first.write('from first');
      await makePrivate(second, 'secret');
      await first.sync();
      await second.sync();

      expect((await second.entry())!.visibility, Visibility.private);
      expect((await second.entry())!.body, 'from first');
      expect(remote.rows[_id]!.visibility, Visibility.private);

      await ConflictResolver(
        second.db,
      ).resolve((await second.kept(TextVersionKind.conflict)).single, choice);
      await second.sync();

      expect(remote.rows[_id]!.visibility, Visibility.private);
    });
  }

  test('a refused delete forever comes back as private as it was', () async {
    await makePrivate(first, 'start');
    await first.trash();
    await first.entries.deleteForever(_id);
    await second.write('edited');
    await second.sync();

    await first.sync();

    expect((await first.entry())!.visibility, Visibility.private);
    expect((await first.entry())!.body, 'edited');
    expect(remote.rows[_id]!.visibility, Visibility.private);
  });

  test('an edit restores what the other device trashed', () async {
    await first.trash();
    await second.write('edited');

    await first.sync();
    await second.sync();
    await first.sync();

    expect((await first.entry())!.isDeleted, isFalse);
    expect((await first.entry())!.body, 'edited');
    expect(await first.kept(TextVersionKind.notice), hasLength(1));
  });

  test('a late trash loses against an edit', () async {
    await first.trash();
    await second.write('edited');

    await second.sync();
    await first.sync();

    expect((await first.entry())!.isDeleted, isFalse);
    expect((await first.entry())!.body, 'edited');
    expect(await first.kept(TextVersionKind.notice), hasLength(1));
    expect(await first.holds('start'), isTrue);
  });

  test('a late delete forever loses against an edit', () async {
    await first.trash();
    await first.entries.deleteForever(_id);
    await second.write('edited');

    await second.sync();
    await first.sync();

    expect((await first.entry())!.body, 'edited');
    expect(remote.rows[_id]!.purgedAt, isNull);
    expect(await first.kept(TextVersionKind.notice), hasLength(1));
    expect(await SyncQueueRepository(first.db).pending(), isEmpty);
  });

  test('keeping theirs on a conflicted trashed entry restores it', () async {
    await first.write('from first', deletedAt: DateTime.utc(2026, 12, 21));
    await second.write('from second');
    await first.sync();
    await second.sync();

    await ConflictResolver(second.db).resolve(
      (await second.kept(TextVersionKind.conflict)).single,
      ConflictChoice.theirs,
    );
    await second.sync();

    expect((await second.entry())!.isDeleted, isFalse);
    expect(remote.rows[_id]!.deletedAt, isNull);
    expect(await second.holds('from second'), isTrue);
  });

  test('delete on both devices stays deleted without a conflict', () async {
    await first.trash();
    await second.trash();

    await first.sync();
    await second.sync();

    expect((await second.entry())!.isDeleted, isTrue);
    expect(await second.kept(TextVersionKind.conflict), isEmpty);

    await first.entries.deleteForever(_id);
    await second.entries.deleteForever(_id);
    await first.sync();
    await second.sync();

    expect(await second.entry(), isNull);
    expect(await second.db.select(second.db.textVersions).get(), isEmpty);
    expect(await SyncQueueRepository(second.db).pending(), isEmpty);
  });

  test('a week offline then reconnect loses no text', () async {
    await second.write('second, day one');
    await second.write('second, day seven');
    await second.write('only on second', id: _other);
    await first.write('first, day three');
    await first.sync();
    await first.write('first, day six');
    await first.sync();

    await second.sync();
    await first.sync();

    expect((await second.entry())!.body, 'first, day six');
    expect(await second.holds('second, day seven'), isTrue);
    expect(await second.holds('second, day one'), isTrue);
    expect((await first.entry(_other))!.body, 'only on second');
    expect(await first.holds('first, day three'), isTrue);
  });

  test('a perspective edited twice keeps both', () async {
    Perspective view(String body, [String authorId = testUserId]) =>
        Perspective(day: '2026-12-12', authorId: authorId, body: body);
    await first.entries.savePerspective(view('start'));
    await first.sync();
    await second.sync();
    await first.entries.savePerspective(view('from first'));
    final pulled = (await second.entries.perspectives()).single;
    await second.entries.savePerspective(view('from second', pulled.authorId));
    await first.sync();
    await second.sync();

    final copy = (await second.kept(TextVersionKind.conflict)).single;
    expect(copy.body, 'from second');
    expect((await second.entries.perspectives()).single.body, 'from first');

    await ConflictResolver(second.db).resolve(copy, ConflictChoice.theirs);
    expect((await second.entries.perspectives()).single.body, 'from first');

    await ConflictResolver(second.db).resolve(copy, ConflictChoice.mine);
    expect((await second.entries.perspectives()).single.body, 'from second');

    await ConflictResolver(
      second.db,
    ).resolve(copy.copyWith(body: 'and more'), ConflictChoice.both);
    expect(
      (await second.entries.perspectives()).single.body,
      'from second\n\nand more',
    );
  });

  test('a shared milestone renamed by both partners keeps both', () async {
    Future<void> rename(Device device, String title) async {
      await (device.db.update(device.db.milestones)
            ..where((t) => t.id.equals(_other)))
          .write(MilestonesCompanion(title: Value(title)));
      await SyncQueueRepository(device.db).enqueue(
        entityType: EntriesRepository.milestoneEntityType,
        entityId: _other,
        operation: 'upsert',
      );
    }

    remote.remoteMilestones[_other] = RemoteMilestone(
      id: _other,
      title: 'Trip',
      localDate: '2026-12-12',
      createdAt: DateTime.utc(2026, 12, 12),
      updatedAt: DateTime.utc(2026, 12, 12),
      revision: 1,
    );
    await first.sync();
    await second.sync();
    await rename(first, 'Trip north');
    await rename(second, 'Trip south');

    await first.sync();
    await second.sync();

    expect((await second.entry(_other))!.title, 'Trip north');
    final copy = (await second.kept(TextVersionKind.conflict)).single;
    expect(copy.title, 'Trip south');

    await ConflictResolver(second.db).resolve(copy, ConflictChoice.both);

    expect((await second.entry(_other))!.title, 'Trip north / Trip south');
  });

  test('a refused purge also keeps the photos queued for removal', () async {
    final queue = SyncQueueRepository(first.db);
    for (final payload in ['entry:$_id', _id, 'entry:$_other']) {
      await queue.enqueue(
        entityType: EntriesRepository.mediaEntityType,
        entityId: payload,
        operation: 'delete',
        payload: payload,
      );
    }
    final purge = await queue.enqueue(
      entityType: EntriesRepository.entityType,
      entityId: _id,
      operation: 'delete',
    );

    await ConflictKeeper(
      first.db,
    ).keep([purge], session: remote.currentSession!);

    expect((await queue.pending()).map((op) => op.payload), ['entry:$_other']);
  });

  test('operations queued before the upgrade are not conflicts', () async {
    await second.write('queued before');
    await second.db.delete(second.db.syncRevisions).go();
    await second.versions.setRevision(
      EntriesRepository.entityType,
      _id,
      unknownRevision,
    );

    await second.sync();

    expect(remote.rows[_id]!.body, 'queued before');
    expect(await second.kept(TextVersionKind.conflict), isEmpty);
    expect(
      await second.versions.revision(EntriesRepository.entityType, _id),
      2,
    );
  });

  const partner = '22222222-2222-4222-8222-222222222222';

  RemoteEntry theirs(
    String body, {
    int minute = 1,
    String kind = 'memory',
    DateTime? purgedAt,
    DateTime? deletedAt,
  }) => RemoteEntry(
    id: _other,
    authorId: partner,
    localDate: '2026-12-12',
    createdAt: DateTime.utc(2026, 12, 12),
    updatedAt: DateTime.utc(2026, 12, 22, 0, minute),
    kind: kind,
    body: body,
    deletedAt: deletedAt,
    purgedAt: purgedAt,
  );

  Future<void> keepSomething(String entityType) async {
    for (final kind in TextVersionKind.values) {
      await first.versions.add(
        kind,
        entityType: entityType,
        entityId: _other,
        body: 'kept ${kind.name}',
      );
    }
  }

  Future<List<String>> remaining() async => [
    for (final row in await first.db.select(first.db.textVersions).get())
      if (row.entityId == _other) row.kind,
  ];

  for (final (name, hide) in <(String, void Function())>[
    ('made private', () => remote.hidden.add(_other)),
    (
      'purged',
      () => remote.rows[_other] = theirs(
        '',
        minute: 2,
        deletedAt: DateTime.utc(2026, 12, 22),
        purgedAt: DateTime.utc(2026, 12, 22),
      ),
    ),
  ]) {
    test('a partner entry $name leaves no history or notice', () async {
      remote.rows[_other] = theirs('partner text');
      await first.sync();
      await keepSomething(EntriesRepository.entityType);

      hide();
      await first.sync();

      expect(await remaining(), [TextVersionKind.conflict.name]);
    });
  }

  test('a partner perspective taken back leaves no history', () async {
    remote.rows[_other] = theirs('partner view', kind: 'perspective');
    await first.sync();
    await keepSomething(EntriesRepository.perspectiveEntityType);

    remote.rows[_other] = theirs(
      '',
      minute: 2,
      kind: 'perspective',
      deletedAt: DateTime.utc(2026, 12, 22),
    );
    await first.sync();

    expect(await remaining(), [TextVersionKind.conflict.name]);
  });

  for (final (name, purgedAt) in [
    ('made private', null),
    ('purged', DateTime.utc(2026, 12, 22)),
  ]) {
    test('a partner milestone $name leaves no history or notice', () async {
      RemoteMilestone milestone(String title, {DateTime? deletedAt}) =>
          RemoteMilestone(
            id: _other,
            title: title,
            localDate: '2026-12-12',
            createdAt: DateTime.utc(2026, 12, 12),
            updatedAt: DateTime.utc(2026, 12, 22),
            deletedAt: deletedAt,
            purgedAt: deletedAt == null ? null : purgedAt,
          );
      remote.remoteMilestones[_other] = milestone('Trip');
      await first.sync();
      await keepSomething(EntriesRepository.milestoneEntityType);

      remote.remoteMilestones[_other] = milestone(
        '',
        deletedAt: DateTime.utc(2026, 12, 22),
      );
      await first.sync();

      expect(await remaining(), [TextVersionKind.conflict.name]);
    });
  }

  test('photos wait until delete forever is confirmed', () async {
    final queue = SyncQueueRepository(first.db);
    await first.trash();
    await queue.enqueue(
      entityType: EntriesRepository.mediaEntityType,
      entityId: _other,
      operation: 'delete',
      payload: '${EntriesRepository.deletedWithPrefix}$_id',
    );
    await first.entries.deleteForever(_id);
    remote.before = (mutation) async {
      if (mutation is EntryPurge) {
        throw const AppException(AppErrorCode.backendUnreachable);
      }
    };

    await first.sync();

    expect(remote.attempts.whereType<MediaDelete>(), isEmpty);

    remote.before = null;
    await first.engine.retryFailed();

    expect(remote.attempts.whereType<MediaDelete>().single.id, _other);
    expect(await queue.pending(), isEmpty);
  });

  test('history keeps only the newest versions', () async {
    for (var i = 0; i <= textHistoryLimit + 1; i++) {
      await first.write('text $i');
    }

    final history = await first.kept(TextVersionKind.history);

    expect(history, hasLength(textHistoryLimit));
    expect(history.map((row) => row.body), isNot(contains('start')));
  });

  for (final locale in ['en', 'ro']) {
    testWidgets('the review screen resolves a conflict in $locale', (
      tester,
    ) async {
      final db = first.db;
      await tester.runAsync(() async {
        await first.versions.add(
          TextVersionKind.conflict,
          entityType: EntriesRepository.entityType,
          entityId: _id,
          body: 'my copy',
        );
        await first.versions.add(
          TextVersionKind.notice,
          entityType: EntriesRepository.entityType,
          entityId: _other,
        );
      });
      final l10n = await AppLocalizations.delegate.load(Locale(locale));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(AppData.seed()),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const TextVersionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('my copy'), findsOneWidget);
      expect(find.text(l10n.keepMine), findsOneWidget);
      expect(find.text(l10n.keepBoth), findsOneWidget);

      await tester.tap(find.text(l10n.dismiss));
      await tester.pumpAndSettle();
      expect(find.text(l10n.restoredNotice), findsNothing);

      await tester.tap(find.text(l10n.keepTheirs));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text(l10n.earlierVersion), findsOneWidget);
      expect(find.text(l10n.keepTheirs), findsNothing);
    });
  }

  testWidgets('a banner leads to the copies that need a decision', (
    tester,
  ) async {
    final data = AppData(locale: 'en', welcomeSeen: true, entries: const []);
    final db = await openMemoryDatabase(seed: data);
    await TextVersionsRepository(db).add(
      TextVersionKind.conflict,
      entityType: EntriesRepository.entityType,
      entityId: _id,
      body: 'my copy',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(data),
        ],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(l10n.conflictBanner), findsOneWidget);

    await tester.tap(find.text(l10n.conflictReview));
    await tester.pumpAndSettle();

    expect(find.text('my copy'), findsOneWidget);
    expect(find.text(l10n.conflictBanner), findsNothing);
  });
}
