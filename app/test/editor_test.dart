import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/ui/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
              author: 'Mia',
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

      final saved = container.read(appDataProvider).entries.single;
      expect(saved.id, 'milestone');
      expect(saved.author, 'Mia');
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

    final saved = container.read(appDataProvider).entries.single;
    expect(saved.capsuleVisibleToPartner, isTrue);
    expect(saved.visibility, Visibility.shared);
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

Future<ProviderContainer> _pumpEditor(WidgetTester tester, AppData data) async {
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
              onPressed: () => showAddSheet(context, _day),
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

Future<ProviderContainer> _containerFor(AppData data) async {
  SharedPreferences.setMockInitialValues({storageKey: data.encode()});
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  addTearDown(container.dispose);
  return container;
}

TextEditingController _bodyController(WidgetTester tester) =>
    tester.widgetList<TextField>(find.byType(TextField)).last.controller!;
