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
}
