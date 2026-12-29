@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_couple_repository.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:lovely_app/data/remote/supabase_sync_remote.dart';
import 'package:lovely_app/data/repositories/entries_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/sync_account.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _url = String.fromEnvironment('LOCAL_SUPABASE_URL');
const _anonKey = String.fromEnvironment('LOCAL_SUPABASE_ANON_KEY');
const _serviceKey = String.fromEnvironment('LOCAL_SUPABASE_SERVICE_KEY');
const _day = '2026-12-12';

SupabaseClient _client(String key) => SupabaseClient(
  _url,
  key,
  authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
);

/// One app install: its own local database, session and sync engine.
class _Device {
  _Device(
    this.userId,
    this.couples,
    this.remote,
    this.db,
    this.engine,
    this.connectivity,
  ) : entries = EntriesRepository(db);

  final String userId;
  final SupabaseCoupleRepository couples;
  final SupabaseSyncRemote remote;
  final AppDatabase db;
  final SyncEngine engine;
  final FakeConnectivity connectivity;
  final EntriesRepository entries;

  Future<void> join() async =>
      SyncAccount(db).confirm((await remote.session())!);

  Future<void> sync() async {
    await engine.pull();
    expect(engine.unreachable.value, isFalse);
    if (connectivity.online) {
      expect(await db.select(db.syncOperations).get(), isEmpty);
    }
  }

  Future<MemoryEntry?> entry(String id) async =>
      (await entries.byIds([id])).firstOrNull;

  Future<void> write(String id, String body, {DateTime? deletedAt}) async {
    final current =
        await entry(id) ??
        MemoryEntry(
          id: id,
          day: _day,
          authorId: userId,
          createdAt: DateTime.utc(2026, 12, 12),
        );
    await entries.save(
      MemoryEntry.fromJson({
        ...current.toJson(),
        'body': body,
        'deletedAt': deletedAt?.toIso8601String(),
      }),
    );
  }

  Future<bool> holds(String body) async =>
      (await entries.all()).any((entry) => entry.body == body) ||
      (await db.select(db.textVersions).get()).any((row) => row.body == body);

  Future<void> perspective(String body) => entries.savePerspective(
    Perspective(day: _day, authorId: userId, body: body, ready: true),
  );

  Future<String?> perspectiveOf(String authorId) async =>
      (await entries.perspectives())
          .where((p) => p.authorId == authorId)
          .firstOrNull
          ?.body;
}

