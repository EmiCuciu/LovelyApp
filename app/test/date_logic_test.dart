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

  List<String> onThisDay(List<String> days, DateTime today) =>
      memoriesOnThisDay([
        for (final day in days) entry(day, 'none'),
      ], today).map((item) => item.day).toList();

  test('On this day includes the same day of earlier months', () {
    expect(
      onThisDay([
        '2026-11-15',
        '2026-12-14',
        '2027-01-15',
      ], DateTime(2026, 12, 15)),
      ['2026-11-15'],
    );
  });

  test('On this day clamps month-end memories to shorter months', () {
    const days = ['2026-01-28', '2026-01-29', '2026-01-30', '2026-01-31'];

    expect(onThisDay(days, DateTime(2026, 2, 28)), days.reversed.toList());
    expect(onThisDay(days, DateTime(2026, 3, 28)), ['2026-01-28']);
    expect(onThisDay(days, DateTime(2026, 4, 30)), [
      '2026-01-31',
      '2026-01-30',
    ]);
    expect(onThisDay(days, DateTime(2026, 3, 30)), ['2026-01-30']);
  });

  test('On this day handles leap days', () {
    const days = ['2024-02-29'];

    expect(onThisDay(days, DateTime(2025, 2, 28)), days);
    expect(onThisDay(days, DateTime(2025, 3, 1)), isEmpty);
    expect(onThisDay(days, DateTime(2028, 2, 28)), isEmpty);
    expect(onThisDay(days, DateTime(2028, 2, 29)), days);
  });

  test('The couple date follows the couple time zone, not UTC', () {
    final instant = DateTime.utc(2026, 3, 10, 11);

    expect(coupleDate(instant, 'Pacific/Kiritimati'), DateTime(2026, 3, 11));
    expect(coupleDate(instant, 'Pacific/Pago_Pago'), DateTime(2026, 3, 10));
    expect(
      coupleDate(DateTime.utc(2026, 12, 31, 22), 'Europe/Bucharest'),
      DateTime(2027),
    );
    expect(
      coupleDate(DateTime.utc(2026, 6, 30, 21), 'Europe/Bucharest'),
      DateTime(2026, 7),
    );
    expect(
      coupleDate(DateTime.utc(2026, 12, 31, 21), 'Europe/Bucharest'),
      DateTime(2026, 12, 31),
    );
  });

  test('An unset or unknown couple time zone uses the device date', () {
    final instant = DateTime(2026, 3, 10, 23, 30);

    for (final zone in [null, 'UTC', 'Mars/Olympus']) {
      expect(coupleDate(instant, zone), DateTime(2026, 3, 10), reason: '$zone');
    }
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
