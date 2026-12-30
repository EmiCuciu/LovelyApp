import 'package:drift/drift.dart';

import '../models.dart';
import '../repositories/couple_profile_repository.dart';
import '../repositories/date_ideas_repository.dart';
import '../repositories/day_pages_repository.dart';
import '../repositories/entries_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/responses_repository.dart';
import '../repositories/settings_repository.dart';
import 'database.dart';

/// Reads the whole app state from the database.
///
/// Returns `null` when the database has no rows at all, which is what tells a
/// first start apart from a device that only changed its theme.
Future<AppData?> loadAppData(AppDatabase db) async {
  final entries = EntriesRepository(db);
  final settings = await SettingsRepository(db).load();
  final all = await entries.all();
  final perspectives = await entries.perspectives();
  final profiles = await ProfilesRepository(db).all();
  final opened = await entries.openedCapsules();
  final responses = ResponsesRepository(db);
  if (settings == null &&
      all.isEmpty &&
      perspectives.isEmpty &&
      profiles.isEmpty &&
      opened.isEmpty) {
    return null;
  }
  final data = AppData(
    entries: all,
    perspectives: perspectives,
    profiles: profiles,
    openedCapsules: opened,
    comments: await responses.comments(),
    reactions: await responses.reactions(),
    dateIdeas: await DateIdeasRepository(db).all(),
    anniversaryDate: await CoupleProfileRepository(db).anniversaryDate(),
    coupleTimezone: await CoupleProfileRepository(db).timezone(),
    coupleName: await CoupleProfileRepository(db).name(),
    covers: await DayPagesRepository(db).covers(),
    moods: await DayPagesRepository(db).details(DayField.mood),
    locations: await DayPagesRepository(db).details(DayField.location),
  );
  return settings == null ? data : data.withSettings(settings);
}

/// Loads the stored state, or writes and returns [firstStart] on an empty
/// database.
Future<AppData> ensureAppData(AppDatabase db, AppData firstStart) async {
  final loaded = await loadAppData(db);
  if (loaded != null) return loaded;
  await replaceAll(db, firstStart);
  return firstStart;
}

/// Replaces every entry, perspective, opened capsule and setting with [data].
///
/// Used by the legacy import, the first start and the settings reset. The rows
/// are written through the repositories inside one transaction, so each row
/// gets its revision and sync operation like any other local edit.
Future<void> replaceAll(AppDatabase db, AppData data, {DateTime? now}) async {
  final stamp = (now ?? DateTime.now()).toUtc();
  final entries = EntriesRepository(db);
  final settings = SettingsRepository(db);

  await db.transaction(() async {
    await db.delete(db.mediaAttachments).go();
    await db.delete(db.entryBodies).go();
    await db.delete(db.milestones).go();
    await db.delete(db.memoryEntries).go();
    await db.delete(db.perspectives).go();
    await db.delete(db.openedCapsules).go();
    await db.delete(db.comments).go();
    await db.delete(db.reactions).go();
    await db.delete(db.dateIdeas).go();
    await db.delete(db.syncCursors).go();
    await db.delete(db.syncRevisions).go();
    await db.delete(db.textVersions).go();
    await (db.delete(db.syncOperations)..where(
          (t) =>
              t.operation.equals('delete').not() &
              t.entityType.equals(CoupleProfileRepository.entityType).not(),
        ))
        .go();
    await db.delete(db.dayPages).go();
    await db.delete(db.profiles).go();

    await _ensureLocalCouple(db, stamp);
    final profiles = ProfilesRepository(db);
    await profiles.ensureLocalProfile(now: stamp);
    for (final profile in data.profiles) {
      await profiles.save(profile, now: stamp);
    }
    for (final entry in data.entries) {
      final normalized = entry.authorId.isEmpty
          ? entry.copyWith(authorId: localProfileId)
          : entry;
      await entries.save(normalized, now: stamp);
    }
    final authorsByDay = <String, int>{};
    for (final perspective in data.perspectives) {
      var normalized = perspective;
      if (normalized.authorId.isEmpty) {
        final index = authorsByDay.update(
          normalized.day,
          (count) => count + 1,
          ifAbsent: () => 0,
        );
        normalized = normalized.copyWith(
          authorId: index == 0 ? localProfileId : localPartnerProfileId,
        );
      }
      await entries.savePerspective(normalized, now: stamp);
    }
    for (final id in data.openedCapsules) {
      await entries.markCapsuleOpened(id, now: stamp);
    }
    final responses = ResponsesRepository(db);
    for (final comment in data.comments) {
      await responses.saveComment(comment, now: stamp);
    }
    for (final reaction in data.reactions) {
      await responses.setReaction(
        reaction.entryId,
        reaction.authorId,
        reacted: true,
        now: stamp,
      );
    }
    final dateIdeas = DateIdeasRepository(db);
    for (final idea in data.dateIdeas) {
      await dateIdeas.save(idea, now: stamp);
    }
    await settings.save(data.settings, now: stamp);
  });
}

Future<void> _ensureLocalCouple(AppDatabase db, DateTime stamp) async {
  final existing = await (db.select(
    db.couples,
  )..where((t) => t.id.equals(localCoupleId))).getSingleOrNull();
  if (existing != null) return;
  await db
      .into(db.couples)
      .insert(
        CouplesCompanion.insert(
          id: localCoupleId,
          createdAt: stamp,
          updatedAt: stamp,
          name: const Value('Varvara & Emi'),
        ),
      );
}
