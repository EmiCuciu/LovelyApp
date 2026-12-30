import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_env.dart';
import '../core/date_logic.dart';
import '../core/memory_access.dart';
import '../core/notification_logic.dart';
import '../core/theme.dart';
import 'local/bootstrap.dart';
import 'local/database.dart';
import 'models.dart';
import 'repositories/couple_profile_repository.dart';
import 'repositories/date_ideas_repository.dart';
import 'repositories/day_pages_repository.dart';
import 'repositories/entries_repository.dart';
import 'repositories/profiles_repository.dart';
import 'repositories/responses_repository.dart';
import 'repositories/settings_repository.dart';

export 'local/legacy_import.dart' show storageKey;

const trashRetention = Duration(days: 30);

AppData purgeExpiredTrashForDate(AppData data, DateTime now) {
  final cutoff = now.subtract(trashRetention);
  final entries = data.entries
      .where(
        (entry) => entry.deletedAt == null || entry.deletedAt!.isAfter(cutoff),
      )
      .toList();
  return entries.length == data.entries.length
      ? data
      : data.copyWith(entries: entries);
}

/// The open local database; overridden in `main` and in tests.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError(),
);

/// Whether the encryption key was lost and the local database was recreated.
final localKeyLostProvider = Provider<bool>((ref) => false);

/// Shows the key-loss warning until the user dismisses it.
class KeyLossNoticeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(localKeyLostProvider);

  void dismiss() => state = false;
}

final keyLossNoticeProvider = NotifierProvider<KeyLossNoticeNotifier, bool>(
  KeyLossNoticeNotifier.new,
);

/// State loaded from the database before `runApp`.
///
/// The notifier keeps the UI synchronous: the database is read once during
/// startup and every later change is written behind the scenes.
final initialAppDataProvider = Provider<AppData?>((ref) => null);

final entriesRepositoryProvider = Provider<EntriesRepository>(
  (ref) => EntriesRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final profilesRepositoryProvider = Provider<ProfilesRepository>(
  (ref) => ProfilesRepository(ref.watch(databaseProvider)),
);

final coupleProfileRepositoryProvider = Provider<CoupleProfileRepository>(
  (ref) => CoupleProfileRepository(ref.watch(databaseProvider)),
);

/// The signed-in member for this device.
///
/// While the app is local-only this is [localProfileId]; authentication
/// overrides it with the real user id after signing in.
final currentUserIdProvider = Provider<String>((_) => localProfileId);

final appDataProvider = NotifierProvider<AppDataNotifier, AppData>(
  AppDataNotifier.new,
);

final profilesProvider = Provider<List<Profile>>(
  (ref) => ref.watch(appDataProvider).profiles,
);

final currentProfileProvider = Provider<Profile?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  for (final profile in ref.watch(profilesProvider)) {
    if (profile.id == userId) return profile;
  }
  return null;
});

final partnerProfileProvider = Provider<Profile?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  for (final profile in ref.watch(profilesProvider)) {
    if (profile.id != userId && !profile.former) return profile;
  }
  return null;
});

final authorProfileProvider = Provider<Profile? Function(String)>((ref) {
  final currentUserId = ref.watch(currentUserIdProvider);
  final current = ref.watch(currentProfileProvider);
  final profiles = ref.watch(profilesProvider);
  return (authorId) => isOwnMemory(authorId, currentUserId)
      ? current
      : profiles.where((profile) => profile.id == authorId).firstOrNull;
});

final entryAccessProvider = Provider<MemoryAccess Function(MemoryEntry)>((ref) {
  final currentUserId = ref.watch(currentUserIdProvider);
  final opened = ref.watch(
    appDataProvider.select((data) => data.openedCapsules),
  );
  final today = ref.watch(todayProvider);
  return (entry) => entryAccess(
    entry,
    currentUserId: currentUserId,
    openedCapsuleIds: opened,
    today: today,
  );
});

final exportDataProvider = Provider.autoDispose<AppData>(
  (ref) => visibleAppData(
    ref.watch(appDataProvider),
    currentUserId: ref.watch(currentUserIdProvider),
    today: ref.watch(todayProvider),
  ),
);

