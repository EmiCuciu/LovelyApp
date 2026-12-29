import 'package:flutter/material.dart' show Locale;

import '../data/local/ids.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import 'date_logic.dart';
import 'memory_access.dart';

/// The five gentle notification categories from APP_DESIGN.md §15.
///
/// Every category can be switched off independently. None of their default
/// text contains a name, a photograph, a note body or precise event details.
enum NotificationCategory {
  capsuleReady,
  perspectivesReady,
  milestoneUpcoming,
  onThisDay,
  syncNeedsAttention;

  String get name => switch (this) {
    NotificationCategory.capsuleReady => 'capsuleReady',
    NotificationCategory.perspectivesReady => 'perspectivesReady',
    NotificationCategory.milestoneUpcoming => 'milestoneUpcoming',
    NotificationCategory.onThisDay => 'onThisDay',
    NotificationCategory.syncNeedsAttention => 'syncNeedsAttention',
  };

  static NotificationCategory? from(String? value) => switch (value) {
    'capsuleReady' => NotificationCategory.capsuleReady,
    'perspectivesReady' => NotificationCategory.perspectivesReady,
    'milestoneUpcoming' => NotificationCategory.milestoneUpcoming,
    'onThisDay' => NotificationCategory.onThisDay,
    'syncNeedsAttention' => NotificationCategory.syncNeedsAttention,
    _ => null,
  };
}

const defaultOnThisDayMinute = 9 * 60;
const defaultMilestoneReminderDays = 1;
const milestoneReminderDayChoices = [1, 2, 3, 7, 14];

/// Per-category switches and quiet hours for this device.
///
/// Stored as JSON in the local settings row so a new category can be added
/// without changing the database schema; missing keys fall back to the
/// defaults below. Quiet hours are minutes since local midnight and may wrap
/// over midnight (22:00 to 07:00).
class NotificationSettings {
  final Map<NotificationCategory, bool> categories;
  final bool quietHoursEnabled;
  final int quietHoursStart;
  final int quietHoursEnd;
  final int milestoneReminderDays;
  final int onThisDayMinute;

  const NotificationSettings({
    Map<NotificationCategory, bool>? categories,
    this.quietHoursEnabled = true,
    this.quietHoursStart = 22 * 60,
    this.quietHoursEnd = 7 * 60,
    this.milestoneReminderDays = defaultMilestoneReminderDays,
    this.onThisDayMinute = defaultOnThisDayMinute,
  }) : categories =
           categories ??
           const {
             NotificationCategory.capsuleReady: true,
             NotificationCategory.perspectivesReady: true,
             NotificationCategory.milestoneUpcoming: false,
             NotificationCategory.onThisDay: false,
             NotificationCategory.syncNeedsAttention: true,
           };

  bool isEnabled(NotificationCategory category) =>
      categories[category] ?? false;

  bool get anyEnabled =>
      NotificationCategory.values.any((category) => isEnabled(category));

  NotificationSettings withCategory(
    NotificationCategory category,
    bool enabled,
  ) => copyWith(categories: {...categories, category: enabled});

  NotificationSettings copyWith({
    Map<NotificationCategory, bool>? categories,
    bool? quietHoursEnabled,
    int? quietHoursStart,
    int? quietHoursEnd,
    int? milestoneReminderDays,
    int? onThisDayMinute,
  }) => NotificationSettings(
    categories: categories ?? this.categories,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietHoursStart: quietHoursStart ?? this.quietHoursStart,
    quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    milestoneReminderDays: milestoneReminderDays ?? this.milestoneReminderDays,
    onThisDayMinute: onThisDayMinute ?? this.onThisDayMinute,
  );

  Map<String, dynamic> toJson() => {
    'categories': {
      for (final category in NotificationCategory.values)
        category.name: isEnabled(category),
    },
    'quietHoursEnabled': quietHoursEnabled,
    'quietHoursStart': quietHoursStart,
    'quietHoursEnd': quietHoursEnd,
    'milestoneReminderDays': milestoneReminderDays,
    'onThisDayMinute': onThisDayMinute,
  };

