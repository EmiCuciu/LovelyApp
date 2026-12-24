import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

const _unsetCoupleTimezone = 'UTC';

tz.Location? coupleLocation(String? timezone) {
  if (timezone == null || timezone == _unsetCoupleTimezone) return null;
  if (tz.timeZoneDatabase.locations.isEmpty) tz_data.initializeTimeZones();
  return tz.timeZoneDatabase.locations[timezone];
}

DateTime coupleDate(DateTime instant, String? timezone) {
  final location = coupleLocation(timezone);
  final local = location == null
      ? instant.toLocal()
      : tz.TZDateTime.from(instant, location);
  return DateTime(local.year, local.month, local.day);
}

DateTime nextCoupleMidnight(DateTime instant, tz.Location location) {
  final local = tz.TZDateTime.from(instant, location);
  return tz.TZDateTime(location, local.year, local.month, local.day + 1);
}

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime _dateInMonth(int year, int month, int day) {
  final first = DateTime.utc(year, month, 1);
  final lastDay = DateTime.utc(first.year, first.month + 1, 0).day;
  return DateTime.utc(first.year, first.month, day < lastDay ? day : lastDay);
}

bool occursOn(MemoryEntry entry, DateTime day) {
  final date = _dateOnly(DateTime.parse(entry.day));
  final current = _dateOnly(day);
  return !current.isBefore(date) && daysUntilNext(entry, current) == 0;
}

int daysUntilNext(MemoryEntry entry, DateTime today) {
  final date = DateTime.parse(entry.day);
  final current = _dateOnly(today);
  var target = _dateInMonth(current.year, current.month, date.day);

  if (entry.recurrence == 'none' || _dateOnly(date).isAfter(current)) {
    target = _dateInMonth(date.year, date.month, date.day);
  } else if (entry.recurrence == 'yearly') {
    target = _dateInMonth(current.year, date.month, date.day);
    if (target.isBefore(current)) {
      target = _dateInMonth(current.year + 1, date.month, date.day);
    }
  } else if (entry.recurrence == 'monthly' && target.isBefore(current)) {
    target = _dateInMonth(current.year, current.month + 1, date.day);
  }

  return target.difference(current).inDays;
}

List<MemoryEntry> memoriesOnThisDay(
  Iterable<MemoryEntry> entries,
  DateTime today,
) {
  final current = _dateOnly(today);
  return entries.where((entry) {
    final date = DateTime.tryParse(entry.day);
    return date != null &&
        _dateOnly(date).isBefore(current) &&
        _dateInMonth(current.year, current.month, date.day) == current;
  }).toList()..sort((a, b) => b.day.compareTo(a.day));
}

bool isCapsuleRevealed(
  MemoryEntry entry,
  Iterable<String> openedCapsuleIds,
  DateTime today,
) {
  if (entry.kind != EntryKind.capsule) return true;
  if (openedCapsuleIds.contains(entry.id)) return true;
  final reveal = DateTime.tryParse(entry.revealDate ?? '');
  return reveal != null && !_dateOnly(reveal).isAfter(_dateOnly(today));
}
