import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/ui/day_screen.dart';

import 'test_support.dart';

final _today = DateTime(2026, 12, 12, 12);
const _day = '2026-12-12';
const _pixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
const _secrets = [
  'Partner diary',
  'Partner sealed words',
  'Partner capsule words',
  'Partner surprise',
  'Partner private date',
  'Partner sealed date',
  'Partner binned diary',
  'Partner binned words',
  'Partner binned note',
];

MemoryEntry _partner(
  String text, {
  EntryKind kind = EntryKind.note,
  Visibility visibility = Visibility.shared,
  String? revealDate,
  bool capsuleVisibleToPartner = true,
  DateTime? deletedAt,
}) => MemoryEntry(
  id: text,
  day: _day,
  authorId: localPartnerProfileId,
  kind: kind,
  visibility: visibility,
  body: kind == EntryKind.milestone ? '' : text,
  title: kind == EntryKind.milestone ? text : '',
  revealDate: revealDate,
  capsuleVisibleToPartner: capsuleVisibleToPartner,
  photos: const [_pixel],
  createdAt: _today,
  deletedAt: deletedAt,
);

final _entries = [
  _partner('Partner diary', visibility: Visibility.private),
  _partner('Partner sealed words', visibility: Visibility.sealed),
  _partner(
    'Partner capsule words',
    kind: EntryKind.capsule,
    revealDate: '2027-01-01',
  ),
  _partner(
    'Partner surprise',
    kind: EntryKind.capsule,
    visibility: Visibility.secretCapsule,
    capsuleVisibleToPartner: false,
    revealDate: '2027-01-01',
  ),
  _partner(
    'Partner private date',
    kind: EntryKind.milestone,
    visibility: Visibility.private,
  ),
  _partner(
    'Partner sealed date',
    kind: EntryKind.milestone,
    visibility: Visibility.sealed,
  ),
  _partner(
    'Partner binned diary',
    visibility: Visibility.private,
    deletedAt: _today,
  ),
  _partner(
    'Partner binned words',
    visibility: Visibility.sealed,
    deletedAt: _today,
  ),
  _partner('Partner binned note', deletedAt: _today),
  MemoryEntry(
    id: 'my-binned',
    day: _day,
    authorId: localProfileId,
    body: 'My binned note',
    createdAt: _today,
    deletedAt: _today,
  ),
];

Future<ProviderContainer> _pump(
  WidgetTester tester,
  String path, {
  Size size = const Size(400, 2000),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final data = AppData(
    welcomeSeen: true,
    viewYear: _today.year,
    viewMonth: _today.month,
    selectedDay: _today.day,
    entries: _entries,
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
  container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return container;
}

void _expectNoSecrets() {
  for (final secret in _secrets) {
    expect(find.textContaining(secret), findsNothing, reason: secret);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the day page shows no partner text or photos', (tester) async {
    await _pump(tester, '/day/$_day');

    _expectNoSecrets();
    expect(find.byType(Image), findsNothing);
    expect(find.text('Sealed'), findsWidgets);
  });

  testWidgets('the editor opened from the day page starts empty', (
    tester,
  ) async {
    await _pump(tester, '/day/$_day');

    await _tap(
      tester,
      find.descendant(
        of: find.byType(DayDetail),
        matching: find.text('+ Add memory'),
      ),
    );
    for (final kind in const ['Time capsule', 'Milestone', 'Note']) {
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AddSheet),
          matching: find.widgetWithText(ChoiceChip, kind),
        ),
      );
      final fields = tester.widgetList<TextField>(
        find.descendant(
          of: find.byType(AddSheet),
          matching: find.byType(TextField),
        ),
      );
      for (final field in fields) {
        expect(field.controller!.text, isEmpty, reason: kind);
      }
      expect(find.byType(Image), findsNothing);
    }
  });

  testWidgets('the calendar cover and its day pane stay clean', (tester) async {
    await _pump(tester, '/', size: const Size(1280, 2000));

    _expectNoSecrets();
    expect(find.byIcon(Icons.photo), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a sealed search result opens without its text', (tester) async {
    await _pump(tester, '/memories', size: const Size(1280, 2000));

    await tester.enterText(find.byType(TextField), _day);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Sealed').first);

    expect(find.byType(DayDetail), findsOneWidget);
    _expectNoSecrets();
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('dates and trash show no partner content', (tester) async {
    final container = await _pump(tester, '/dates');
    _expectNoSecrets();

    container.read(routerProvider).go('/trash');
    await tester.pumpAndSettle();
    _expectNoSecrets();
    expect(find.text('My binned note'), findsOneWidget);
  });

  testWidgets('emptying the trash keeps the rows it does not list', (
    tester,
  ) async {
    final container = await _pump(tester, '/trash');

    await _tap(tester, find.text('Empty trash'));
    await _tap(tester, find.text('Delete forever'));
    await container.read(appDataProvider.notifier).pendingWrites;

    final left = await container.read(entriesRepositoryProvider).all();
    final ids = left.map((entry) => entry.id);
    expect(ids, isNot(contains('my-binned')));
    expect(
      ids,
      containsAll([
        'Partner binned diary',
        'Partner binned words',
        'Partner binned note',
      ]),
    );
  });

  testWidgets('the capsule card and editor prefer your own capsule', (
    tester,
  ) async {
    final container = await _pump(tester, '/day/$_day');
    container
        .read(appDataProvider.notifier)
        .addEntry(
          MemoryEntry(
            id: 'my-capsule',
            day: _day,
            authorId: localProfileId,
            kind: EntryKind.capsule,
            body: 'My capsule',
            revealDate: _day,
            createdAt: _today,
          ),
        );
    await tester.pumpAndSettle();

    expect(find.text('My capsule'), findsOneWidget);
    await _tap(
      tester,
      find.descendant(
        of: find.byType(DayDetail),
        matching: find.text('+ Add memory'),
      ),
    );
    expect(find.widgetWithText(TextField, 'My capsule'), findsOneWidget);
    await container.read(appDataProvider.notifier).pendingWrites;
  });
}
