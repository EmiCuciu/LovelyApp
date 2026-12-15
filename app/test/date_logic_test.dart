import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/date_logic.dart';
import 'package:lovely_app/data/models.dart';

MemoryEntry entry(String day, String recurrence) => MemoryEntry(
  id: '$day-$recurrence',
  day: day,
  kind: EntryKind.milestone,
  recurrence: recurrence,
  createdAt: DateTime.utc(2024),
);

void main() {
  test('One-off milestones keep their original year', () {
    final future = entry('2027-02-14', 'none');
    final past = entry('2024-04-08', 'none');
    final today = DateTime(2026, 12, 15);

    expect(daysUntilNext(future, today), 61);
    expect(daysUntilNext(past, today), lessThan(0));
  });

  test('Yearly and monthly recurrences choose the next valid occurrence', () {
    final today = DateTime.utc(2026, 12, 15);
    final yearly = entry('2024-12-10', 'yearly');
    final monthly = entry('2024-12-08', 'monthly');

    expect(
      daysUntilNext(yearly, today),
      DateTime.utc(2027, 12, 10).difference(today).inDays,
    );
    expect(
      daysUntilNext(monthly, today),
      DateTime.utc(2027, 1, 8).difference(today).inDays,
    );
  });

  test('Leap day and month-end recurrences clamp to valid dates', () {
    final today = DateTime.utc(2025, 3, 1);
    final leapDay = entry('2024-02-29', 'yearly');
    final monthEnd = entry('2024-01-31', 'monthly');

    expect(
      daysUntilNext(leapDay, today),
      DateTime.utc(2026, 2, 28).difference(today).inDays,
    );
    expect(daysUntilNext(monthEnd, DateTime.utc(2026, 2, 1)), 27);
  });

  test('On this day includes only earlier matching dates, newest first', () {
    final today = DateTime(2026, 12, 15);
    final entries = [
      entry('2024-12-15', 'none'),
      entry('2025-12-15', 'none'),
      entry('2026-12-15', 'none'),
      entry('2025-12-14', 'none'),
    ];

    expect(memoriesOnThisDay(entries, today).map((item) => item.day), [
      '2025-12-15',
      '2024-12-15',
    ]);
  });

  test('Capsules stay locked before reveal and open on the reveal day', () {
    final capsule = MemoryEntry(
      id: 'capsule',
      day: '2026-12-12',
      kind: EntryKind.capsule,
      revealDate: '2026-12-30',
      createdAt: DateTime.utc(2026),
    );

    expect(
      isCapsuleRevealed(capsule, const [], DateTime(2026, 12, 29)),
      isFalse,
    );
    expect(
      isCapsuleRevealed(capsule, const [], DateTime(2026, 12, 30)),
      isTrue,
    );
  });
}