  factory NotificationSettings.fromJson(Object? raw) {
    if (raw is! Map) return const NotificationSettings();
    final json = Map<String, dynamic>.from(raw);
    final defaults = const NotificationSettings();
    final rawCategories = json['categories'];
    final categories = <NotificationCategory, bool>{
      for (final category in NotificationCategory.values)
        category: defaults.isEnabled(category),
    };
    if (rawCategories is Map) {
      for (final entry in rawCategories.entries) {
        final category = NotificationCategory.from(entry.key.toString());
        if (category != null && entry.value is bool) {
          categories[category] = entry.value as bool;
        }
      }
    }
    final start = _minute(json['quietHoursStart'], defaults.quietHoursStart);
    final end = _minute(json['quietHoursEnd'], defaults.quietHoursEnd);
    return NotificationSettings(
      categories: categories,
      quietHoursEnabled: json['quietHoursEnabled'] is bool
          ? json['quietHoursEnabled'] as bool
          : defaults.quietHoursEnabled,
      quietHoursStart: start,
      quietHoursEnd: end,
      milestoneReminderDays:
          milestoneReminderDayChoices.contains(json['milestoneReminderDays'])
          ? json['milestoneReminderDays'] as int
          : defaults.milestoneReminderDays,
      onThisDayMinute: _minute(
        json['onThisDayMinute'],
        defaults.onThisDayMinute,
      ),
    );
  }

  static int _minute(Object? value, int fallback) =>
      value is num ? (value.round().clamp(0, 24 * 60 - 1)) : fallback;
}

/// Discreet notification text in English and Romanian.
///
/// The strings intentionally contain no names, photos, note bodies, milestone
/// titles or precise event details, and no streak or guilt wording.
String discreetNotificationBody(
  NotificationCategory category,
  AppLocalizations l10n,
) => switch (category) {
  NotificationCategory.capsuleReady => l10n.notificationCapsuleReadyBody,
  NotificationCategory.perspectivesReady =>
    l10n.notificationPerspectivesReadyBody,
  NotificationCategory.milestoneUpcoming =>
    l10n.notificationMilestoneUpcomingBody,
  NotificationCategory.onThisDay => l10n.notificationOnThisDayBody,
  NotificationCategory.syncNeedsAttention =>
    l10n.notificationSyncNeedsAttentionBody,
};

AppLocalizations notificationsLocalizations(String locale) =>
    lookupAppLocalizations(Locale(locale));

/// Minutes elapsed in the local calendar day.
int minuteOfDay(DateTime time) => time.hour * 60 + time.minute;

/// [scheduled] as `yyyy-MM-dd` in local time.
String dateOnlyText(DateTime scheduled) =>
    '${scheduled.year.toString().padLeft(4, '0')}-'
    '${scheduled.month.toString().padLeft(2, '0')}-'
    '${scheduled.day.toString().padLeft(2, '0')}';

/// Whether [time] falls inside the configured quiet hours.
///
/// Equal start and end means quiet hours are off. A start after the end wraps
/// over midnight (for example 22:00–07:00). The start is inclusive and the
/// end is exclusive.
bool isWithinQuietHours(DateTime time, NotificationSettings settings) {
  if (!settings.quietHoursEnabled) return false;
  final start = settings.quietHoursStart.clamp(0, 24 * 60 - 1);
  final end = settings.quietHoursEnd.clamp(0, 24 * 60 - 1);
  if (start == end) return false;
  final minute = minuteOfDay(time);
  return start < end
      ? minute >= start && minute < end
      : minute >= start || minute < end;
}

