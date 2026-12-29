import 'package:drift/drift.dart';

import 'converters.dart';

/// Columns every server-mirrored row carries (APP_DESIGN.md §11).
///
/// `id` is a UUID generated on the device, `revision` is bumped on every local
/// write so a conflict check has something to compare, `deleted_at` is the
/// tombstone that stops an offline device from resurrecting deleted content and
/// `sync_state` says whether the row reached the server yet.
mixin SyncColumns on Table {
  TextColumn get id => text()();

  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();

  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  IntColumn get revision => integer().withDefault(const Constant(1))();

  IntColumn get deletedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  TextColumn get syncState =>
      text().withDefault(const Constant(SyncStates.local))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Mirrors `public.profiles`.
///
/// Before authentication lands the app keeps one local profile row ([localProfileId])
@DataClassName('ProfileRow')
class Profiles extends Table with SyncColumns {
  TextColumn get displayName => text().withDefault(const Constant(''))();

  TextColumn get avatarMediaId => text().nullable()();

  TextColumn get locale => text().withDefault(const Constant('en'))();
}

/// Mirrors `public.couples`.
@DataClassName('CoupleRow')
class Couples extends Table with SyncColumns {
  TextColumn get name => text().nullable()();

  TextColumn get anniversaryDate =>
      text().map(const DateOnlyTextConverter()).nullable()();

  TextColumn get timezone => text().withDefault(const Constant('UTC'))();

  TextColumn get themeId => text().nullable()();
}

/// Mirrors `public.day_pages`: one page per couple and calendar date.
@DataClassName('DayPageRow')
class DayPages extends Table with SyncColumns {
  TextColumn get coupleId => text()();

  TextColumn get localDate => text().map(const DateOnlyTextConverter())();

  TextColumn get coverMediaId => text().nullable()();

  TextColumn get mood => text().nullable()();

  TextColumn get locationLabel => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {coupleId, localDate},
  ];
}

/// Mirrors `public.memory_entries` and holds notes, capsules and milestones.
///
/// The entry text lives in [EntryBodies] so the same body split that lets the
/// server hide sealed text also exists locally. `authorId` is the profile id
/// of the member who wrote it.
@DataClassName('MemoryEntryRow')
class MemoryEntries extends Table with SyncColumns {
  TextColumn get dayId => text()();

  TextColumn get coupleId => text()();

  TextColumn get authorId => text()();

  TextColumn get kind => text().map(const EntryKindConverter())();

  TextColumn get visibility => text().map(const VisibilityConverter())();

  TextColumn get sealedState => text().nullable()();

  TextColumn get bodyKey => text().nullable()();

  TextColumn get revealDate =>
      text().map(const DateOnlyTextConverter()).nullable()();

  IntColumn get revealedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  TextColumn get title => text().withDefault(const Constant(''))();

  TextColumn get titleKey => text().nullable()();

  BoolColumn get capsuleVisibleToPartner =>
      boolean().withDefault(const Constant(true))();

  TextColumn get recurrence => text().withDefault(const Constant('none'))();

  BoolColumn get wasPushed => boolean().withDefault(const Constant(false))();
}

/// Mirrors `public.entry_bodies`: the text of a [MemoryEntries] row.
@DataClassName('EntryBodyRow')
class EntryBodies extends Table {
  TextColumn get entryId => text()();

  TextColumn get body => text().withDefault(const Constant(''))();

  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {entryId};
}

/// Mirrors `public.media_attachments`.
///
/// A row either points at a remote object (`storagePath`/`remoteUrl`) or holds
/// the picked photo inline as base64 (`localBase64`) until the upload queue
/// sends it. `position` keeps the order the user picked.
@DataClassName('MediaAttachmentRow')
class MediaAttachments extends Table with SyncColumns {
  TextColumn get coupleId => text()();

  TextColumn get dayId => text().nullable()();

  TextColumn get entryId => text().nullable()();

  TextColumn get ownerId => text().nullable()();

  TextColumn get storagePath => text().nullable()();

  TextColumn get thumbPath => text().nullable()();

  TextColumn get remoteUrl => text().nullable()();

  TextColumn get localBase64 => text().nullable()();

  TextColumn get mediaType => text().withDefault(const Constant('photo'))();

  IntColumn get takenAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  IntColumn get width => integer().nullable()();

  IntColumn get height => integer().nullable()();

  TextColumn get checksum => text().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  TextColumn get description => text().withDefault(const Constant(''))();

  IntColumn get byteSize => integer().nullable()();
}

@DataClassName('MediaBlobRow')
class MediaBlobs extends Table {
  TextColumn get mediaId => text()();

  TextColumn get variant => text()();

  BlobColumn get bytes => blob()();

  IntColumn get byteSize => integer()();

  IntColumn get lastUsedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {mediaId, variant};
}

