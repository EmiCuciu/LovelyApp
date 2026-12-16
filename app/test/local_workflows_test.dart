import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/day_screen.dart';
import 'package:lovely_app/ui/memories_screen.dart';
import 'package:lovely_app/ui/trash_screen.dart';
import 'package:lovely_app/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> mockData(AppData data) async {
  SharedPreferences.setMockInitialValues({storageKey: data.encode()});
  return SharedPreferences.getInstance();
}

Widget testApp(SharedPreferences prefs, Widget home) => ProviderScope(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    todayProvider.overrideWith(() => _FixedTodayNotifier()),
  ],
  child: MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: home,
  ),
);

void main() {
  testWidgets('Locked capsule content and photos stay out of Memories', (
    tester,
  ) async {
    final data = AppData(
      entries: [
        MemoryEntry(
          id: 'locked',
          day: '2026-12-12',
          kind: EntryKind.capsule,
          body: 'TOP SECRET',
          photos: const ['invalid'],
          revealDate: '2026-12-30',
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
    final prefs = await mockData(data);
    await tester.pumpWidget(
      testApp(prefs, const Scaffold(body: MemoriesScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOP SECRET'), findsNothing);
    expect(find.text('Hidden until reveal date.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'TOP SECRET');
    await tester.pump();
    expect(find.text('Capsule'), findsNothing);
  });

  testWidgets('Partner perspective stays sealed until both are ready', (
    tester,
  ) async {
    final data = AppData(
      perspectives: const [
        Perspective(day: '2026-12-12', author: 'Alex', body: 'ALEX DRAFT'),
        Perspective(
          day: '2026-12-12',
          author: 'Mia',
          body: 'MIA SECRET',
          ready: true,
        ),
      ],
    );
    final prefs = await mockData(data);
    await tester.pumpWidget(
      testApp(
        prefs,
        const Scaffold(
          body: SingleChildScrollView(child: DayDetail(day: '2026-12-12')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ALEX DRAFT'), findsOneWidget);
    expect(find.text('MIA SECRET'), findsNothing);
    expect(find.text('Waiting for Mia to mark ready...'), findsWidgets);
  });

  testWidgets('Discreet mode hides photo content', (tester) async {
    final prefs = await mockData(const AppData(discreet: true));
    await tester.pumpWidget(
      testApp(
        prefs,
        const Scaffold(
          body: MemoryPhoto(data: 'invalid', width: 90, height: 90),
        ),
      ),
    );

    expect(find.byIcon(Icons.hide_image_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Permanent deletion requires confirmation', (tester) async {
    final now = DateTime.now();
    final data = AppData(
      entries: [
        MemoryEntry(
          id: 'deleted',
          day: '2026-12-12',
          createdAt: now,
          deletedAt: now,
        ),
      ],
    );
    final prefs = await mockData(data);
    await tester.pumpWidget(testApp(prefs, const TrashScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_forever_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text('Permanently delete this item? This cannot be undone.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('A saved moment'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_forever_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete forever').last);
    await tester.pumpAndSettle();
    expect(find.text('Trash is empty.'), findsOneWidget);
  });
}

class _FixedTodayNotifier extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 12, 15);

  @override
  void refresh() {}
}
