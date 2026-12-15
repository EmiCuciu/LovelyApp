import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const storageKey = 'lovely_app_state_v1';
const trashRetention = Duration(days: 30);

AppData purgeExpiredTrash(AppData data, DateTime now) {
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

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);
final appDataProvider = NotifierProvider<AppDataNotifier, AppData>(
  AppDataNotifier.new,
);

final liveEntriesProvider = Provider<List<MemoryEntry>>(
  (ref) =>
      ref.watch(appDataProvider).entries.where((e) => !e.isDeleted).toList(),
);
final trashEntriesProvider = Provider<List<MemoryEntry>>(
  (ref) =>
      ref.watch(appDataProvider).entries.where((e) => e.isDeleted).toList(),
);
final milestoneProvider = Provider<List<MemoryEntry>>(
  (ref) => ref
      .watch(liveEntriesProvider)
      .where((e) => e.kind == EntryKind.milestone)
      .toList(),
);
final capsulesProvider = Provider<List<MemoryEntry>>(
  (ref) => ref
      .watch(liveEntriesProvider)
      .where((e) => e.kind == EntryKind.capsule)
      .toList(),
);

final dayEntriesProvider = Provider.family<List<MemoryEntry>, String>(
  (ref, day) =>
      ref.watch(liveEntriesProvider).where((e) => e.day == day).toList(),
);
final dayCapsuleProvider = Provider.family<MemoryEntry?, String>((ref, day) {
  final list = ref
      .watch(dayEntriesProvider(day))
      .where((e) => e.kind == EntryKind.capsule)
      .toList();
  return list.isEmpty ? null : list.first;
});
final perspectivesProvider = Provider.family<List<Perspective>, String>(
  (ref, day) => ref
      .watch(appDataProvider)
      .perspectives
      .where((p) => p.day == day)
      .toList(),
);

final todayProvider = Provider<DateTime>((ref) => DateTime.now());
final localeProvider = Provider<Locale>(
  (ref) => Locale(ref.watch(appDataProvider).locale),
);
final themeModeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(appDataProvider).themeMode == 'dark'
      ? ThemeMode.dark
      : ThemeMode.light,
);

class AppDataNotifier extends Notifier<AppData> {
  @override
  AppData build() {
    final raw = ref.read(sharedPreferencesProvider).getString(storageKey);
    if (raw == null) {
      final seed = AppData.seed();
      _persist(seed);
      return seed;
    }
    final data = AppData.decode(raw);
    final purged = purgeExpiredTrash(data, DateTime.now());
    if (purged.entries.length != data.entries.length) _persist(purged);
    return purged;
  }

  void _persist(AppData data) =>
      ref.read(sharedPreferencesProvider).setString(storageKey, data.encode());
  void _set(AppData data) {
    state = data;
    _persist(data);
  }

  void addEntry(MemoryEntry entry) {
    final entries = [...state.entries.where((e) => e.id != entry.id), entry];
    _set(state.copyWith(entries: entries));
  }

  void deleteEntry(String id) {
    _set(
      state.copyWith(
        entries: state.entries
            .map((e) => e.id == id ? e.copyWith(deletedAt: DateTime.now()) : e)
            .toList(),
      ),
    );
  }

  void restoreEntry(String id) {
    _set(
      state.copyWith(
        entries: state.entries
            .map((e) => e.id == id ? e.copyWith(deletedAt: null) : e)
            .toList(),
      ),
    );
  }

  void deleteForever(String id) {
    _set(
      state.copyWith(entries: state.entries.where((e) => e.id != id).toList()),
    );
  }

  void emptyTrash() {
    _set(
      state.copyWith(
        entries: state.entries.where((e) => !e.isDeleted).toList(),
      ),
    );
  }

  void upsertPerspective(Perspective perspective) {
    final list = state.perspectives
        .where(
          (p) => !(p.day == perspective.day && p.author == perspective.author),
        )
        .toList();
    _set(state.copyWith(perspectives: [...list, perspective]));
  }

  void markPerspectiveReady(String day, String author) {
    final list = state.perspectives
        .map(
          (p) =>
              p.day == day && p.author == author ? p.copyWith(ready: true) : p,
        )
        .toList();
    if (!list.any((p) => p.day == day && p.author == author)) {
      list.add(Perspective(day: day, author: author, ready: true));
    }
    _set(state.copyWith(perspectives: list));
  }

  void openCapsule(String id) {
    if (state.openedCapsules.contains(id)) return;
    _set(state.copyWith(openedCapsules: [...state.openedCapsules, id]));
  }

  void setLocale(String locale) => _set(state.copyWith(locale: locale));
  void setThemeMode(String theme) => _set(state.copyWith(themeMode: theme));
  void setDiscreet(bool discreet) => _set(state.copyWith(discreet: discreet));
  void setWelcomeSeen() => _set(state.copyWith(welcomeSeen: true));
  void setViewMonth(int year, int month) =>
      _set(state.copyWith(viewYear: year, viewMonth: month));
  void setSelectedDay(int day) => _set(state.copyWith(selectedDay: day));

  void reset() {
    final fresh = AppData.seed().copyWith(
      locale: state.locale,
      themeMode: state.themeMode,
      welcomeSeen: true,
    );
    _set(fresh);
  }
}
