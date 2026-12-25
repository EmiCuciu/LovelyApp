import 'package:drift/drift.dart'
    show QueryExecutor, QueryInterceptor, ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/storage_quota.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/data/repositories/media_repository.dart';
import 'package:lovely_app/data/repositories/storage_usage_repository.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';

import 'test_support.dart';

Future<void> _addPhotos(AppDatabase db) async {
  final media = MediaRepository(db);
  for (final (id, path) in [('uploaded', 'c/o/uploaded'), ('local', null)]) {
    await media.add(
      MediaAttachment(
        id: id,
        localBase64: 'A' * 4000,
        storagePath: path,
        byteSize: 3000,
      ),
    );
  }
}

class _TextNumbers extends QueryInterceptor {
  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async => [
    for (final row in await executor.runSelect(statement, args))
      {for (final entry in row.entries) entry.key: '${entry.value}'},
  ];
}

void main() {
  test('reads numbers the encrypted database returns as text', () async {
    final db = AppDatabase(
      NativeDatabase.memory().interceptWith(_TextNumbers()),
    );
    addTearDown(db.close);

    final usage = await StorageUsageRepository(db).read();

    expect(usage.localBytes, greaterThan(0));
    expect(usage.uploadedBytes, 0);
  });

  test('levels follow the warning and limit thresholds', () {
    const quota = StorageQuota(limitBytes: 100, warningBytes: 80);

    expect(quota.levelOf(79), QuotaLevel.ok);
    expect(quota.levelOf(80), QuotaLevel.nearLimit);
    expect(quota.levelOf(99), QuotaLevel.nearLimit);
    expect(quota.levelOf(100), QuotaLevel.full);
  });

  test('measures the database and only counts uploaded photos', () async {
    final db = await openMemoryDatabase();
    final repository = StorageUsageRepository(db);
    expect((await repository.read()).uploadedBytes, 0);

    await _addPhotos(db);
    final usage = await repository.read();

    expect(usage.uploadedBytes, 3000);
    expect(usage.localBytes, greaterThan(8000));
  });

  for (final (locale, title, uploaded, warning, limit, quota) in [
    ('en', 'Storage', 'Uploaded photos (estimate)', null, null, null),
    (
      'en',
      'Storage',
      'Uploaded photos (estimate)',
      'Cloud photo storage is almost full.',
      '0.0 MB of 0.0 MB',
      const StorageQuota(limitBytes: 4000, warningBytes: 2000),
    ),
    (
      'ro',
      'Spațiu de stocare',
      'Fotografii încărcate (estimare)',
      'Spațiul pentru fotografii din cloud este plin.',
      '0,0 MB din 0,0 MB',
      const StorageQuota(limitBytes: 3000, warningBytes: 2000),
    ),
  ]) {
    testWidgets('shows storage in $locale with ${warning ?? 'no warning'}', (
      tester,
    ) async {
      final db = await openMemoryDatabase();
      await _addPhotos(db);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(AppData(locale: locale)),
            if (quota != null) storageQuotaProvider.overrideWithValue(quota),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
      expect(find.text(uploaded), findsOneWidget);
      if (warning != null) {
        expect(find.text(warning), findsOneWidget);
        expect(find.text(limit!), findsOneWidget);
      } else {
        expect(find.textContaining('full'), findsNothing);
      }
    });
  }
}
