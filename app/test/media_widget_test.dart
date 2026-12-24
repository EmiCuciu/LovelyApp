import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lovely_app/app.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/media/media_library.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/settings_repository.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:lovely_app/ui/widgets.dart';

void main() {
  late AppDatabase db;
  late String photo;

  Future<void> start(WidgetTester tester) async {
    db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      photo = await MediaLibrary(
        db,
      ).ingest(img.encodePng(img.Image(width: 900, height: 600)));
    });
  }

  Future<void> show(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: child,
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(db.close);
  }

  testWidgets('a small tile decodes the thumbnail, never the original', (
    tester,
  ) async {
    await start(tester);
    await show(
      tester,
      MaterialApp(
        home: Center(child: MemoryPhoto(data: photo, width: 88, height: 88)),
      ),
    );

    final provider =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    final bytes = (provider.imageProvider as MemoryImage).bytes;
    expect(img.decodeJpg(bytes)!.width, 320);
    expect(provider.width, lessThan(900));
    await finish(tester);
  });

  testWidgets('calendar cells decode no photo at all', (tester) async {
    await start(tester);
    final now = DateTime(2026, 12, 12);
    await show(
      tester,
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          initialAppDataProvider.overrideWithValue(
            AppData(
              welcomeSeen: true,
              entries: [
                MemoryEntry(
                  id: 'note',
                  day: '2026-12-12',
                  photos: [photo],
                  createdAt: now,
                ),
              ],
            ),
          ),
        ],
        child: const LovelyApp(),
      ),
    );

    expect(find.byIcon(Icons.photo), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await finish(tester);
  });

  testWidgets('Wi-Fi only uploads is a saved setting', (tester) async {
    await start(tester);
    await show(
      tester,
      ProviderScope(
        overrides: [initialAppDataProvider.overrideWithValue(const AppData())],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    final toggle = find.text('Upload photos on Wi-Fi only');
    await tester.ensureVisible(toggle);
    await tester.pump();
    await tester.tap(toggle);
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }

    expect(
      await tester.runAsync(() => SettingsRepository(db).wifiOnlyUploads()),
      isTrue,
    );
    await finish(tester);
  });
}
