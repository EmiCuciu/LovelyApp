import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/day_pages_repository.dart';
import 'package:lovely_app/data/repositories/sync_queue_repository.dart';
import 'package:lovely_app/data/repositories/sync_remote.dart';
import 'package:lovely_app/data/sync/outbox_reader.dart';
import 'package:lovely_app/data/sync/sync_config.dart';
import 'package:lovely_app/data/sync/sync_engine.dart';
import 'package:lovely_app/data/sync/sync_overview.dart';
import 'package:lovely_app/data/sync/sync_pull.dart';
import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/day_screen.dart';

import 'sync_support.dart';
import 'test_support.dart';

const _day = '2026-12-12';
const _session = SyncSession(userId: testUserId, coupleId: testCoupleId);

void main() {
  late AppDatabase db;
  late DayPagesRepository days;

  setUp(() async {
    db = await openMemoryDatabase(seed: const AppData());
    days = DayPagesRepository(db);
  });

  test('details are stored, reloaded and exported', () async {
    await days.setDetail(_day, DayField.mood, 'calm');
    await days.setDetail(_day, DayField.location, 'Sinaia');

    final data = (await loadAppData(db))!;
    expect(data.moods, {_day: 'calm'});
    expect(data.locations, {_day: 'Sinaia'});
    expect(
      buildExportData(data),
      contains('"mood":"calm","location":"Sinaia"'),
    );
  });

  test('a queued edit is sent with the time it was made', () async {
    final edited = DateTime.utc(2026, 12, 12, 9);
    await days.setDetail(_day, DayField.mood, 'sad', now: edited);
    await days.setDetail(_day, DayField.location, null, now: edited);
    final reader = OutboxReader(db, MediaLibrary(db, remote: FakeRemote()));

    final sent = [
      for (final operation in await SyncQueueRepository(db).pending())
        (await reader.read(operation, _session)).mutation! as DayDetailUpsert,
    ];

    expect(
      [for (final m in sent) (m.id, m.field, m.value, m.editedAt)],
      [
        (_day, DayField.mood, 'sad', edited),
        (_day, DayField.location, null, edited),
      ],
    );
  });

  test('leaving a space keeps its details on the device', () async {
    await days.setDetail(_day, DayField.mood, 'calm');
    await days.setDetail(_day, DayField.location, 'Sinaia');
    final queue = SyncQueueRepository(db);

    await queue.detachContent(contentEntityTypes);

    final kept = keptOnDeviceIds(await queue.pending());
    expect(kept, {_day});
    expect(
      {
        for (final operation in await queue.pending())
          if (operation.failure == keptOnDeviceFailure) operation.entityType,
      },
      {'day_mood', 'day_location'},
    );
  });

  test('an edit after leaving is sent and replaces the kept one', () async {
    await confirmPairing(db);
    await days.setDetail(_day, DayField.mood, 'calm');
    await days.setDetail(_day, DayField.location, 'Sinaia');
    final queue = SyncQueueRepository(db);
    await queue.detachContent(contentEntityTypes);
    await days.setDetail(_day, DayField.mood, 'happy');
    final remote = FakeRemote();
    final engine = SyncEngine(
      database: db,
      media: MediaLibrary(db, remote: remote),
      remote: remote,
      connectivity: FakeConnectivity(),
    );
    addTearDown(engine.dispose);
    expect((await loadSyncOverview(db, const {})).failure, isNull);

    await engine.push();

    final sent = remote.attempts.single as DayDetailUpsert;
    expect((sent.field, sent.value), (DayField.mood, 'happy'));
    expect(
      {
        for (final operation in await queue.pending())
          (operation.entityType, operation.failure),
      },
      {('day_location', keptOnDeviceFailure)},
    );
  });

  test('a pull applies visible fields and keeps queued ones', () async {
    await days.setDetail(_day, DayField.mood, 'sad');
    final remote = FakeRemote();
    remote.remoteDetails['1'] = const RemoteDayDetail(
      id: '1',
      localDate: _day,
      mood: 'happy',
      hasMood: true,
      location: 'Sinaia',
      hasLocation: true,
    );
    remote.remoteDetails['2'] = const RemoteDayDetail(
      id: '2',
      localDate: '2026-12-13',
      mood: 'calm',
      hasMood: true,
    );
    final pull = SyncPull(
      database: db,
      remote: remote,
      config: const SyncConfig(),
    );

    expect(await pull.run(_session), isTrue);
    expect(await days.details(DayField.mood), {
      _day: 'sad',
      '2026-12-13': 'calm',
    });
    expect(await days.details(DayField.location), {_day: 'Sinaia'});
    expect(await pull.run(_session), isFalse);

    remote.remoteDetails['1'] = const RemoteDayDetail(
      id: '1',
      localDate: _day,
      hasLocation: true,
    );
    await pull.run(_session);
    expect(await days.details(DayField.location), isEmpty);
  });

  testWidgets('mood and place are set, shown and cleared', (tester) async {
    late AppDatabase widgetDb;
    await tester.runAsync(
      () async => widgetDb = await openMemoryDatabase(seed: const AppData()),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(widgetDb),
          initialAppDataProvider.overrideWithValue(const AppData()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: DayDetail(day: _day)),
          ),
        ),
      ),
    );

    await tester.tap(find.text('No mood yet'));
    await tester.pumpAndSettle();
    expect(find.text('Shared'), findsOneWidget);
    await tester.tap(find.text('Calm'));
    await tester.enterText(find.byType(TextField), '  Sinaia  ');
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Calm'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Sinaia'), findsOneWidget);

    await tester.tap(find.text('Sinaia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sinaia'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Calm'));
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();
    expect(find.text('No mood yet'), findsOneWidget);
    expect(find.text('Add a place'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