final liveEntriesProvider = Provider<List<MemoryEntry>>((ref) {
  final access = ref.watch(entryAccessProvider);
  return ref
      .watch(appDataProvider)
      .entries
      .where((e) => !e.isDeleted && access(e) != MemoryAccess.hidden)
      .toList();
});
final trashEntriesProvider = Provider<List<MemoryEntry>>((ref) {
  final currentUserId = ref.watch(currentUserIdProvider);
  return ref
      .watch(appDataProvider)
      .entries
      .where((e) => e.isDeleted && isOwnMemory(e.authorId, currentUserId))
      .toList();
});
final milestoneProvider = Provider<List<MemoryEntry>>((ref) {
  final access = ref.watch(entryAccessProvider);
  final milestones = ref
      .watch(liveEntriesProvider)
      .where(
        (e) =>
            e.kind == EntryKind.milestone && access(e) == MemoryAccess.readable,
      );
  return ref.watch(appDataProvider).withAnniversary(milestones);
});
final capsulesProvider = Provider<List<MemoryEntry>>(
  (ref) => ref
      .watch(liveEntriesProvider)
      .where((e) => e.kind == EntryKind.capsule)
      .toList(),
);

final dayEntriesProvider = Provider.autoDispose
    .family<List<MemoryEntry>, String>(
      (ref, day) =>
          ref.watch(liveEntriesProvider).where((e) => e.day == day).toList(),
    );
typedef DayPhoto = ({String? data, String? url});

final dayPhotosProvider = Provider.autoDispose.family<List<DayPhoto>, String>((
  ref,
  day,
) {
  final access = ref.watch(entryAccessProvider);
  return [
    for (final entry in ref.watch(dayEntriesProvider(day)))
      if (access(entry) == MemoryAccess.readable) ...[
        for (final photo in entry.photos) (data: photo, url: null),
        for (final url in entry.photoUrls) (data: null, url: url),
      ],
  ];
});
final dayCoverProvider = Provider.autoDispose.family<DayPhoto?, String>((
  ref,
  day,
) {
  final photos = ref.watch(dayPhotosProvider(day));
  final cover = ref.watch(appDataProvider.select((data) => data.covers[day]));
  return photos.where((p) => (p.data ?? p.url) == cover).firstOrNull ??
      photos.firstOrNull;
});
final dayCapsulesProvider = Provider.autoDispose
    .family<List<MemoryEntry>, String>((ref, day) {
      final currentUserId = ref.watch(currentUserIdProvider);
      final list = ref
          .watch(dayEntriesProvider(day))
          .where((e) => e.kind == EntryKind.capsule)
          .toList();
      bool own(MemoryEntry e) => isOwnMemory(e.authorId, currentUserId);
      return [...list.where(own), ...list.where((e) => !own(e))];
    });
final perspectivesProvider = Provider.autoDispose
    .family<List<Perspective>, String>(
      (ref, day) => ref
          .watch(appDataProvider)
          .perspectives
          .where((p) => p.day == day)
          .toList(),
    );

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final todayProvider = NotifierProvider<TodayNotifier, DateTime>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    final now = ref.read(clockProvider)();
    _scheduleRefresh(now);
    return now;
  }

  void refresh() {
    final now = ref.read(clockProvider)();
    ref.read(appDataProvider.notifier).purgeExpiredTrash(now);
    if (state.year != now.year ||
        state.month != now.month ||
        state.day != now.day) {
      state = now;
    }
    _scheduleRefresh(now);
  }

  void _scheduleRefresh(DateTime now) {
    _timer?.cancel();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(
      tomorrow.difference(now) + const Duration(milliseconds: 1),
      refresh,
    );
  }
}

final coupleTodayProvider = Provider<DateTime>((ref) {
  final today = ref.watch(todayProvider);
  final timezone = ref.watch(
    appDataProvider.select((data) => data.coupleTimezone),
  );
  final location = coupleLocation(timezone);
  if (location == null) return today;
  final now = ref.watch(clockProvider)();
  final timer = Timer(
    nextCoupleMidnight(now, location).difference(now) +
        const Duration(milliseconds: 1),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return coupleDate(now, timezone);
});

final localeProvider = Provider<Locale>(
  (ref) => Locale(ref.watch(appDataProvider).locale),
);
final themeModeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(appDataProvider).themeMode == 'dark'
      ? ThemeMode.dark
      : ThemeMode.light,
);

const accentKey = 'lovely_accent';

AccentColor readAccent(SharedPreferences preferences) =>
    AccentColor.values.asNameMap()[preferences.getString(accentKey)] ??
    AccentColor.rose;

/// The saved accent, read before `runApp` so the first frame already uses it.
final initialAccentProvider = Provider<AccentColor>((ref) => AccentColor.rose);

/// Holds the accent colour of this device and saves it; it is never synced.
class AccentNotifier extends Notifier<AccentColor> {
  @override
  AccentColor build() => ref.watch(initialAccentProvider);

  Future<void> set(AccentColor accent) async {
    state = accent;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(accentKey, accent.name);
  }
}

