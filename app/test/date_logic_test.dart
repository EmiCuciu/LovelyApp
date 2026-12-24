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

  test('29 February falls on 28 February in non-leap years only', () {
    final leapDay = entry('2024-02-29', 'yearly');

    expect(occursOn(leapDay, DateTime(2025, 2, 28)), isTrue);
    expect(occursOn(leapDay, DateTime(2025, 3, 1)), isFalse);
    expect(occursOn(leapDay, DateTime(2028, 2, 28)), isFalse);
    expect(occursOn(leapDay, DateTime(2028, 2, 29)), isTrue);
    expect(daysUntilNext(leapDay, DateTime(2027, 2, 28)), 0);
    expect(daysUntilNext(leapDay, DateTime(2027, 3, 1)), 365);
  });

  test('Century years follow the Gregorian leap rule', () {
    final leapDay = entry('2096-02-29', 'yearly');

    expect(occursOn(leapDay, DateTime(2100, 2, 28)), isTrue);
  });

  test('Countdowns depend only on the calendar date, not the time zone', () {
    final yearly = entry('2024-03-29', 'yearly');

    for (final today in [
      DateTime(2026, 3, 28),
      DateTime(2026, 3, 28, 23, 59),
      DateTime.utc(2026, 3, 28),
      DateTime.utc(2026, 3, 28, 23, 59),
    ]) {
      expect(daysUntilNext(yearly, today), 1, reason: '$today');
    }
    expect(daysUntilNext(yearly, DateTime(2026, 10, 24)), 156);
  });

  test('A recurrence does not happen before its first date', () {
    final future = entry('2027-05-10', 'yearly');
    final monthly = entry('2027-05-10', 'monthly');

    expect(
      daysUntilNext(future, DateTime(2026, 5, 10)),
      DateTime.utc(2027, 5, 10).difference(DateTime.utc(2026, 5, 10)).inDays,
    );
    expect(occursOn(future, DateTime(2026, 5, 10)), isFalse);
    expect(occursOn(monthly, DateTime(2027, 4, 10)), isFalse);
    expect(occursOn(monthly, DateTime(2027, 6, 10)), isTrue);
    expect(
      occursOn(entry('2027-05-10', 'none'), DateTime(2028, 5, 10)),
      isFalse,
    );
  });
}
