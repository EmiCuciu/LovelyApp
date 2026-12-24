import 'package:drift/drift.dart';

import '../models.dart';

/// Values of the local `sync_state` column.
///
/// `local` means the row was written on this device and never sent to the
/// server. `pending` means a `sync_operations` row is waiting for it. `synced`
/// and `failed` are set by the sync engine (issue #5), never by the UI.
abstract final class SyncStates {
  static const local = 'local';
  static const pending = 'pending';
  static const synced = 'synced';
  static const failed = 'failed';
  static const detached = 'detached';
}

/// Normalizes any date-like string to the `yyyy-MM-dd` calendar date used for
/// `local_date`, `day` and `reveal_date` columns.
///
/// APP_DESIGN.md §11: a memory day is a calendar date, not a UTC timestamp, so
/// a device timezone change never moves a memory to another date. Unparseable
/// values are kept as they are so a corrupt import cannot lose data silently.
String localDateText(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  final year = parsed.year.toString().padLeft(4, '0');
  final month = parsed.month.toString().padLeft(2, '0');
  final day = parsed.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Stores calendar dates as `yyyy-MM-dd` text instead of timestamps.
class DateOnlyTextConverter extends TypeConverter<String, String> {
  const DateOnlyTextConverter();

  @override
  String fromSql(String fromDb) => localDateText(fromDb);

  @override
  String toSql(String value) => localDateText(value);
}

/// Stores instants as UTC milliseconds so a timezone change cannot shift them.
///
/// Rows are read back as UTC [DateTime]s; callers format them for display.
class UtcDateTimeConverter extends TypeConverter<DateTime, int> {
  const UtcDateTimeConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// Maps [EntryKind] onto the server `entry_kind` enum from
/// `supabase/migrations/0001_core.sql` (`memory`, `perspective`, `capsule`).
///
/// The app calls a server `memory` entry a note. Milestones are also stored in
/// `memory_entries` and mirrored into the `milestones` table, so they use the
/// server `memory` value here too; reads recover the milestone kind from that
/// projection instead of writing a value the server enum rejects.
class EntryKindConverter extends TypeConverter<EntryKind, String> {
  const EntryKindConverter();

  @override
  EntryKind fromSql(String fromDb) => switch (fromDb) {
    'capsule' => EntryKind.capsule,
    'milestone' => EntryKind.milestone,
    _ => EntryKind.note,
  };

  @override
  String toSql(EntryKind value) => switch (value) {
    EntryKind.note || EntryKind.milestone => 'memory',
    EntryKind.capsule => 'capsule',
  };
}

/// Maps [Visibility] onto the server `entry_visibility` enum.
class VisibilityConverter extends TypeConverter<Visibility, String> {
  const VisibilityConverter();

  @override
  Visibility fromSql(String fromDb) => switch (fromDb) {
    'private' => Visibility.private,
    'sealed' => Visibility.sealed,
    'secret_capsule' => Visibility.secretCapsule,
    _ => Visibility.shared,
  };

  @override
  String toSql(Visibility value) => switch (value) {
    Visibility.shared => 'shared',
    Visibility.private => 'private',
    Visibility.sealed => 'sealed',
    Visibility.secretCapsule => 'secret_capsule',
  };
}
