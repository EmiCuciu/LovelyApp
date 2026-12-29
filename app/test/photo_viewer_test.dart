import 'dart:convert';

import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/day_pages_repository.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/day_screen.dart';
import 'package:lovely_app/ui/photo_viewer.dart';
import 'package:lovely_app/ui/widgets.dart';

import 'test_support.dart';

const _day = '2026-12-12';

String _photo(int width) =>
    base64Encode(img.encodePng(img.Image(width: width, height: 2)));

void main() {
  final first = _photo(2);
  final second = _photo(3);
  final hidden = _photo(4);
  final seed = AppData(
    entries: [
      MemoryEntry(
        id: 'mine',
        day: _day,
        kind: EntryKind.note,
        photos: [first, second],
        createdAt: DateTime(2026, 12, 12),
      ),
      MemoryEntry(
        id: 'theirs',
        day: _day,
        authorId: 'partner',
        kind: EntryKind.note,
        visibility: Visibility.private,
        photos: [hidden],
        createdAt: DateTime(2026, 12, 12),
      ),
    ],
  );

  test('the chosen cover survives a reload', () async {
    final db = await openMemoryDatabase(seed: seed);

    await DayPagesRepository(db).setCover(_day, second);
    await DayPagesRepository(db).setCover(_day, 'media:missing');

    expect((await loadAppData(db))!.covers, {_day: second});
  });

  testWidgets('browses the readable photos and picks the header', (
    tester,
  ) async {
    late AppDatabase db;
    await tester.runAsync(
      () async => db = await openMemoryDatabase(seed: seed),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          initialAppDataProvider.overrideWithValue(seed),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: DayDetail(day: _day)),
          ),
        ),
      ),
    );
    MemoryPhoto header() =>
        tester.widget<MemoryPhoto>(find.byType(MemoryPhoto).first);
    expect(header().data, first);

    final tile = find
        .ancestor(of: find.byType(MemoryPhoto), matching: find.byType(InkWell))
        .first;
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Header photo'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous photo'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.tap(find.text('Use as header'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(PhotoViewer), findsNothing);
    expect(header().data, second);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
