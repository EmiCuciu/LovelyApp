import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/day_screen.dart';
import 'package:lovely_app/ui/memories_screen.dart';
import 'package:lovely_app/ui/trash_screen.dart';
import 'package:lovely_app/ui/widgets.dart';

import 'test_support.dart';

Future<({AppDatabase db, AppData data})> _seed(AppData data) async {
  final db = await openMemoryDatabase(seed: data);
  return (db: db, data: data);
}

Widget testApp(AppDatabase db, AppData data, Widget home) => ProviderScope(
  overrides: [
    databaseProvider.overrideWithValue(db),
    initialAppDataProvider.overrideWithValue(data),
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
  test('Old demo perspective body keys still localize', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ro'));
    expect(
      localizedEntryText('Stored English', 'alexNote', l10n),
      l10n.demoPerspectiveNote,
    );
    expect(
      localizedEntryText('Stored English', 'miaNote', l10n),
      l10n.demoPerspectiveReply,
    );
  });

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
    final seed = await _seed(data);
    await tester.pumpWidget(
      testApp(seed.db, seed.data, const Scaffold(body: MemoriesScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOP SECRET'), findsNothing);
    expect(find.text('Hidden until reveal date.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'TOP SECRET');
    await tester.pump();
    expect(find.text('Capsule'), findsNothing);
  });

  testWidgets('My entry renders with my profile display name', (tester) async {
    final data = AppData(
      profiles: const [
        Profile(id: localProfileId, displayName: 'Alexandru'),
        Profile(id: localPartnerProfileId, displayName: 'Ioana'),
      ],
      perspectives: const [
        Perspective(
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'MY DRAFT',
          ready: true,
        ),
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'PARTNER READY',
          ready: true,
        ),
      ],
    );
    final seed = await _seed(data);
    await tester.pumpWidget(
      testApp(
        seed.db,
        seed.data,
        const Scaffold(
          body: SingleChildScrollView(child: DayDetail(day: '2026-12-12')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alexandru'), findsOneWidget);
    expect(find.text('Ioana'), findsOneWidget);
    expect(find.text('MY DRAFT'), findsOneWidget);
    expect(find.text('PARTNER READY'), findsOneWidget);
  });

  testWidgets('Partner perspective stays sealed until both are ready', (
    tester,
  ) async {
    final data = AppData(
      profiles: const [
        Profile(id: localProfileId, displayName: 'Alexandru'),
        Profile(id: localPartnerProfileId, displayName: 'Ioana'),
      ],
      perspectives: const [
        Perspective(
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'MY DRAFT',
        ),
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'PARTNER SECRET',
          ready: true,
        ),
      ],
    );
    final seed = await _seed(data);
    await tester.pumpWidget(
      testApp(
        seed.db,
        seed.data,
        const Scaffold(
          body: SingleChildScrollView(child: DayDetail(day: '2026-12-12')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MY DRAFT'), findsOneWidget);
    expect(find.text('PARTNER SECRET'), findsNothing);
    expect(
      find.text('Ioana is ready. It opens when you both are.'),
      findsOneWidget,
    );
  });

  testWidgets('Local demo falls back to You and Partner labels', (
    tester,
  ) async {
    final data = AppData(
      profiles: const [Profile(id: localProfileId)],
      perspectives: const [
        Perspective(
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'MY DRAFT',
        ),
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'PARTNER DRAFT',
        ),
      ],
    );
    final seed = await _seed(data);
    await tester.pumpWidget(
      testApp(
        seed.db,
        seed.data,
        const Scaffold(
          body: SingleChildScrollView(child: DayDetail(day: '2026-12-12')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You'), findsOneWidget);
    expect(find.text('Partner'), findsOneWidget);
    expect(find.text('MY DRAFT'), findsOneWidget);
    expect(find.text('PARTNER DRAFT'), findsNothing);
  });

  testWidgets('Discreet mode hides photo content', (tester) async {
    final seed = await _seed(const AppData(discreet: true));
    await tester.pumpWidget(
      testApp(
        seed.db,
        seed.data,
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
    final seed = await _seed(data);
    await tester.pumpWidget(testApp(seed.db, seed.data, const TrashScreen()));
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
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TrashScreen)),
    );
    await container.read(appDataProvider.notifier).pendingWrites;
    expect(find.text('Trash is empty.'), findsOneWidget);
  });
}

class _FixedTodayNotifier extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 12, 15);

  @override
  void refresh() {}
}