/// Mirrors `public.milestones`.
///
/// The app model keeps a milestone inside [MemoryEntries] as `EntryKind
/// .milestone`; this table is the projection the sync engine pushes as the
/// server milestone and is written in the same transaction as the entry.
@DataClassName('MilestoneRow')
class Milestones extends Table with SyncColumns {
  TextColumn get coupleId => text()();

  TextColumn get title => text()();

  TextColumn get localDate => text().map(const DateOnlyTextConverter())();

  TextColumn get recurrence => text().withDefault(const Constant('none'))();

  TextColumn get icon => text().nullable()();

  TextColumn get color => text().nullable()();
}

/// The two perspectives of a day.
///
/// The server stores these as `memory_entries` rows with kind `perspective` and
/// their text in `entry_bodies`. The app model keeps them apart from entries,
/// so the local mirror has its own table and the sync layer maps it back.
@DataClassName('PerspectiveRow')
class Perspectives extends Table with SyncColumns {
  TextColumn get dayId => text()();

  TextColumn get coupleId => text()();

  TextColumn get authorId => text()();

  TextColumn get body => text().withDefault(const Constant(''))();

  TextColumn get bodyKey => text().nullable()();

  BoolColumn get ready => boolean().withDefault(const Constant(false))();

  BoolColumn get revealedEarly =>
      boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {dayId, authorId},
  ];
}

/// Mirrors `public.comments`. A removed comment is deleted, not tombstoned.
@DataClassName('CommentRow')
class Comments extends Table with SyncColumns {
  TextColumn get entryId => text()();

  TextColumn get authorId => text()();

  TextColumn get body => text()();

  BoolColumn get wasPushed => boolean().withDefault(const Constant(false))();
}

/// Mirrors `public.reactions`; the only reaction is a heart.
@DataClassName('ReactionRow')
class Reactions extends Table {
  TextColumn get entryId => text()();

  TextColumn get authorId => text()();

  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();

  TextColumn get syncState =>
      text().withDefault(const Constant(SyncStates.local))();

  @override
  Set<Column> get primaryKey => {entryId, authorId};
}

/// Mirrors `public.date_ideas`. A removed idea is deleted, not tombstoned.
@DataClassName('DateIdeaRow')
class DateIdeas extends Table with SyncColumns {
  TextColumn get title => text()();

  TextColumn get details => text()();

  TextColumn get status => text()();

  TextColumn get plannedDate => text().nullable()();

  BoolColumn get wasPushed => boolean().withDefault(const Constant(false))();
}

/// Mirrors `public.sync_operations` (APP_DESIGN.md §12).
///
/// The queue row is its own sync state, so it does not carry the [SyncColumns]
/// tombstone and revision columns.
@DataClassName('SyncOperationRow')
class SyncOperations extends Table {
  TextColumn get id => text()();

  TextColumn get entityType => text()();

  TextColumn get entityId => text()();

  TextColumn get operation => text()();

  TextColumn get payload => text().nullable()();

  IntColumn get attemptCount => integer().withDefault(const Constant(0))();

  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();

  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  IntColumn get nextAttemptAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  TextColumn get failure => text().nullable()();

  TextColumn get accountId => text().nullable()();

  TextColumn get coupleId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SyncCursorRow')
class SyncCursors extends Table {
  TextColumn get scope => text()();

  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {scope};
}

@DataClassName('SyncRevisionRow')
class SyncRevisions extends Table {
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  IntColumn get revision => integer()();

  @override
  Set<Column<Object>> get primaryKey => {entityType, entityId};
}

@DataClassName('TextVersionRow')
class TextVersions extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get kind => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SyncAccountRow')
class SyncAccounts extends Table {
  TextColumn get id => text()();

  TextColumn get userId => text()();

  TextColumn get coupleId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Device settings that used to live in the JSON blob.
///
/// They are local to this device (language, theme, discreet mode, the calendar
/// position) and are never synced, so this table has no sync columns.
@DataClassName('LocalSettingsRow')
class LocalSettings extends Table {
  TextColumn get id => text()();

  TextColumn get locale => text().withDefault(const Constant('en'))();

  TextColumn get themeMode => text().withDefault(const Constant('light'))();

  BoolColumn get discreet => boolean().withDefault(const Constant(false))();

  BoolColumn get welcomeSeen => boolean().withDefault(const Constant(false))();

  IntColumn get viewYear => integer()();

  IntColumn get viewMonth => integer()();

  IntColumn get selectedDay => integer()();

  /// JSON-serialized [NotificationSettings] (issue #29).
  TextColumn get notificationSettings =>
      text().withDefault(const Constant('{}'))();

  /// Last known device timezone, used to reschedule on timezone changes.
  TextColumn get notificationTimezone => text().nullable()();

  BoolColumn get wifiOnlyUploads =>
      boolean().withDefault(const Constant(false))();

  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Capsules the couple already opened; `openedCapsules` in the old JSON blob.
@DataClassName('OpenedCapsuleRow')
class OpenedCapsules extends Table {
  TextColumn get entryId => text()();

  IntColumn get openedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {entryId};
}