final accentProvider = NotifierProvider<AccentNotifier, AccentColor>(
  AccentNotifier.new,
);

class AppDataNotifier extends Notifier<AppData> {
  Future<void> _writes = Future<void>.value();

  AppDatabase get _db => ref.read(databaseProvider);
  EntriesRepository get _entries => ref.read(entriesRepositoryProvider);
  SettingsRepository get _settings => ref.read(settingsRepositoryProvider);
  ProfilesRepository get _profiles => ref.read(profilesRepositoryProvider);

  /// Completes when every queued local write has finished. Tests await this
  /// before reading the database back.
  Future<void> get pendingWrites => _writes;

  @override
  AppData build() {
    final initial = ref.read(initialAppDataProvider);
    if (initial == null) {
      final first = _firstStart();
      _schedule(() => replaceAll(_db, first));
      return first;
    }
    final now = ref.read(clockProvider)();
    final purged = purgeExpiredTrashForDate(initial, now);
    if (purged.entries.length != initial.entries.length) {
      final cutoff = now.subtract(trashRetention);
      _schedule(() => _entries.purgeTrash(cutoff, unsyncedOnly: true));
    }
    return purged;
  }

  AppData _firstStart() => AppData.firstStart(
    production: ref.read(appEnvironmentProvider).isProduction,
    now: ref.read(clockProvider)(),
  );

  /// Runs a write after the previous ones, so rapid edits reach the database in
  /// the order the user made them. A failed write never stops later ones.
  void _schedule(Future<void> Function() write) {
    _writes = _writes.then((_) => write()).catchError((
      Object error,
      StackTrace stack,
    ) {
      debugPrint('Lovely: local write failed: ${error.runtimeType}');
    });
  }

  void _set(AppData data) => state = data;

  Future<void> afterPull({required bool changed}) async {
    if (changed) await reload();
    if (!ref.mounted) return;
    final cutoff = ref.read(clockProvider)().subtract(trashRetention);
    _schedule(() => _entries.purgeTrash(cutoff));
    await pendingWrites;
  }

  Future<void> reload() async {
    while (ref.mounted) {
      final writes = _writes;
      await writes;
      if (!ref.mounted) return;
      final data = await loadAppData(_db);
      if (!ref.mounted || !identical(writes, _writes)) continue;
      if (data != null) {
        _set(purgeExpiredTrashForDate(data, ref.read(clockProvider)()));
      }
      return;
    }
  }

  void _setSettings(AppSettings settings) {
    final next = state.withSettings(settings);
    _set(next);
    _schedule(() => _settings.save(settings));
  }

  void purgeExpiredTrash(DateTime now) {
    final purged = purgeExpiredTrashForDate(state, now);
    if (purged.entries.length == state.entries.length) return;
    _set(purged);
    _schedule(
      () =>
          _entries.purgeTrash(now.subtract(trashRetention), unsyncedOnly: true),
    );
  }

  void setDayCover(String day, String photo) {
    _set(state.copyWith(covers: {...state.covers, day: photo}));
    _schedule(() => DayPagesRepository(_db).setCover(day, photo));
  }

  void setDayDetail(String day, DayField field, String? value) {
    final values = {...field == DayField.mood ? state.moods : state.locations}
      ..remove(day);
    if (value != null) values[day] = value;
    _set(
      field == DayField.mood
          ? state.copyWith(moods: values)
          : state.copyWith(locations: values),
    );
    _schedule(() => DayPagesRepository(_db).setDetail(day, field, value));
  }

  DateIdeasRepository get _dateIdeas => DateIdeasRepository(_db);

  void saveDateIdea(DateIdea idea) {
    _set(
      state.copyWith(
        dateIdeas: state.dateIdeas.any((other) => other.id == idea.id)
            ? [
                for (final other in state.dateIdeas)
                  if (other.id == idea.id) idea else other,
              ]
            : [...state.dateIdeas, idea],
      ),
    );
    _schedule(() => _dateIdeas.save(idea));
  }

  void updateDateIdea(String id, DateIdea Function(DateIdea) change) {
    final current = state.dateIdeas.where((idea) => idea.id == id).firstOrNull;
    if (current != null) saveDateIdea(change(current));
  }

  void deleteDateIdea(String id) {
    _set(
      state.copyWith(
        dateIdeas: state.dateIdeas.where((idea) => idea.id != id).toList(),
      ),
    );
    _schedule(() => _dateIdeas.delete(id));
  }

  ResponsesRepository get _responses => ResponsesRepository(_db);

