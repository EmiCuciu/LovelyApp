import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:lovely_app/data/remote/supabase_sync_remote.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_support.dart';

class _FakeGateway extends SupabaseGateway {
  _FakeGateway()
    : super(SupabaseClient('https://test-ref.supabase.co', 'test-anon-key'));

  final calls = <(String, Map<String, dynamic>?)>[];
  String? userId = testUserId;
  String? coupleId = testCoupleId;
  Object? failure;
  List<Map<String, dynamic>> entries = const [];
  final filters = <String?>[];
  Map<String, dynamic>? couple;

  @override
  Future<List<Map<String, dynamic>>> entryRows(
    String coupleId, {
    required String columns,
    required List<String> orderBy,
    int? limit,
    String? anyOf,
    List<String>? ids,
    bool withoutPurged = false,
  }) async {
    if (failure case final error?) throw error;
    filters.add(anyOf);
    return entries;
  }

  @override
  Future<List<Map<String, dynamic>>> milestoneRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async => [
    {
      'id': 'milestone-1',
      'title': '',
      'local_date': '2026-12-12',
      'recurrence': 'monthly',
      'created_at': '2026-12-01T10:00:00+00:00',
      'updated_at': '2026-12-02T10:00:00+00:00',
      'deleted_at': '2026-12-02T10:00:00+00:00',
      'purged_at': '2026-12-02T10:00:00+00:00',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> profileRows() async => [
    {'id': testUserId, 'display_name': 'Emi', 'locale': 'ro'},
  ];

  @override
  Future<Map<String, dynamic>?> coupleRow(String coupleId) async => couple;

  @override
  String? get currentUserId => userId;

  @override
  Future<String?> activeCoupleId(String userId) async => coupleId;

  @override
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) async {
    if (failure case final error?) throw error;
    calls.add((name, params));
    return null;
  }

  @override
  Future<void> updateProfile(
    String userId,
    Map<String, dynamic> values,
  ) async => calls.add(('profile $userId', values));

  @override
  Future<void> updateCouple(
    String coupleId,
    Map<String, dynamic> values,
  ) async => calls.add(('couple $coupleId', values));
}

const _session = SyncSession(userId: testUserId, coupleId: testCoupleId);

void main() {
  late _FakeGateway gateway;
  late SupabaseSyncRemote remote;

  setUp(() {
    gateway = _FakeGateway();
    remote = SupabaseSyncRemote(gateway);
  });

  test('a session needs a signed-in user in a couple', () async {
    final session = await remote.session();
    expect(session!.userId, testUserId);
    expect(session.coupleId, testCoupleId);

    gateway.coupleId = null;
    expect(await remote.session(), isNull);

    gateway.userId = null;
    expect(await remote.session(), isNull);
  });

  test('milestones and the anniversary use their own server paths', () async {
    await remote.push(
      MilestoneUpsert(
        'milestone-1',
        title: 'title',
        localDate: '2024-02-29',
        recurrence: 'yearly',
        createdAt: DateTime.utc(2024, 2, 29),
        deletedAt: null,
      ),
      _session,
    );
    await remote.push(const MilestonePurge('milestone-1'), _session);
    await remote.push(
      const CoupleUpsert(testCoupleId, anniversaryDate: '2024-02-29'),
      _session,
    );

    expect(gateway.calls.map((call) => call.$1), [
      'push_milestone',
      'purge_milestone',
      'couple $testCoupleId',
    ]);
    expect(gateway.calls.first.$2, containsPair('p_couple_id', testCoupleId));
    expect(gateway.calls.last.$2, {'anniversary_date': '2024-02-29'});
  });

  test('an entry goes with its body in one call', () async {
    await remote.push(
      EntryUpsert(
        'entry-1',
        localDate: '2026-12-12',
        kind: EntryKind.milestone,
        visibility: Visibility.secretCapsule,
        revealDate: '2026-12-30',
        createdAt: DateTime.utc(2026, 12, 12),
        deletedAt: null,
        body: 'text',
        title: 'title',
        recurrence: 'yearly',
        isMilestone: true,
      ),
      _session,
    );

    final (name, params) = gateway.calls.single;
    expect(name, 'push_entry');
    expect(params, {
      'p_id': 'entry-1',
      'p_couple_id': testCoupleId,
      'p_local_date': '2026-12-12',
      'p_kind': 'memory',
      'p_visibility': 'secret_capsule',
      'p_reveal_date': '2026-12-30',
      'p_created_at': '2026-12-12T00:00:00.000Z',
      'p_deleted_at': null,
      'p_body': 'text',
      'p_title': 'title',
      'p_recurrence': 'yearly',
      'p_is_milestone': true,
    });
  });

  test('purge, perspective and profile reach their endpoints', () async {
    await remote.push(const EntryPurge('entry-1'), _session);
    await remote.push(
      PerspectiveUpsert(
        'view-1',
        localDate: '2026-12-12',
        createdAt: DateTime.utc(2026, 12, 12),
        body: 'mine',
        ready: true,
        revealedEarly: false,
      ),
      _session,
    );
    await remote.push(
      const ProfileUpsert(testUserId, displayName: '', locale: 'ro'),
      _session,
    );

    expect(gateway.calls.map((call) => call.$1), [
      'purge_entry',
      'push_perspective',
      'profile $testUserId',
    ]);
    expect(gateway.calls.last.$2, {'locale': 'ro'});
  });

  test('refusals surface as typed errors', () async {
    gateway.failure = const PostgrestException(message: 'rls', code: '42501');

    await expectLater(
      remote.push(const EntryPurge('entry-1'), _session),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          AppErrorCode.permissionDenied,
        ),
      ),
    );
  });

  test('pulled rows keep the locked body empty and follow the cursor', () async {
    gateway.entries = [
      {
        'id': 'entry-1',
        'author_id': testUserId,
        'kind': 'capsule',
        'visibility': 'secret_capsule',
        'sealed_state': null,
        'reveal_date': '2027-01-01',
        'revealed_at': null,
        'created_at': '2026-12-01T10:00:00+00:00',
        'updated_at': '2026-12-02T10:00:00.123456+00:00',
        'deleted_at': null,
        'purged_at': null,
        'day_pages': {'local_date': '2026-12-01'},
        'entry_bodies': null,
      },
    ];

    final row = (await remote.entriesSince(_session, null, 10)).single;
    await remote.entriesSince(_session, RemoteCursor(row.stamp, row.id), 10);

    expect(row.body, isNull);
    expect(row.visibility, Visibility.secretCapsule);
    expect(row.localDate, '2026-12-01');
    expect(gateway.filters, [
      null,
      'updated_at.gt."2026-12-02T10:00:00.123456+00:00",'
          'and(updated_at.eq."2026-12-02T10:00:00.123456+00:00",id.gt.entry-1)',
    ]);
  });

  test('milestones carry the purge marker', () async {
    final row = (await remote.milestones(_session, null, 10)).single;

    expect(row.recurrence, 'monthly');
    expect(row.purgedAt, DateTime.utc(2026, 12, 2, 10));
  });

  test('an expiry purge reaches the conditional endpoints', () async {
    await remote.push(const EntryPurge('entry-1', onlyExpired: true), _session);
    await remote.push(
      const MilestonePurge('entry-1', onlyExpired: true),
      _session,
    );

    expect(gateway.calls.map((call) => call.$1), [
      'purge_expired_entry',
      'purge_expired_milestone',
    ]);
  });

  test('profiles and the couple are mapped', () async {
    expect((await remote.profiles()).single.displayName, 'Emi');
    expect(await remote.couple(_session), isNull);

    gateway.couple = {
      'name': 'Us',
      'anniversary_date': null,
      'timezone': 'Europe/Bucharest',
    };
    expect((await remote.couple(_session))!.name, 'Us');
  });
}
