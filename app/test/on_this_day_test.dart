import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';

import 'test_support.dart';

final _now = DateTime.utc(2026, 3, 10, 11);

MemoryEntry _memory(String day, String body) => MemoryEntry(
  id: body,
  day: day,
  authorId: localProfileId,
  body: body,
  createdAt: DateTime(2026),
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  AppData data,
  String path,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 2400);
  addTearDown(tester.view.reset);
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const LovelyApp(),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LovelyApp)),
  );
  container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  test('The stored couple time zone is loaded with the app data', () async {
    final db = await openMemoryDatabase(seed: const AppData());
    await db.customStatement(
      "UPDATE couples SET timezone = 'Pacific/Kiritimati'",
    );

    expect((await loadAppData(db))!.coupleTimezone, 'Pacific/Kiritimati');
  });

  testWidgets('The couple date advances at the couple midnight', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 3, 10, 9, 59);
    const data = AppData(coupleTimezone: 'Pacific/Kiritimati');
    final db = await openMemoryDatabase(seed: data);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    container.listen(coupleTodayProvider, (_, _) {});
    expect(container.read(coupleTodayProvider), DateTime(2026, 3, 10));

    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(minutes: 2));

    expect(container.read(coupleTodayProvider), DateTime(2026, 3, 11));
    container.dispose();
  });

  testWidgets('Memories shows every match for the couple calendar date', (
    tester,
  ) async {
    final container = await _pump(
      tester,
      AppData(
        welcomeSeen: true,
        coupleTimezone: 'Pacific/Kiritimati',
        entries: [
          _memory('2025-03-11', 'A year ago'),
          _memory('2026-02-11', 'A month ago'),
          _memory('2025-03-09', 'Another day'),
        ],
      ),
      '/memories',
    );

    expect(container.read(coupleTodayProvider), DateTime(2026, 3, 11));
    expect(find.widgetWithText(Chip, 'On this day'), findsNWidgets(2));
  });

  testWidgets('The recap time is chosen in settings once enabled', (
    tester,
  ) async {
    final container = await _pump(
      tester,
      const AppData(welcomeSeen: true),
      '/us',
    );
    final dropdown = find.byKey(const ValueKey('onThisDayHour'));
    expect(dropdown, findsNothing);

    container
        .read(appDataProvider.notifier)
        .setNotificationCategory(NotificationCategory.onThisDay, true);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00').last);
    await tester.pumpAndSettle();

    expect(
      container.read(appDataProvider).notificationSettings.onThisDayMinute,
      10 * 60,
    );
  });
}