  void saveComment(Comment comment) {
    _set(
      state.copyWith(
        comments: state.comments.any((other) => other.id == comment.id)
            ? [
                for (final other in state.comments)
                  if (other.id == comment.id) comment else other,
              ]
            : [...state.comments, comment],
      ),
    );
    _schedule(() => _responses.saveComment(comment));
  }

  void deleteComment(String id) {
    _set(
      state.copyWith(
        comments: state.comments.where((c) => c.id != id).toList(),
      ),
    );
    _schedule(() => _responses.deleteComment(id));
  }

  void toggleHeart(String entryId) {
    final userId = ref.read(currentUserIdProvider);
    bool mine(Reaction reaction) =>
        reaction.entryId == entryId && isOwnMemory(reaction.authorId, userId);
    final current = state.reactions.where(mine).toList();
    final reacted = current.isEmpty;
    _set(
      state.copyWith(
        reactions: reacted
            ? [...state.reactions, Reaction(entryId: entryId, authorId: userId)]
            : state.reactions.where((r) => !mine(r)).toList(),
      ),
    );
    for (final authorId
        in reacted ? [userId] : current.map((r) => r.authorId)) {
      _schedule(
        () => _responses.setReaction(entryId, authorId, reacted: reacted),
      );
    }
  }

  void addEntry(MemoryEntry entry) {
    final entries = [...state.entries.where((e) => e.id != entry.id), entry];
    _set(state.copyWith(entries: entries));
    _schedule(() => _entries.save(entry));
  }

  void deleteEntry(String id) {
    final now = ref.read(clockProvider)();
    final entries = [
      for (final entry in state.entries)
        if (entry.id == id) entry.copyWith(deletedAt: now) else entry,
    ];
    _set(state.copyWith(entries: entries));
    for (final entry in entries) {
      if (entry.id == id) _schedule(() => _entries.save(entry));
    }
  }

  void restoreEntry(String id) {
    final entries = [
      for (final entry in state.entries)
        if (entry.id == id) entry.copyWith(deletedAt: null) else entry,
    ];
    _set(state.copyWith(entries: entries));
    for (final entry in entries) {
      if (entry.id == id) _schedule(() => _entries.save(entry));
    }
  }

  void deleteForever(String id) {
    _set(
      state.copyWith(entries: state.entries.where((e) => e.id != id).toList()),
    );
    _schedule(() => _entries.deleteForever(id));
  }

  void emptyTrash() {
    final currentUserId = ref.read(currentUserIdProvider);
    final removed = {
      for (final entry in state.entries)
        if (entry.isDeleted && isOwnMemory(entry.authorId, currentUserId))
          entry.id,
    };
    _set(
      state.copyWith(
        entries: state.entries.where((e) => !removed.contains(e.id)).toList(),
      ),
    );
    if (removed.isNotEmpty) {
      _schedule(() => _entries.deleteForeverAll(removed));
    }
  }

  void upsertPerspective(Perspective perspective) {
    final list = state.perspectives
        .where(
          (p) =>
              !(p.day == perspective.day && p.authorId == perspective.authorId),
        )
        .toList();
    _set(state.copyWith(perspectives: [...list, perspective]));
    _schedule(() => _entries.savePerspective(perspective));
  }

  void markPerspectiveReady(String day, String userId) {
    final list = state.perspectives
        .map(
          (p) => p.day == day && p.authorId == userId
              ? p.copyWith(ready: true)
              : p,
        )
        .toList();
    if (!list.any((p) => p.day == day && p.authorId == userId)) {
      list.add(Perspective(day: day, authorId: userId, ready: true));
    }
    _set(state.copyWith(perspectives: list));
    for (final perspective in list) {
      if (perspective.day == day && perspective.authorId == userId) {
        _schedule(() => _entries.savePerspective(perspective));
      }
    }
  }

