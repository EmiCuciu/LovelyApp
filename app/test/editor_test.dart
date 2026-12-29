import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/ui/day_screen.dart';
import 'package:lovely_app/ui/sync_state_label.dart';
import 'package:lovely_app/ui/main_shell.dart';

import 'test_support.dart';

const _day = '2026-12-12';
const _pixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('entry kinds keep independent editor state', (tester) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'note',
            day: _day,
            body: 'Note body',
            photos: const [_pixel],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
          MemoryEntry(
            id: 'capsule',
            day: _day,
            kind: EntryKind.capsule,
            body: 'Capsule body',
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        ],
      ),
    );

    expect(_bodyController(tester).text, 'Capsule body');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Note'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Draft note');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Time capsule'));
    await tester.pump();
    expect(_bodyController(tester).text, 'Capsule body');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    expect(_bodyController(tester).text, isEmpty);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Note'));
    await tester.pump();
    expect(_bodyController(tester).text, 'Draft note');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'New milestone');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final entries = container.read(appDataProvider).entries;
    final milestone = entries.singleWhere(
      (entry) => entry.kind == EntryKind.milestone,
    );
    expect(milestone.title, 'New milestone');
    expect(milestone.body, isEmpty);
    expect(milestone.photos, isEmpty);
    expect(
      entries.singleWhere((entry) => entry.id == 'note').body,
      'Note body',
    );
    expect(
      entries.singleWhere((entry) => entry.id == 'capsule').body,
      'Capsule body',
    );
  });

  for (final recurrence in ['monthly', 'yearly']) {
    testWidgets('saving preserves $recurrence recurrence and entry metadata', (
      tester,
    ) async {
      final createdAt = DateTime.utc(2024, 4, 8, 10, 30);
      final container = await _pumpEditor(
        tester,
        AppData(
          entries: [
            MemoryEntry(
              id: 'milestone',
              day: _day,
              authorId: localPartnerProfileId,
              kind: EntryKind.milestone,
              title: 'Anniversary',
              recurrence: recurrence,
              photoUrls: const ['https://example.com/memory.jpg'],
              createdAt: createdAt,
            ),
          ],
        ),
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, 'Our anniversary');
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await _flushWrites(container);

      final saved = container.read(appDataProvider).entries.single;
      expect(saved.id, 'milestone');
      expect(saved.authorId, localPartnerProfileId);
      expect(saved.title, 'Our anniversary');
      expect(saved.recurrence, recurrence);
      expect(saved.photoUrls, ['https://example.com/memory.jpg']);
      expect(saved.createdAt, createdAt);
    });
  }

  testWidgets('revealing a secret capsule to partner normalizes visibility', (
    tester,
  ) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'capsule',
            day: _day,
            kind: EntryKind.capsule,
            visibility: Visibility.secretCapsule,
            capsuleVisibleToPartner: false,
            body: 'Hidden note',
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        ],
      ),
    );

    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final saved = container.read(appDataProvider).entries.single;
    expect(saved.capsuleVisibleToPartner, isTrue);
    expect(saved.visibility, Visibility.sealed);
  });

  for (final (existing, toggle, expected) in [
    (null, false, Visibility.sealed),
    (null, true, Visibility.secretCapsule),
    (Visibility.private, false, Visibility.private),
  ]) {
    testWidgets('a capsule is saved as ${expected.name}', (tester) async {
      final container = await _pumpEditor(
        tester,
        AppData(
          entries: [
            if (existing != null)
              MemoryEntry(
                id: 'capsule',
                day: _day,
                kind: EntryKind.capsule,
                visibility: existing,
                body: 'Hidden note',
                createdAt: DateTime.utc(2026, 1, 1),
              ),
          ],
        ),
      );
      if (existing == null) {
        await tester.tap(find.widgetWithText(ChoiceChip, 'Time capsule'));
        await tester.pump();
        await tester.enterText(find.byType(TextField).first, 'Hidden note');
      }

      expect(find.widgetWithText(ChoiceChip, 'Sealed'), findsNothing);
      expect(
        find.byType(CheckboxListTile),
        existing == Visibility.private ? findsNothing : findsOneWidget,
      );
      if (toggle) {
        await tester.ensureVisible(find.byType(CheckboxListTile));
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pump();
      }
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await _flushWrites(container);

      final saved = container.read(appDataProvider).entries.single;
      expect(saved.visibility, expected);
    });
  }

  testWidgets('remote-only photo note is not deleted on save', (tester) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'remote-note',
            day: _day,
            photoUrls: const ['https://example.com/memory.jpg'],
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
    );

    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final saved = container.read(appDataProvider).entries.single;
    expect(saved.isDeleted, isFalse);
    expect(saved.photoUrls, ['https://example.com/memory.jpg']);
  });

  testWidgets('unchanged note preserves its localization key', (tester) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'localized-note',
            day: _day,
            body: 'Localized note',
            bodyKey: 'demoSharedNote',
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
    );

    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final saved = container.read(appDataProvider).entries.single;
    expect(saved.body, 'Localized note');
    expect(saved.bodyKey, 'demoSharedNote');
  });

  testWidgets('unchanged milestone preserves its localization key', (
    tester,
  ) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'localized-milestone',
            day: _day,
            kind: EntryKind.milestone,
            title: 'Anniversary',
            titleKey: 'milestoneAnniversary',
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final saved = container.read(appDataProvider).entries.single;
    expect(saved.title, 'Anniversary');
    expect(saved.titleKey, 'milestoneAnniversary');
  });

  for (final day in ['2023-01-10', '2036-01-10']) {
    testWidgets('reveal date picker supports $day', (tester) async {
      await _pumpEditor(
        tester,
        AppData(
          entries: [
            MemoryEntry(
              id: 'capsule',
              day: day,
              kind: EntryKind.capsule,
              revealDate: day,
              createdAt: DateTime.parse(day),
            ),
          ],
        ),
        day: day,
      );

      await tester.tap(find.byIcon(Icons.event_available_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a milestone saves the chosen recurrence', (tester) async {
    final container = await _pumpEditor(tester, const AppData());

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'First date');
    await tester.tap(find.widgetWithText(ChoiceChip, 'yearly'));
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    expect(container.read(milestoneProvider).single.recurrence, 'yearly');
  });

  testWidgets('a partner milestone offers only title and recurrence', (
    tester,
  ) async {
    await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'theirs',
            day: _day,
            authorId: 'partner',
            kind: EntryKind.milestone,
            title: 'Theirs',
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Only me'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'once'), findsOneWidget);
  });

  testWidgets('a saved partner edit keeps note, photos and visibility', (
    tester,
  ) async {
    final container = await _pumpEditor(
      tester,
      AppData(
        entries: [
          MemoryEntry(
            id: 'theirs',
            day: _day,
            authorId: 'partner',
            kind: EntryKind.milestone,
            title: 'Theirs',
            body: 'Their note',
            photos: const [_pixel],
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Renamed');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _flushWrites(container);

    final saved = container.read(milestoneProvider).single;
    expect(saved.title, 'Renamed');
    expect(saved.body, 'Their note');
    expect(saved.photos, [_pixel]);
    expect(saved.visibility, Visibility.shared);
    expect(saved.authorId, 'partner');
  });

  testWidgets('a partner milestone stays openable beside your own', (
    tester,
  ) async {
    await _pumpEditor(
      tester,
      AppData(
        entries: [
          for (final (id, author) in [
            ('Mine', localProfileId),
            ('Theirs', 'partner'),
          ])
            MemoryEntry(
              id: id,
              day: _day,
              authorId: author,
              kind: EntryKind.milestone,
              title: id,
              createdAt: DateTime.utc(2026),
            ),
        ],
      ),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestone'));
    await tester.pump();
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Theirs'));
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Theirs',
    );
  });

  testWidgets('the anniversary day has no sync label', (tester) async {
    final container = await _containerFor(
      const AppData(anniversaryDate: '2024-12-12'),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: DayDetail(day: _day)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Marked as a special day'), findsOneWidget);
    expect(find.byType(SyncStateLabel), findsNothing);
  });

  testWidgets('the couple anniversary is listed as a yearly milestone', (
    tester,
  ) async {
    final container = await _containerFor(
      const AppData(anniversaryDate: '2024-02-29'),
    );

    final anniversary = container.read(milestoneProvider).single;

    expect(anniversary.id, anniversaryMilestoneId);
    expect(anniversary.recurrence, 'yearly');
  });

  testWidgets('FAB uses the open day and is hidden outside calendar routes', (
    tester,
  ) async {
    final container = await _containerFor(
      const AppData(
        welcomeSeen: true,
        viewYear: 2026,
        viewMonth: 12,
        selectedDay: 8,
      ),
    );
    final router = GoRouter(
      routes: [
        ShellRoute(
          builder: (context, state, child) => MainShell(child: child),
          routes: [
            for (final path in ['/', '/day/:date', '/memories', '/dates'])
              GoRoute(
                path: path,
                builder: (context, state) => const SizedBox.expand(),
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    router.go('/day/2026-12-22');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(tester.widget<AddSheet>(find.byType(AddSheet)).day, '2026-12-22');

    router.go('/memories');
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);

    router.go('/dates');
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}

Future<ProviderContainer> _pumpEditor(
  WidgetTester tester,
  AppData data, {
  String day = _day,
}) async {
  final container = await _containerFor(data);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAddSheet(context, day),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open editor'));
  await tester.pumpAndSettle();
  return container;
}

class _FixedToday extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 12, 12);
}

Future<ProviderContainer> _containerFor(AppData data) async {
  final db = await openMemoryDatabase(seed: data);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(data),
      todayProvider.overrideWith(_FixedToday.new),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _flushWrites(ProviderContainer container) =>
    container.read(appDataProvider.notifier).pendingWrites;

TextEditingController _bodyController(WidgetTester tester) =>
    tester.widgetList<TextField>(find.byType(TextField)).last.controller!;
