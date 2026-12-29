import 'dart:ui' show Tristate;

import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/ui/update_notice.dart';
import 'package:lovely_app/ui/widgets.dart';

import 'test_support.dart';

const _phone = Size(400, 800);
const _tallPhone = Size(400, 4000);
const _smallPhone = Size(360, 740);
final _today = DateTime(2026, 12, 12, 12);
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpx'
    'mwAAAABJRU5ErkJggg==';
const _routes = [
  '/',
  '/memories',
  '/dates',
  '/us',
  '/day/2026-12-12',
  '/trash',
  '/versions',
  '/journal',
];

class _PendingUpdate extends UpdateNotifier {
  @override
  AvailableUpdate? build() => (version: '9.9.9', required: false);

  @override
  Future<void> check() async {}
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Size size = _tallPhone,
  String locale = 'en',
  String theme = 'light',
  double textScale = 1,
  bool updateAvailable = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final seed = AppData.seed();
  final data = seed.copyWith(
    locale: locale,
    themeMode: theme,
    welcomeSeen: true,
    viewYear: _today.year,
    viewMonth: _today.month,
    selectedDay: _today.day,
    anniversaryDate: '2020-12-12',
    entries: [
      MemoryEntry(
        id: 'withPhoto',
        day: '2026-12-12',
        kind: EntryKind.note,
        body: 'Walk',
        createdAt: _today,
        photos: const [_png],
      ),
      MemoryEntry(
        id: 'trashed',
        day: '2026-12-02',
        kind: EntryKind.note,
        body: 'Old note',
        createdAt: _today,
        deletedAt: _today,
      ),
      ...seed.entries,
    ],
  );
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _today),
        if (updateAvailable) updateProvider.overrideWith(_PendingUpdate.new),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(LovelyApp)));
}

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String route,
) async {
  container.read(routerProvider).go(route);
  await tester.pumpAndSettle();
}

Future<void> _openAddSheet(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
}

Future<void> _expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  for (final theme in ['light', 'dark']) {
    for (final route in _routes) {
      testWidgets('$route meets the guidelines in $theme', (tester) async {
        final semantics = tester.ensureSemantics();
        final container = await _pumpApp(tester, theme: theme);
        await _go(tester, container, route);

        await _expectGuidelines(tester);
        semantics.dispose();
      });
    }

    testWidgets('the editor meets the guidelines in $theme', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpApp(tester, theme: theme);
      await _openAddSheet(tester);

      await _expectGuidelines(tester);
      semantics.dispose();
    });
  }

  for (final theme in ['light', 'dark']) {
    testWidgets('the update notice meets the guidelines in $theme', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpApp(tester, theme: theme, updateAvailable: true);
      expect(find.byType(MaterialBanner), findsOneWidget);

      await _expectGuidelines(tester);
      semantics.dispose();
    });
  }

  for (final locale in ['en', 'ro']) {
    testWidgets('the update notice fits text at 200 % in $locale', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        size: _smallPhone,
        locale: locale,
        textScale: 2,
        updateAvailable: true,
      );

      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in ['en', 'ro']) {
    testWidgets('text at 200 % does not overflow in $locale', (tester) async {
      final container = await _pumpApp(
        tester,
        size: _smallPhone,
        locale: locale,
        textScale: 2,
      );
      for (final route in _routes) {
        await _go(tester, container, route);
        expect(tester.takeException(), isNull, reason: route);
      }
      await _go(tester, container, '/');
      await _openAddSheet(tester);
      expect(tester.takeException(), isNull, reason: 'editor');
    });
  }

  testWidgets('a calendar day is announced with what it holds', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpApp(tester, size: _phone);

    expect(
      find.bySemanticsLabel(
        RegExp(r'^12 December, Today, \d+ memor.*, has photos.*anniversary'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('3 December'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a photo thumbnail says its position', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await _pumpApp(tester);
    await _go(tester, container, '/day/2026-12-12');

    expect(find.bySemanticsLabel(RegExp('^Photo 1 of ')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a photo is removed with the keyboard', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpApp(tester);
    await _openAddSheet(tester);
    final remove = find.bySemanticsLabel('Remove photo');
    expect(remove, findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final node = tester.getSemantics(remove).getSemanticsData();
      if (node.flagsCollection.isFocused == Tristate.isTrue) {
        break;
      }
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(remove, findsNothing);
    semantics.dispose();
  });

  testWidgets('the Us fields are not touching each other', (tester) async {
    final container = await _pumpApp(tester);
    await _go(tester, container, '/us');
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));

    expect(
      tester.getTopLeft(fields.at(2)).dy -
          tester.getBottomLeft(fields.at(1)).dy,
      greaterThanOrEqualTo(12),
    );
  });

  testWidgets('reduced motion turns photos without animating', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final container = await _pumpApp(tester, size: _phone);
    await _go(tester, container, '/day/2026-12-12');
    final thumbnail = find
        .ancestor(of: find.byType(MemoryPhoto), matching: find.byType(InkWell))
        .first;
    await tester.ensureVisible(thumbnail);
    await tester.tap(thumbnail);
    await tester.pumpAndSettle();
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);

    expect(pages.page, pages.page!.roundToDouble());
  });
}