  /// Re-owns the local demo content to the signed-in [userId].
  ///
  /// The state changes immediately; the database follows in one transaction.
  void adoptProfile(String userId, {String? displayName}) {
    if (userId == localProfileId) return;
    Profile? existing;
    Profile? local;
    for (final profile in state.profiles) {
      if (profile.id == userId) existing = profile;
      if (profile.id == localProfileId) local = profile;
    }
    final adopted = Profile(
      id: userId,
      displayName:
          displayName ?? existing?.displayName ?? local?.displayName ?? '',
      avatar: existing?.avatar ?? local?.avatar,
      locale: existing?.locale ?? local?.locale ?? 'en',
    );
    final profiles = [
      for (final profile in state.profiles)
        if (profile.id != localProfileId && profile.id != userId) profile,
      adopted,
    ];
    final entries = [
      for (final entry in state.entries)
        if (entry.authorId == localProfileId)
          entry.copyWith(authorId: userId)
        else
          entry,
    ];
    final perspectives = [
      for (final perspective in state.perspectives)
        if (perspective.authorId == localProfileId)
          perspective.copyWith(authorId: userId)
        else
          perspective,
    ];
    _set(
      state.copyWith(
        profiles: profiles,
        entries: entries,
        perspectives: perspectives,
        comments: [
          for (final comment in state.comments)
            if (comment.authorId == localProfileId)
              comment.copyWith(authorId: userId)
            else
              comment,
        ],
        reactions: [
          for (final reaction in state.reactions)
            if (reaction.authorId == localProfileId)
              Reaction(entryId: reaction.entryId, authorId: userId)
            else
              reaction,
        ],
      ),
    );
    _schedule(() => _profiles.adopt(userId, displayName: displayName));
  }

  void openCapsule(String id) {
    if (state.openedCapsules.contains(id)) return;
    _set(state.copyWith(openedCapsules: [...state.openedCapsules, id]));
    _schedule(() => _entries.markCapsuleOpened(id));
  }

  void setLocale(String locale) =>
      _setSettings(state.settings.copyWith(locale: locale));
  void setThemeMode(String theme) =>
      _setSettings(state.settings.copyWith(themeMode: theme));
  void setDiscreet(bool discreet) =>
      _setSettings(state.settings.copyWith(discreet: discreet));
  void setWelcomeSeen() =>
      _setSettings(state.settings.copyWith(welcomeSeen: true));
  void setViewMonth(int year, int month) =>
      _setSettings(state.settings.copyWith(viewYear: year, viewMonth: month));
  void setSelectedDay(int day) =>
      _setSettings(state.settings.copyWith(selectedDay: day));
  void setNotificationCategory(NotificationCategory category, bool enabled) =>
      _setSettings(
        state.settings.copyWith(
          notifications: state.notificationSettings.withCategory(
            category,
            enabled,
          ),
        ),
      );
  void setQuietHoursEnabled(bool enabled) => _setSettings(
    state.settings.copyWith(
      notifications: state.notificationSettings.copyWith(
        quietHoursEnabled: enabled,
      ),
    ),
  );
  void setQuietHours({int? start, int? end}) => _setSettings(
    state.settings.copyWith(
      notifications: state.notificationSettings.copyWith(
        quietHoursStart: start,
        quietHoursEnd: end,
      ),
    ),
  );
  void setNotificationTimezone(String timezone) =>
      _setSettings(state.settings.copyWith(notificationTimezone: timezone));

  void setOnThisDayMinute(int minute) => _setSettings(
    state.settings.copyWith(
      notifications: state.notificationSettings.copyWith(
        onThisDayMinute: minute,
      ),
    ),
  );

  void setMilestoneReminderDays(int days) => _setSettings(
    state.settings.copyWith(
      notifications: state.notificationSettings.copyWith(
        milestoneReminderDays: days,
      ),
    ),
  );

  void saveProfile({String? displayName, String? avatar, String? locale}) {
    if (locale != null) setLocale(locale);
    final userId = ref.read(currentUserIdProvider);
    final current =
        state.profiles.where((other) => other.id == userId).firstOrNull ??
        Profile(id: userId);
    final profile = current.copyWith(
      displayName: displayName,
      avatar: avatar,
      locale: state.locale,
    );
    _set(
      state.copyWith(
        profiles: [
          for (final other in state.profiles)
            if (other.id != profile.id) other,
          profile,
        ],
      ),
    );
    _schedule(() => _profiles.save(profile));
  }

  void setCoupleDetails({String? name, String? timezone}) {
    _set(state.copyWith(coupleName: name, coupleTimezone: timezone));
    _schedule(
      () => ref
          .read(coupleProfileRepositoryProvider)
          .saveDetails(name: name, timezone: timezone),
    );
  }

  void setAnniversaryDate(String? date) {
    _set(state.copyWith(anniversaryDate: date));
    _schedule(
      () => ref.read(coupleProfileRepositoryProvider).saveAnniversaryDate(date),
    );
  }

  void reset() {
    final fresh = _firstStart().copyWith(
      locale: state.locale,
      themeMode: state.themeMode,
      welcomeSeen: true,
      notificationSettings: state.notificationSettings,
      notificationTimezone: state.notificationTimezone,
      anniversaryDate: state.anniversaryDate,
      coupleTimezone: state.coupleTimezone,
      coupleName: state.coupleName,
    );
    _set(fresh);
    _schedule(() => replaceAll(_db, fresh));
  }
}
