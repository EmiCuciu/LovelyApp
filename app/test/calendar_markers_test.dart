import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/date_logic.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/calendar_screen.dart';

import 'test_support.dart';

MemoryEntry _milestone(String day, String recurrence) => MemoryEntry(
  id: '$day-$recurrence',
  day: day,
  kind: EntryKind.milestone,
  recurrence: recurrence,
  createdAt: DateTime(2025),
);

void main() {
  final milestones = [
    _milestone('2025-01-31', 'monthly'),
    _milestone('2024-02-29', 'yearly'),
    _milestone('2025-02-10', 'none'),
    _milestone('2025-03-20', 'monthly'),
    _milestone('2024-03-05', 'none'),
    _milestone('2026-04-07', 'monthly'),
  ];

  for (final month in [1, 2, 3, 4]) {
    testWidgets('stars the days milestones occur on in month $month', (
      tester,
    ) async {
      final db = await openMemoryDatabase();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialAppDataProvider.overrideWithValue(
              AppData(entries: milestones, viewYear: 2025, viewMonth: month),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: CalendarScreen()),
          ),
        ),
      );

      final expected = [
        for (var day = 1; day <= DateTime(2025, month + 1, 0).day; day++)
          if (milestones.any((m) => occursOn(m, DateTime(2025, month, day))))
            '$day',
      ];
      final starred = tester
          .widgetList<Stack>(
            find.ancestor(
              of: find.byIcon(Icons.star),
              matching: find.byType(Stack),
            ),
          )
          .map((stack) => stack.children.first)
          .whereType<Center>()
          .map((center) => (center.child! as Text).data)
          .toList();

      expect(starred, expected);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