void main() {
  final local = const {'127.0.0.1', 'localhost'}.contains(Uri.parse(_url).host);
  final skip = local ? false : 'needs the local Supabase stack, see README';

  late SupabaseClient admin;
  late List<SupabaseClient> clients;
  late List<String> users;
  late int run;
  var sequence = 0;

  String newId() =>
      'eeeeeeee-0000-4000-8000-'
      '${((run + ++sequence) % 0x1000000000000).toRadixString(16).padLeft(12, '0')}';

  setUp(() {
    if (!local) return;
    run = DateTime.now().microsecondsSinceEpoch;
    admin = _client(_serviceKey);
    clients = [admin];
    users = [];
  });

  tearDown(() async {
    if (!local) return;
    for (final id in users) {
      await admin.auth.admin.deleteUser(id);
    }
    for (final client in clients) {
      await client.dispose();
    }
  });

  Future<String> account(String name) async {
    final user = await admin.auth.admin.createUser(
      AdminUserAttributes(
        email: '$name-$run@example.test',
        password: 'local only $run',
        emailConfirm: true,
        userMetadata: {'display_name': name},
      ),
    );
    users.add(user.user!.id);
    return name;
  }

  Future<_Device> device(String name) async {
    final client = _client(_anonKey);
    clients.add(client);
    final signedIn = await client.auth.signInWithPassword(
      email: '$name-$run@example.test',
      password: 'local only $run',
    );
    final gateway = SupabaseGateway(client);
    final db = await openMemoryDatabase();
    final connectivity = FakeConnectivity();
    final remote = SupabaseSyncRemote(gateway);
    final engine = SyncEngine(
      database: db,
      remote: remote,
      connectivity: connectivity,
    );
    addTearDown(engine.dispose);
    return _Device(
      signedIn.user!.id,
      SupabaseCoupleRepository(gateway),
      remote,
      db,
      engine,
      connectivity,
    );
  }

  Future<(_Device, _Device, String)> couple() async {
    final a = await device(await account('a'));
    final b = await device(await account('b'));
    final coupleId = await a.couples.createCouple(timezone: 'Europe/Bucharest');
    await b.couples.acceptInvite(await a.couples.createInvite(coupleId));
    await a.join();
    await b.join();
    return (a, b, coupleId);
  }

  test('offline create, edit and delete arrive on reconnect', () async {
    final (a, b, _) = await couple();
    final kept = newId();
    final edited = newId();
    final deleted = newId();
    await a.write(edited, 'before');
    await a.write(deleted, 'to delete');
    await a.sync();
    await b.sync();

    a.connectivity.online = false;
    await a.write(kept, 'made offline');
    await a.write(edited, 'edited offline');
    await a.write(deleted, 'to delete', deletedAt: DateTime.now().toUtc());
    await a.sync();
    await b.sync();

    expect(await b.entry(kept), isNull);
    expect((await b.entry(edited))!.body, 'before');

    a.connectivity.online = true;
    await a.sync();
    await b.sync();

    expect((await b.entry(kept))!.body, 'made offline');
    expect((await b.entry(edited))!.body, 'edited offline');
    expect((await b.entry(deleted))?.deletedAt, isNotNull);
  }, skip: skip);

  test('concurrent edits on two devices keep both texts', () async {
    final (phone, _, coupleId) = await couple();
    final laptop = await device('a');
    await laptop.join();
    final edited = newId();
    final trashed = newId();
    await phone.write(edited, 'start');
    await phone.write(trashed, 'trash start');
    await phone.sync();
    await laptop.sync();

    laptop.connectivity.online = false;
    await laptop.write(edited, 'from laptop');
    await laptop.write(
      trashed,
      'trash start',
      deletedAt: DateTime.now().toUtc(),
    );
    await phone.write(edited, 'from phone');
    await phone.write(trashed, 'edited on phone');
    await phone.sync();

    laptop.connectivity.online = true;
    await laptop.sync();
    await phone.sync();

    expect((await laptop.entry(edited))!.body, 'from phone');
    expect((await phone.entry(edited))!.body, 'from phone');
    expect(await laptop.holds('from laptop'), isTrue);
    for (final current in [phone, laptop]) {
      final restored = (await current.entry(trashed))!;
      expect(restored.body, 'edited on phone');
      expect(restored.deletedAt, isNull);
    }
  }, skip: skip);

  test('a perspective readied offline reveals both after reconnect', () async {
    final (a, b, _) = await couple();
    b.connectivity.online = false;
    await a.perspective('seen by a');
    await b.perspective('seen by b');
    await a.sync();
    await b.sync();
    await a.sync();

    expect(await a.perspectiveOf(b.userId), isNot('seen by b'));
    expect(await b.perspectiveOf(a.userId), isNull);

    b.connectivity.online = true;
    await b.sync();
    await a.sync();

    expect(await a.perspectiveOf(b.userId), 'seen by b');
    expect(await b.perspectiveOf(a.userId), 'seen by a');
  }, skip: skip);

  test('an invite that expired while offline needs a new one', () async {
    final a = await device(await account('a'));
    final b = await device(await account('b'));
    final coupleId = await a.couples.createCouple(timezone: 'Europe/Bucharest');
    final code = await a.couples.createInvite(coupleId);
    a.connectivity.online = false;
    final written = newId();
    await a.write(written, 'written while waiting');

    await admin
        .from('invites')
        .update({
          'expires_at': DateTime.now()
              .subtract(const Duration(minutes: 1))
              .toUtc()
              .toIso8601String(),
        })
        .eq('couple_id', coupleId);
    await expectLater(
      b.couples.acceptInvite(code),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          AppErrorCode.inviteExpired,
        ),
      ),
    );

    await b.couples.acceptInvite(await a.couples.createInvite(coupleId));
    await b.join();
    await a.join();
    a.connectivity.online = true;
    await a.sync();
    await b.sync();

    expect((await b.entry(written))!.body, 'written while waiting');
  }, skip: skip);
}
