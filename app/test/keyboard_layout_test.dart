import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/ui/day_screen.dart';
import 'package:lovely_app/ui/widgets.dart';

import 'test_support.dart';

const _wide = Size(1280, 800);
const _narrow = Size(400, 800);
final _today = DateTime(2026, 12, 12, 12);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Size size = _wide,
  bool welcomeSeen = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final data = AppData.seed().copyWith(
    locale: 'en',
    welcomeSeen: welcomeSeen,
    viewYear: _today.year,
    viewMonth: _today.month,
    selectedDay: _today.day,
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
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(LovelyApp)));
}

String _path(ProviderContainer container) =>
    container.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  LogicalKeyboardKey? modifier,
}) async {
  if (modifier != null) await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  if (modifier != null) await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

Future<void> _control(WidgetTester tester, LogicalKeyboardKey key) =>
    _press(tester, key, modifier: LogicalKeyboardKey.controlLeft);

Future<void> _alt(WidgetTester tester, LogicalKeyboardKey key) =>
    _press(tester, key, modifier: LogicalKeyboardKey.altLeft);

bool _focusIsWithin(WidgetTester tester, Finder finder) {
  final target = tester.element(finder);
  final focused = FocusManager.instance.primaryFocus?.context as Element?;
  if (focused == null) return false;
  if (focused == target) return true;
  var found = false;
  focused.visitAncestorElements((ancestor) {
    found = ancestor == target;
    return !found;
  });
  return found;
}

Future<void> _tabTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 80; i++) {
    if (_focusIsWithin(tester, finder)) return;
    await _press(tester, LogicalKeyboardKey.tab);
  }
  fail('Tab never reached $finder');
}