/// Moves a reminder that falls inside quiet hours to the moment quiet hours
/// end, keeping its local calendar time semantics after a timezone change.
DateTime applyQuietHours(DateTime time, NotificationSettings settings) {
  if (!isWithinQuietHours(time, settings)) return time;
  final end = settings.quietHoursEnd.clamp(0, 24 * 60 - 1);
  final endToday = DateTime(
    time.year,
    time.month,
    time.day,
    end ~/ 60,
    end % 60,
  );
  if (endToday.isAfter(time)) return endToday;
  return DateTime(time.year, time.month, time.day + 1, end ~/ 60, end % 60);
}

/// A deterministic, positive Android notification id for [category] and
/// [key], so cancelling and re-scheduling never creates duplicates.
int notificationId(NotificationCategory category, String key) {
  var hash = 0x811c9dc5;
  for (final unit in '${category.name}:$key'.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return (hash & 0x7fffffff) + 1;
}

final partnerPerspectiveNotificationId = notificationId(
  NotificationCategory.perspectivesReady,
  'partner',
);

/// One scheduled, discreet reminder.
class ScheduledNotification {
  final int id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String payload;

  const ScheduledNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });

  @override
  String toString() =>
      'ScheduledNotification(${category.name}, $scheduledAt, $payload)';
}

