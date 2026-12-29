import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/day_screen.dart';

import 'test_support.dart';

const _day = '2026-03-10';

class _Today extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 3, 10);
}

Perspective _mine({String body = 'My words', bool ready = false}) =>
    Perspective(day: _day, authorId: localProfileId, body: body, ready: ready);

Perspective _theirs({
  String body = 'Their words',
  bool ready = false,
  bool revealedEarly = false,
}) => Perspective(
  day: _day,
  authorId: localPartnerProfileId,
  body: body,
  ready: ready,
  revealedEarly: revealedEarly,
);

MemoryEntry _capsule(
  String id, {
  String day = _day,
  String authorId = localPartnerProfileId,
  String reveal = _day,
  String body = 'Capsule words',
}) => MemoryEntry(
  id: id,
  day: day,
  authorId: authorId,
  kind: EntryKind.capsule,
  visibility: Visibility.sealed,
  revealDate: reveal,
  body: body,
  createdAt: DateTime(2026),
);

Future<ProviderContainer> _pump(WidgetTester tester, AppData data) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 2400);
  addTearDown(tester.view.reset);
  final db = await openMemoryDatabase(seed: data);
  final router = GoRouter(
    initialLocation: '/day/$_day',
    routes: [
      GoRoute(
        path: '/day/:date',
        builder: (context, state) =>
            DayScreen(day: state.pathParameters['date']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(data),
      todayProvider.overrideWith(_Today.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Perspective _saved(ProviderContainer container) => container
    .read(appDataProvider)
    .perspectives
    .singleWhere((p) => p.authorId == localProfileId);

void main() {
  testWidgets('write, mark ready, then reveal only your own early', (
    tester,
  ) async {
    final container = await _pump(tester, const AppData());

    expect(find.text('Mark ready'), findsNothing);
    await _tap(tester, 'Write');
    await tester.enterText(find.byType(TextField), '  My words ');
    await _tap(tester, 'Save memory');
    expect(find.text('My words'), findsOneWidget);
    expect(find.text('Writing'), findsOneWidget);

    await _tap(tester, 'Mark ready');
    expect(_saved(container).ready, isTrue);
    expect(find.text('Write'), findsNothing);
    expect(find.text('Ready'), findsOneWidget);

    expect(find.text('Reveal mine now'), findsOneWidget);
    await _tap(tester, 'Reveal mine now');
    expect(_saved(container).revealedEarly, isTrue);
    expect(find.text('Revealed'), findsOneWidget);
    expect(find.text('Reveal mine now'), findsNothing);
    await container.read(appDataProvider.notifier).pendingWrites;
  });

  testWidgets('cancelling the editor keeps the draft', (tester) async {
    final container = await _pump(tester, AppData(perspectives: [_mine()]));

    await _tap(tester, 'Write');
    await _tap(tester, 'Cancel');

    expect(_saved(container).body, 'My words');
  });

  for (final (theirs, status, text) in [
    (_theirs(), 'Writing', 'Waiting for Partner to mark ready...'),
    (
      _theirs(ready: true),
      'Ready',
      'Partner is ready. It opens when you both are.',
    ),
    (_theirs(ready: true, revealedEarly: true), 'Revealed', 'Their words'),
  ]) {
    testWidgets('the partner card shows $status', (tester) async {
      await _pump(tester, AppData(perspectives: [theirs]));

      expect(find.text(status), findsWidgets);
      expect(find.text(text), findsOneWidget);
      expect(find.text('Reveal mine now'), findsNothing);
    });
  }

  testWidgets('both ready opens both, waiting for the text if needed', (
    tester,
  ) async {
    await _pump(
      tester,
      AppData(
        perspectives: [
          _mine(ready: true),
          _theirs(body: '', ready: true),
        ],
      ),
    );

    expect(find.text('Revealed'), findsNWidgets(2));
    expect(find.text('Arrives with the next sync.'), findsOneWidget);
  });

  testWidgets('both capsules of a day are shown', (tester) async {
    await _pump(
      tester,
      AppData(
        entries: [
          _capsule('theirs', body: ''),
          _capsule('mine', authorId: localProfileId, reveal: '2026-04-01'),
        ],
      ),
    );

    expect(find.text('Hidden until April 1, 2026.'), findsNothing);
    expect(find.textContaining('Hidden until'), findsOneWidget);
    expect(find.text('Capsule opened.'), findsOneWidget);
    expect(find.text('Arrives with the next sync.'), findsOneWidget);
  });

  testWidgets('the reveal date links back to the capsule', (tester) async {
    await _pump(tester, AppData(entries: [_capsule('old', day: '2026-01-05')]));
    expect(find.text('Capsule words'), findsNothing);

    await tester.tap(find.textContaining('Open the time capsule from'));
    await tester.pumpAndSettle();

    expect(find.text('Capsule words'), findsOneWidget);
    expect(find.textContaining('Open the time capsule from'), findsNothing);
  });
}