void main() {
  group('layout', () {
    testWidgets('wide window shows the rail, calendar and day side by side', (
      tester,
    ) async {
      await _pumpApp(tester);

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        tester.getTopLeft(find.byType(DayDetail)).dx,
        greaterThan(tester.getTopRight(find.text('December 2026')).dx),
      );
    });

    testWidgets('narrow window keeps the bottom bar and a single pane', (
      tester,
    ) async {
      final container = await _pumpApp(tester, size: _narrow);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(DayDetail), findsNothing);

      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      expect(_path(container), '/day/2026-12-15');
    });

    testWidgets('a rail window too slim for two panes still opens the day', (
      tester,
    ) async {
      final container = await _pumpApp(tester, size: const Size(940, 800));

      expect(find.byType(DayDetail), findsNothing);
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      expect(_path(container), '/day/2026-12-15');
    });

    testWidgets('wide memories show the list beside the chosen memory', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(routerProvider).go('/memories');
      await tester.pumpAndSettle();

      expect(find.byType(DayDetail), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(DayDetail)).dx,
        greaterThan(tester.getTopRight(find.byType(TextField)).dx),
      );

      String shownDay() => tester.widget<DayDetail>(find.byType(DayDetail)).day;
      final first = shownDay();
      await _tabTo(
        tester,
        find
            .ancestor(
              of: find.text('Our anniversary'),
              matching: find.byType(FocusableTap),
            )
            .first,
      );
      await _press(tester, LogicalKeyboardKey.enter);

      expect(_path(container), '/memories');
      expect(shownDay(), isNot(first));
    });

    testWidgets('the editor is a dialog when wide and a sheet when narrow', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await _press(tester, LogicalKeyboardKey.escape);

      tester.view.physicalSize = _narrow;
      await tester.pumpAndSettle();
      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(BottomSheet), findsOneWidget);
    });
  });

  group('shortcuts', () {
    testWidgets('Ctrl+N writes a note and Ctrl+S saves it', (tester) async {
      final container = await _pumpApp(tester);
      await _control(tester, LogicalKeyboardKey.keyN);
      expect(_focusIsWithin(tester, find.byType(TextField).last), isTrue);

      tester.testTextInput.enterText('Typed with the keyboard');
      await tester.pump();
      await _control(tester, LogicalKeyboardKey.keyS);

      expect(find.byType(AddSheet), findsNothing);
      expect(
        container.read(appDataProvider).entries.map((entry) => entry.body),
        contains('Typed with the keyboard'),
      );
      await container.read(appDataProvider.notifier).pendingWrites;
    });

    testWidgets('Ctrl+N on the journal opens the private editor', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(routerProvider).go('/journal');
      await tester.pumpAndSettle();

      await _control(tester, LogicalKeyboardKey.keyN);

      expect(tester.widget<AddSheet>(find.byType(AddSheet)).journal, isTrue);
    });

    testWidgets('Ctrl+N opens one editor only and Esc closes it', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _control(tester, LogicalKeyboardKey.keyN);
      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(AddSheet), findsOneWidget);

      await _press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(AddSheet), findsNothing);

      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(AddSheet), findsOneWidget);
    });

    testWidgets('Alt+arrows change the month', (tester) async {
      await _pumpApp(tester);

      await _alt(tester, LogicalKeyboardKey.arrowRight);
      expect(find.text('January 2027'), findsOneWidget);
      await _alt(tester, LogicalKeyboardKey.arrowLeft);
      await _alt(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('Ctrl+T returns to today from any screen', (tester) async {
      final container = await _pumpApp(tester);
      await _alt(tester, LogicalKeyboardKey.arrowLeft);
      container.read(routerProvider).go('/us');
      await tester.pumpAndSettle();

      await _control(tester, LogicalKeyboardKey.keyT);

      expect(_path(container), '/');
      expect(find.text('December 2026'), findsOneWidget);
      expect(container.read(appDataProvider).selectedDay, _today.day);
    });

    testWidgets('Ctrl+F focuses the memory search from any screen', (
      tester,
    ) async {
      final container = await _pumpApp(tester);

      await _control(tester, LogicalKeyboardKey.keyF);

      expect(_path(container), '/memories');
      expect(_focusIsWithin(tester, find.byType(TextField)), isTrue);

      await _control(tester, LogicalKeyboardKey.keyF);
      expect(_focusIsWithin(tester, find.byType(TextField)), isTrue);
    });

    testWidgets('Esc leaves the day page and the trash', (tester) async {
      final container = await _pumpApp(tester);
      for (final (from, to) in const [
        ('/day/2026-12-12', '/'),
        ('/trash', '/us'),
      ]) {
        container.read(routerProvider).go(from);
        await tester.pumpAndSettle();
        await _press(tester, LogicalKeyboardKey.escape);
        expect(_path(container), to);
      }
    });

    testWidgets('the welcome card takes focus and blocks shortcuts', (
      tester,
    ) async {
      final container = await _pumpApp(tester, welcomeSeen: false);

      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(AddSheet), findsNothing);

      await _press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Start exploring'), findsNothing);
      await _control(tester, LogicalKeyboardKey.keyN);
      expect(find.byType(AddSheet), findsOneWidget);
      await container.read(appDataProvider.notifier).pendingWrites;
    });
  });

  group('revisiting a day in a wide window', () {
    testWidgets('Next month then Today does not throw', (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('adding to a day left earlier does not throw', (tester) async {
      final container = await _pumpApp(tester);
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      container
          .read(appDataProvider.notifier)
          .addEntry(
            MemoryEntry(
              id: 'added-later',
              day: '2026-12-12',
              kind: EntryKind.note,
              body: 'Added while away',
              createdAt: _today,
            ),
          );
      await tester.pumpAndSettle();

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Added while away'), findsOneWidget);
      await container.read(appDataProvider.notifier).pendingWrites;
    });
  });

  group('wide memories selection', () {
    String shownDay(WidgetTester tester) =>
        tester.widget<DayDetail>(find.byType(DayDetail)).day;

    Future<String> chooseAnniversary(WidgetTester tester) async {
      final first = shownDay(tester);
      await tester.tap(find.text('Our anniversary').first);
      await tester.pumpAndSettle();
      expect(shownDay(tester), isNot(first));
      return shownDay(tester);
    }

    testWidgets('Ctrl+N writes on the selected memory day', (tester) async {
      final container = await _pumpApp(tester);
      container.read(routerProvider).go('/memories');
      await tester.pumpAndSettle();
      final chosen = await chooseAnniversary(tester);

      await _control(tester, LogicalKeyboardKey.keyN);

      expect(tester.widget<AddSheet>(find.byType(AddSheet)).day, chosen);
    });

    testWidgets('a filtered out selection falls back to the first result', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(routerProvider).go('/memories');
      await tester.pumpAndSettle();
      final chosen = await chooseAnniversary(tester);

      await tester.enterText(find.byType(TextField), 'long way home');
      await tester.pumpAndSettle();

      expect(shownDay(tester), isNot(chosen));
    });
  });

  group('keyboard focus', () {
    testWidgets('Tab goes from the rail to the calendar and then the day', (
      tester,
    ) async {
      await _pumpApp(tester);
      final order = <String>[];
      await _tabTo(
        tester,
        find.ancestor(
          of: find.byIcon(Icons.calendar_month),
          matching: find.byWidgetPredicate((widget) => widget is InkResponse),
        ),
      );
      for (var i = 0; i < 60; i++) {
        final pane = _focusIsWithin(tester, find.byType(NavigationRail))
            ? 'rail'
            : _focusIsWithin(tester, find.byType(DayDetail))
            ? 'day'
            : _focusIsWithin(tester, find.byType(FloatingActionButton))
            ? 'add'
            : 'calendar';
        if (!order.contains(pane)) order.add(pane);
        await _press(tester, LogicalKeyboardKey.tab);
      }

      expect(order.where((pane) => pane != 'add'), ['rail', 'calendar', 'day']);
    });

    testWidgets('a day is chosen with arrows and Enter', (tester) async {
      final container = await _pumpApp(tester);
      await _tabTo(tester, find.byTooltip('Previous month'));
      await _tabTo(
        tester,
        find.ancestor(of: find.text('1'), matching: find.byType(FocusableTap)),
      );

      await _press(tester, LogicalKeyboardKey.arrowRight);
      await _press(tester, LogicalKeyboardKey.arrowDown);
      await _press(tester, LogicalKeyboardKey.enter);

      expect(container.read(appDataProvider).selectedDay, 9);
    });

    testWidgets('a focused day cell draws a visible ring', (tester) async {
      await _pumpApp(tester);
      Finder ring() => find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.position == DecorationPosition.foreground &&
            (widget.decoration as BoxDecoration).border != null,
      );
      expect(ring(), findsNothing);

      await _tabTo(
        tester,
        find.ancestor(of: find.text('1'), matching: find.byType(FocusableTap)),
      );

      expect(ring(), findsOneWidget);
    });

    testWidgets('a date and the other destinations open with Enter', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      for (final (label, path) in const [
        ('Dates', '/dates'),
        ('Us', '/us'),
        ('Memories', '/memories'),
      ]) {
        await _tabTo(
          tester,
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((widget) => widget is InkResponse),
          ),
        );
        await _press(tester, LogicalKeyboardKey.enter);
        expect(_path(container), path);
      }

      container.read(routerProvider).go('/dates');
      await tester.pumpAndSettle();
      await _tabTo(
        tester,
        find.ancestor(
          of: find.text('Our anniversary'),
          matching: find.byType(FocusableTap),
        ),
      );
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_path(container), startsWith('/day/'));
    });
  });
}