/// Builds the reminders for the next [horizonDays] local calendar days.
///
/// Scheduled times are local [DateTime]s at [reminderHour]:00, moved past
/// quiet hours when needed. Only future moments are returned, because Android
/// rejects schedules in the past and a reboot reschedules from this same plan.
/// The payload carries only the category and an opaque key, never user text.
List<ScheduledNotification> buildScheduledNotifications(
  AppData data, {
  required DateTime now,
  required AppLocalizations l10n,
  NotificationSettings? settings,
  int horizonDays = 7,
  int reminderHour = 9,
  bool syncNeedsAttention = false,
  String currentUserId = localProfileId,
}) {
  final config = settings ?? data.settings.notifications;
  final hour = reminderHour.clamp(0, 23);
  final today = DateTime(now.year, now.month, now.day);
  final notifications = <ScheduledNotification>[];

  void add(NotificationCategory category, String key, DateTime at) {
    if (!config.isEnabled(category)) return;
    notifications.add(_notification(category, key, at, config, l10n));
  }

  if (config.isEnabled(NotificationCategory.capsuleReady)) {
    for (final entry in data.entries) {
      final reveal = DateTime.tryParse(entry.revealDate ?? '');
      if (entry.isDeleted ||
          entry.kind != EntryKind.capsule ||
          reveal == null ||
          reveal.isBefore(today) ||
          data.openedCapsules.contains(entry.id) ||
          entryAccess(
                entry,
                currentUserId: currentUserId,
                openedCapsuleIds: data.openedCapsules,
                today: reveal,
              ) !=
              MemoryAccess.readable) {
        continue;
      }
      add(
        NotificationCategory.capsuleReady,
        entry.id,
        DateTime(reveal.year, reveal.month, reveal.day, hour),
      );
    }
  }

  for (var offset = 0; offset <= horizonDays; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final visible = visibleAppData(
      data,
      currentUserId: currentUserId,
      today: day,
    );

    if (config.isEnabled(NotificationCategory.milestoneUpcoming)) {
      final milestones = visible.entries.where(
        (entry) => !entry.isDeleted && entry.kind == EntryKind.milestone,
      );
      for (final entry in data.withAnniversary(milestones)) {
        if (daysUntilNext(entry, day) == config.milestoneReminderDays) {
          add(
            NotificationCategory.milestoneUpcoming,
            entry.id,
            DateTime(day.year, day.month, day.day, hour),
          );
        }
      }
    }
  }

  if (config.isEnabled(NotificationCategory.onThisDay)) {
    final minute = config.onThisDayMinute;
    for (var offset = -1; offset <= horizonDays; offset++) {
      final at = applyQuietHours(
        DateTime(
          today.year,
          today.month,
          today.day + offset,
          minute ~/ 60,
          minute % 60,
        ),
        config,
      );
      final date = coupleDate(at, data.coupleTimezone);
      final readable = data.entries.where(
        (entry) =>
            !entry.isDeleted &&
            entryAccess(
                  entry,
                  currentUserId: currentUserId,
                  openedCapsuleIds: data.openedCapsules,
                  today: at,
                ) ==
                MemoryAccess.readable,
      );
      if (memoriesOnThisDay(readable, date).isNotEmpty) {
        add(NotificationCategory.onThisDay, dateOnlyText(at), at);
      }
    }
  }

  if (syncNeedsAttention) {
    add(
      NotificationCategory.syncNeedsAttention,
      'sync',
      now.add(const Duration(minutes: 1)),
    );
  }

  return notifications
      .where((notification) => notification.scheduledAt.isAfter(now))
      .toList()
    ..sort((a, b) {
      final byTime = a.scheduledAt.compareTo(b.scheduledAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
}

ScheduledNotification _notification(
  NotificationCategory category,
  String key,
  DateTime at,
  NotificationSettings config,
  AppLocalizations l10n, {
  int? id,
}) => ScheduledNotification(
  id: id ?? notificationId(category, key),
  category: category,
  title: l10n.appTitle,
  body: discreetNotificationBody(category, l10n),
  scheduledAt: applyQuietHours(at, config),
  payload: '${category.name}:$key',
);

/// What this device only finds out when the partner's changes arrive, so it
/// could not be scheduled ahead: the second perspective of a day, and a
/// capsule that opens today and was not known before the reminder hour.
List<ScheduledNotification> learnedNotifications(
  AppData previous,
  AppData next, {
  required DateTime now,
  required AppLocalizations l10n,
  String currentUserId = localProfileId,
  int reminderHour = 9,
}) {
  final config = next.settings.notifications;
  bool own(String authorId) => isOwnMemory(authorId, currentUserId);
  Set<String> readyDays(AppData data, {required bool mine}) => {
    for (final perspective in data.perspectives)
      if (perspective.ready && own(perspective.authorId) == mine)
        perspective.day,
  };

  final alreadyMine = readyDays(previous, mine: true);
  final alreadyTheirs = readyDays(previous, mine: false);
  final known = {for (final entry in previous.entries) entry.id};
  final today = dateOnlyText(now);

  return [
    if (config.isEnabled(NotificationCategory.perspectivesReady))
      for (final day in readyDays(next, mine: false))
        if (alreadyMine.contains(day) && !alreadyTheirs.contains(day))
          _notification(
            NotificationCategory.perspectivesReady,
            day,
            now,
            config,
            l10n,
            id: partnerPerspectiveNotificationId,
          ),
    if (config.isEnabled(NotificationCategory.capsuleReady) &&
        now.hour >= reminderHour)
      for (final entry in next.entries)
        if (entry.kind == EntryKind.capsule &&
            !entry.isDeleted &&
            entry.revealDate == today &&
            !own(entry.authorId) &&
            !known.contains(entry.id))
          _notification(
            NotificationCategory.capsuleReady,
            entry.id,
            now,
            config,
            l10n,
          ),
  ];
}

/// Reminders that should be surfaced in-app while the app is running on
/// Windows (where native toasts are not used in V1).
List<ScheduledNotification> dueInAppReminders(
  AppData data, {
  required DateTime now,
  required AppLocalizations l10n,
  NotificationSettings? settings,
  bool syncNeedsAttention = false,
  String currentUserId = localProfileId,
}) {
  final startOfToday = DateTime(now.year, now.month, now.day);
  final all = buildScheduledNotifications(
    data,
    now: startOfToday,
    l10n: l10n,
    settings: settings,
    horizonDays: 0,
    syncNeedsAttention: syncNeedsAttention,
    currentUserId: currentUserId,
  );
  return all
      .where((notification) => !notification.scheduledAt.isAfter(now))
      .toList();
}
