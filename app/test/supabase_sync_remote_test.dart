import 'dart:typed_data';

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
  final results = <String, Object?>{};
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
  Future<String?> joinedAt(String userId, String coupleId) async => null;

  @override
  Future<String?> pairing(String userId, String coupleId) async => null;

  @override
  Future<Object?> rpc(String name, {Map<String, dynamic>? params}) async {
    if (failure case final error?) throw error;
    calls.add((name, params));
    return name == 'ensure_day_page' ? 'day-1' : results[name];
  }

  Object? functionFailure;

  @override
  Future<void> invokeFunction(String name, Map<String, dynamic> body) async {
    if (functionFailure case final error?) throw error;
    calls.add(('function $name', body));
  }

  @override
  Future<void> updateDayCover(String dayId, String mediaId) async =>
      calls.add(('cover $dayId $mediaId', null));

  @override
  Future<List<Map<String, dynamic>>> dayCoverRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async => [
    {'id': 'day-1', 'local_date': '2026-12-12', 'cover_media_id': 'photo-1'},
  ];

  @override
  Future<void> updateProfile(
    String userId,
    Map<String, dynamic> values,
  ) async => calls.add(('profile $userId', values));

  final objects = <String, int>{};
  int? reportedSize;
  bool purged = false;

  @override
  Future<void> uploadObject(String path, Uint8List bytes) async {
    calls.add(('upload $path', null));
    objects[path] = bytes.length;
  }

  @override
  Future<int?> objectSize(String path) async => reportedSize ?? objects[path];

  @override
  Future<void> removeObjects(List<String> paths) async =>
      calls.add(('remove ${paths.join(',')}', null));

  @override
  Future<void> upsertMedia(Map<String, dynamic> values) async =>
      calls.add(('media', values));

  @override
  Future<void> deleteMediaRow(String id) async =>
      calls.add(('delete $id', null));

  @override
  Future<bool> isEntryPurged(String id) async => purged;

  @override
  Future<List<Map<String, dynamic>>> mediaRows(
    String coupleId, {
    required int limit,
    String? afterId,
  }) async => [
    {
      'id': 'photo-1',
      'entry_id': 'entry-1',
      'owner_id': testUserId,
      'storage_path': 'display.jpg',
      'thumb_path': 'thumb.jpg',
      'width': 4,
      'height': 3,
      'checksum': 'abc',
      'taken_at': null,
      'created_at': '2026-12-01T10:00:00+00:00',
      'deleted_at': null,
      'description': 'lake',
      'position': 1,
      'byte_size': 5,
    },
  ];

  Duration? signedFor;

  @override
  Future<Uint8List> downloadObject(String path, Duration ttl) async {
    signedFor = ttl;
    return Uint8List.fromList([1]);
  }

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

  test('only a ready perspective asks the server to notify', () async {
    PerspectiveUpsert perspective({bool ready = false, bool early = false}) =>
        PerspectiveUpsert(
          'perspective-1',
          localDate: '2026-12-12',
          body: 'text',
          ready: ready,
          revealedEarly: early,
          createdAt: DateTime.utc(2026, 12, 12),
        );
    Iterable<String> notified() => gateway.calls
        .map((call) => call.$1)
        .where((name) => name == 'function notify-partner');

    await remote.push(perspective(), _session);
    await pumpEventQueue();
    expect(notified(), isEmpty);

    await remote.push(perspective(ready: true), _session);
    await remote.push(perspective(early: true), _session);
    await pumpEventQueue();
    expect(notified(), hasLength(2));

    gateway.functionFailure = StateError('offline');
    await remote.push(perspective(ready: true), _session);
    await pumpEventQueue();
    expect(notified(), hasLength(2));
  });

  test('a day header photo is set on the ensured day page', () async {
    const session = SyncSession(userId: testUserId, coupleId: testCoupleId);

    await remote.push(
      const DayCoverUpsert('2026-12-12', mediaId: 'photo-1'),
      session,
    );
    final covers = await remote.dayCovers(session, null, 10);

    expect(gateway.calls.first.$1, 'ensure_day_page');
    expect(gateway.calls.first.$2, {
      'p_couple_id': testCoupleId,
      'p_local_date': '2026-12-12',
    });
    expect(gateway.calls.last.$1, 'cover day-1 photo-1');
    expect(covers.single.localDate, '2026-12-12');
    expect(covers.single.mediaId, 'photo-1');
  });

  test('day details are written and read through their functions', () async {
    gateway.results['day_details'] = [
      {
        'id': 'day-1',
        'local_date': '2026-12-12',
        'mood': 'calm',
        'mood_at': '2026-12-12T10:00:00+00:00',
        'location_label': null,
        'location_at': null,
      },
    ];

    await remote.push(
      DayDetailUpsert(
        '2026-12-12',
        field: DayField.location,
        value: null,
        editedAt: DateTime.utc(2026, 12, 12, 9),
      ),
      _session,
    );
    final details = await remote.dayDetails(_session, null, 10);

    expect(gateway.calls.first.$1, 'set_day_detail');
    expect(gateway.calls.first.$2, {
      'p_couple_id': testCoupleId,
      'p_local_date': '2026-12-12',
      'p_field': 'location',
      'p_value': null,
      'p_edited_at': '2026-12-12T09:00:00.000Z',
    });
    expect(details.single.mood, 'calm');
    expect(details.single.hasMood, isTrue);
    expect(details.single.hasLocation, isFalse);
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
      'push_milestone_checked',
      'purge_milestone_checked',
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
    expect(name, 'push_entry_checked');
    expect(params, {
      'p_base_revision': 0,
      'p_base_title_revision': 0,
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
      'purge_entry_checked',
      'push_perspective_checked',
      'function notify-partner',
      'profile $testUserId',
    ]);
    expect(gateway.calls.last.$2, {'locale': 'ro'});
  });

  test('pushes report the new server revisions', () async {
    gateway.results.addAll({
      'push_entry_checked': {'text': 3, 'title': 2},
      'push_perspective_checked': 4,
      'push_milestone_checked': 5,
    });

    final entry = await remote.push(
      EntryUpsert(
        'entry-1',
        localDate: '2026-12-12',
        kind: EntryKind.note,
        visibility: Visibility.shared,
        revealDate: null,
        createdAt: DateTime.utc(2026, 12, 12),
        deletedAt: null,
        body: 'text',
        title: '',
        recurrence: 'none',
        isMilestone: false,
      ),
      _session,
    );
    final view = await remote.push(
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
    final milestone = await remote.push(
      MilestoneUpsert(
        'milestone-1',
        title: 'Trip',
        localDate: '2026-12-12',
        recurrence: 'none',
        createdAt: DateTime.utc(2026, 12, 12),
        deletedAt: null,
      ),
      _session,
    );

    expect((entry.text, entry.title), (3, 2));
    expect(view.text, 4);
    expect(milestone.title, 5);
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
    final profile = (await remote.profiles()).single;
    expect((profile.displayName, profile.former), ('Emi', false));
    expect(await remote.couple(_session), isNull);

    gateway.couple = {
      'name': 'Us',
      'anniversary_date': null,
      'timezone': 'Europe/Bucharest',
    };
    expect((await remote.couple(_session))!.name, 'Us');
  });

  MediaUpsert photo() => MediaUpsert(
    'photo-1',
    entryId: 'entry-1',
    position: 0,
    createdAt: DateTime.utc(2026, 12, 1),
    files: {
      MediaVariant.display: Uint8List(3),
      MediaVariant.thumb: Uint8List(2),
    },
  );

  const folder = '$testCoupleId/$testUserId/photo-1';

  test('a photo row is written only after both files are verified', () async {
    await remote.push(photo(), _session);

    expect(gateway.calls.map((call) => call.$1), [
      'upload $folder/display.jpg',
      'upload $folder/thumb.jpg',
      'media',
    ]);
    expect(
      gateway.calls.last.$2,
      containsPair('storage_path', '$folder/display.jpg'),
    );
    expect(gateway.calls.last.$2, containsPair('byte_size', 5));
  });

  test('a short upload is removed and leaves no row', () async {
    gateway.reportedSize = 1;

    await expectLater(
      remote.push(photo(), _session),
      throwsA(isA<AppException>()),
    );

    expect(gateway.calls.map((call) => call.$1), [
      'upload $folder/display.jpg',
      'remove $folder/display.jpg',
    ]);
  });

  test('an expired photo is deleted only after its entry is purged', () async {
    const delete = MediaDelete('photo-1', expiredEntryId: 'entry-1');

    await remote.push(delete, _session);
    expect(gateway.calls, isEmpty);

    gateway.purged = true;
    await remote.push(delete, _session);
    expect(gateway.calls.map((call) => call.$1), [
      'remove $folder/display.jpg,$folder/thumb.jpg',
      'delete photo-1',
    ]);
  });

  test('photos are listed and fetched with a short-lived URL', () async {
    final media = await remote.media(_session, null, 10);
    await remote.download(media.single.storagePath);

    expect(media.single.description, 'lake');
    expect(gateway.signedFor, lessThanOrEqualTo(const Duration(hours: 1)));
  });
}
