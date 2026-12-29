import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';

import 'test_support.dart';

void main() {
  test('A failed local write never logs the memory text', () async {
    final db = await openMemoryDatabase(seed: AppData());
    await db.customStatement(
      'CREATE TRIGGER refuse_bodies BEFORE INSERT ON entry_bodies '
      "BEGIN SELECT RAISE(ABORT, 'refused'); END",
    );
    final logged = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logged.add(message ?? '');
    addTearDown(() => debugPrint = original);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(AppData()),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(appDataProvider.notifier);

    notifier.addEntry(
      MemoryEntry(
        id: 'secret',
        day: '2026-12-12',
        title: 'SECRET TITLE',
        body: 'SECRET BODY',
        createdAt: DateTime.utc(2026),
      ),
    );
    await notifier.pendingWrites;

    expect(logged.join(), contains('local write failed'));
    expect(logged.join(), isNot(contains('SECRET')));
  });
}
