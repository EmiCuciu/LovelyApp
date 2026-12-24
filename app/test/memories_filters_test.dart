import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/ui/sync_state_label.dart';

import 'test_support.dart';

final _today = DateTime(2026, 12, 12, 12);

MemoryEntry _entry(
  String id,
  String body, {
  String day = '2026-06-01',
  String author = localProfileId,
  Visibility visibility = Visibility.shared,
}) => MemoryEntry(
  id: id,
  day: day,
  authorId: author,
  visibility: visibility,
  body: body,
  createdAt: _today,
);

Future<void> _pumpMemories(
  WidgetTester tester, {
  String locale = 'en',
  double width = 400,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  final data = AppData(
    locale: locale,
    welcomeSeen: true,
    perspectives: const [
      Perspective(
        day: '2026-06-01',
        authorId: localProfileId,
        body: 'Picnic by the lake',
      ),
    ],
    entries: [
      _entry('mine', 'Ciorbă în oraș'),
      _entry(
        'theirs',
        'Partner diary',
        author: localPartnerProfileId,
        visibility: Visibility.private,
      ),
      _entry(
        'partner-shared',
        'Partner postcard',
        author: localPartnerProfileId,
      ),
    ],
  );
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _today),
      ],
      child: const LovelyApp(),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LovelyApp)),
  );
  container.read(routerProvider).go('/memories');
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('search ignores accents and reports no results', (tester) async {
    await _pumpMemories(tester);

    await tester.enterText(find.byType(TextField), 'ciorba oras');
    await tester.pumpAndSettle();
    expect(find.text('Ciorbă în oraș'), findsOneWidget);
    expect(find.text('Partner postcard'), findsNothing);

    await tester.enterText(find.byType(TextField), 'diary');
    await tester.pumpAndSettle();
    expect(find.text('Partner diary'), findsNothing);
    expect(find.text('No memories match your search.'), findsOneWidget);
  });

  testWidgets('the author filter applies and clears', (tester) async {
    await _pumpMemories(tester);

    await _tap(tester, find.widgetWithText(FilterChip, 'Author'));
    await _tap(tester, find.widgetWithText(MenuItemButton, 'Partner'));
    expect(find.text('Partner postcard'), findsOneWidget);
    expect(find.text('Ciorbă în oraș'), findsNothing);

    await _tap(tester, find.text('Clear filters'));
    expect(find.text('Ciorbă în oraș'), findsOneWidget);
  });

  testWidgets('the date range filter hides days outside it', (tester) async {
    await _pumpMemories(tester, width: 600);

    await _tap(tester, find.widgetWithText(FilterChip, 'Dates'));
    final picker = tester.widget<DateRangePickerDialog>(
      find.byType(DateRangePickerDialog),
    );
    Navigator.of(
      tester.element(find.byWidget(picker)),
    ).pop(DateTimeRange(start: DateTime(2026, 7), end: DateTime(2026, 8)));
    await tester.pumpAndSettle();

    expect(find.text('Ciorbă în oraș'), findsNothing);
    expect(find.text('No memories match your search.'), findsOneWidget);
  });

  testWidgets('a perspective result shows its own sync state', (tester) async {
    await _pumpMemories(tester);

    await tester.enterText(find.byType(TextField), 'picnic');
    await tester.pumpAndSettle();

    expect(find.text('Picnic by the lake'), findsOneWidget);
    expect(
      tester.widget<SyncStateLabel>(find.byType(SyncStateLabel)).perspective,
      ('2026-06-01', localProfileId),
    );
  });

  testWidgets('filters are translated to Romanian', (tester) async {
    await _pumpMemories(tester, locale: 'ro');

    for (final label in const [
      'Perioadă',
      'Autor',
      'Vizibilitate',
      'Cu fotografii',
      'Momente importante',
    ]) {
      expect(find.widgetWithText(FilterChip, label), findsOneWidget);
    }
  });
}
