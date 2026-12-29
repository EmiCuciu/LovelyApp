import 'package:flutter/material.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/notification_logic.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

const _secretNote = 'Private note body about a doctor appointment';
const _secretTitle = 'Our secret anniversary title';

AppData _sampleData() => AppData(
  entries: [
    MemoryEntry(
      id: 'capsule-1',
      day: '2026-12-20',
      kind: EntryKind.capsule,
      visibility: Visibility.secretCapsule,
      body: _secretNote,
      revealDate: '2026-12-23',
      createdAt: DateTime(2026, 12, 20),
    ),
    MemoryEntry(
      id: 'capsule-open',
      day: '2026-12-20',
      kind: EntryKind.capsule,
      body: 'Already opened',
      revealDate: '2026-12-23',
      createdAt: DateTime(2026, 12, 20),
    ),
    MemoryEntry(
      id: 'milestone-1',
      day: '2023-12-24',
      kind: EntryKind.milestone,
      title: _secretTitle,
      recurrence: 'yearly',
      createdAt: DateTime(2023, 12, 24),
    ),
    MemoryEntry(
      id: 'memory-1',
      day: '2022-12-22',
      body: _secretNote,
      createdAt: DateTime(2022, 12, 22),
    ),
  ],
  perspectives: const [
    Perspective(
      day: '2026-12-22',
      authorId: 'alex',
      body: _secretNote,
      ready: true,
    ),
    Perspective(
      day: '2026-12-22',
      authorId: 'mia',
      body: _secretNote,
      ready: true,
    ),
    Perspective(
      day: '2026-12-23',
      authorId: 'alex',
      body: _secretNote,
      ready: true,
    ),
  ],
);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ro = lookupAppLocalizations(const Locale('ro'));
  final now = DateTime(2026, 12, 22, 8);

  group('quiet hours', () {
    const settings = NotificationSettings(
      quietHoursEnabled: true,
      quietHoursStart: 22 * 60,
      quietHoursEnd: 7 * 60,
    );

    test('detects overnight window with inclusive start and exclusive end', () {
      expect(
        isWithinQuietHours(DateTime(2026, 12, 22, 21, 59), settings),
        isFalse,
      );
      expect(
        isWithinQuietHours(DateTime(2026, 12, 22, 22, 0), settings),
        isTrue,
      );
      expect(
        isWithinQuietHours(DateTime(2026, 12, 23, 0, 30), settings),
        isTrue,
      );
      expect(
        isWithinQuietHours(DateTime(2026, 12, 23, 6, 59), settings),
        isTrue,
      );
      expect(
        isWithinQuietHours(DateTime(2026, 12, 23, 7, 0), settings),
        isFalse,
      );
      expect(
        isWithinQuietHours(DateTime(2026, 12, 23, 12, 0), settings),
        isFalse,
      );
    });

    test('detects same-day window', () {
      const day = NotificationSettings(
        quietHoursEnabled: true,
        quietHoursStart: 13 * 60,
        quietHoursEnd: 15 * 60,
      );
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 12, 59), day), isFalse);
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 13, 0), day), isTrue);
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 14, 30), day), isTrue);
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 15, 0), day), isFalse);
    });

    test('a same-day window ends the same day', () {
      const morning = NotificationSettings(
        quietHoursStart: 8 * 60,
        quietHoursEnd: 10 * 60,
      );

      expect(
        applyQuietHours(DateTime(2026, 12, 22, 9), morning),
        DateTime(2026, 12, 22, 10),
      );
    });

    test('an overnight window keeps its end hour across DST changes', () {
      for (final (month, day) in const [(3, 28), (10, 24)]) {
        expect(
          applyQuietHours(DateTime(2026, month, day, 23), settings),
          DateTime(2026, month, day + 1, 7),
        );
      }
    });

    test('disabled or equal start and end never suppress', () {
      final off = settings.copyWith(quietHoursEnabled: false);
      final equal = settings.copyWith(
        quietHoursStart: 9 * 60,
        quietHoursEnd: 9 * 60,
      );
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 23), off), isFalse);
      expect(isWithinQuietHours(DateTime(2026, 12, 22, 23), equal), isFalse);
      expect(
        applyQuietHours(DateTime(2026, 12, 22, 23), off),
        DateTime(2026, 12, 22, 23),
      );
    });

    test('moves reminders to the end of the quiet window', () {
      expect(
        applyQuietHours(DateTime(2026, 12, 22, 23), settings),
        DateTime(2026, 12, 23, 7),
      );
      expect(
        applyQuietHours(DateTime(2026, 12, 23, 2), settings),
        DateTime(2026, 12, 23, 7),
      );
      expect(
        applyQuietHours(DateTime(2026, 12, 22, 9), settings),
        DateTime(2026, 12, 22, 9),
      );
    });
  });

  group('notification settings serialization', () {
    test('round trips categories and quiet hours', () {
      const custom = NotificationSettings(
        categories: {
          NotificationCategory.capsuleReady: false,
          NotificationCategory.perspectivesReady: true,
          NotificationCategory.milestoneUpcoming: false,
          NotificationCategory.onThisDay: true,
          NotificationCategory.syncNeedsAttention: false,
        },
        quietHoursEnabled: false,
        quietHoursStart: 21 * 60,
        quietHoursEnd: 8 * 60,
      );
      expect(
        NotificationSettings.fromJson(custom.toJson()).toJson(),
        custom.toJson(),
      );
    });

    test('falls back to defaults for missing or malformed data', () {
      expect(
        NotificationSettings.fromJson({
          'categories': {'capsuleReady': false},
        }).isEnabled(NotificationCategory.capsuleReady),
        isFalse,
      );
      expect(
        NotificationSettings.fromJson('not a map').toJson(),
        const NotificationSettings().toJson(),
      );
    });
  });

  group('scheduling', () {
    test('schedules all five categories with discreet EN and RO text', () {
      for (final l10n in [en, ro]) {
        final schedule = buildScheduledNotifications(
          _sampleData(),
          now: now,
          l10n: l10n,
          settings: const NotificationSettings(
            categories: {
              NotificationCategory.capsuleReady: true,
              NotificationCategory.perspectivesReady: true,
              NotificationCategory.milestoneUpcoming: true,
              NotificationCategory.onThisDay: true,
              NotificationCategory.syncNeedsAttention: true,
            },
            quietHoursEnabled: false,
          ),
          syncNeedsAttention: true,
        );

        expect(
          schedule.map((item) => item.category).toSet(),
          NotificationCategory.values.toSet()
            ..remove(NotificationCategory.perspectivesReady),
        );
        for (final item in schedule) {
          expect(item.scheduledAt.isAfter(now), isTrue);
          expect(item.id, greaterThan(0));
          expect(item.body, isNot(contains(_secretNote)));
          expect(item.body, isNot(contains(_secretTitle)));
          expect(item.body, isNot(contains('Alex')));
          expect(item.body, isNot(contains('Mia')));
          expect(item.payload, isNot(contains(_secretNote)));
          expect(item.payload, isNot(contains(_secretTitle)));
        }
      }

      expect(
        discreetNotificationBody(NotificationCategory.capsuleReady, en),
        'Something is waiting for you in Lovely',
      );
      expect(
        discreetNotificationBody(NotificationCategory.capsuleReady, ro),
        'Ceva te așteaptă în Lovely',
      );
    });

    test('respects category switches', () {
      final schedule = buildScheduledNotifications(
        _sampleData(),
        now: now,
        l10n: en,
        settings: NotificationSettings(
          categories: {
            for (final category in NotificationCategory.values) category: false,
          },
          quietHoursEnabled: false,
        ),
        syncNeedsAttention: true,
      );
      expect(schedule, isEmpty);
    });

    test('shifts reminders landing inside quiet hours', () {
      final schedule = buildScheduledNotifications(
        _sampleData(),
        now: now,
        l10n: en,
        settings: const NotificationSettings(
          quietHoursEnabled: true,
          quietHoursStart: 8 * 60,
          quietHoursEnd: 10 * 60,
        ),
        reminderHour: 9,
      );
      expect(schedule, isNotEmpty);
      for (final item in schedule) {
        expect(item.scheduledAt.hour, 10);
        expect(
          isWithinQuietHours(
            item.scheduledAt,
            const NotificationSettings(
              quietHoursEnabled: true,
              quietHoursStart: 8 * 60,
              quietHoursEnd: 10 * 60,
            ),
          ),
          isFalse,
        );
      }
    });

    test('ids are deterministic for the same category and key', () {
      final first = buildScheduledNotifications(
        _sampleData(),
        now: now,
        l10n: en,
        settings: const NotificationSettings(quietHoursEnabled: false),
      );
      final second = buildScheduledNotifications(
        _sampleData(),
        now: now,
        l10n: en,
        settings: const NotificationSettings(quietHoursEnabled: false),
      );
      expect(first.map((item) => item.id), second.map((item) => item.id));
      final ids = first.map((item) => item.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('skips past schedules and respects horizon', () {
      const settings = NotificationSettings(
        categories: {
          NotificationCategory.capsuleReady: true,
          NotificationCategory.perspectivesReady: true,
          NotificationCategory.milestoneUpcoming: true,
          NotificationCategory.onThisDay: true,
          NotificationCategory.syncNeedsAttention: true,
        },
        quietHoursEnabled: false,
      );
      expect(
        buildScheduledNotifications(
          _sampleData(),
          now: now,
          l10n: en,
          settings: settings.copyWith(onThisDayMinute: 7 * 60),
          horizonDays: 0,
          reminderHour: 7,
        ).map((item) => item.category).toSet(),
        {NotificationCategory.capsuleReady},
      );
      final schedule = buildScheduledNotifications(
        _sampleData(),
        now: now,
        l10n: en,
        settings: settings,
        horizonDays: 0,
        reminderHour: 9,
      );
      expect(schedule.map((item) => item.category), [
        NotificationCategory.onThisDay,
        NotificationCategory.capsuleReady,
        NotificationCategory.capsuleReady,
      ]);
    });

    test('surfaces due reminders for in-app display', () {
      final due = dueInAppReminders(
        _sampleData(),
        now: DateTime(2026, 12, 22, 9, 30),
        l10n: en,
        settings: const NotificationSettings(
          categories: {
            NotificationCategory.capsuleReady: true,
            NotificationCategory.perspectivesReady: true,
            NotificationCategory.milestoneUpcoming: true,
            NotificationCategory.onThisDay: true,
            NotificationCategory.syncNeedsAttention: true,
          },
          quietHoursEnabled: false,
        ),
      );
      expect(due.map((item) => item.category), [
        NotificationCategory.onThisDay,
      ]);
    });
  });

  test('partner content the member cannot read never schedules', () {
    MemoryEntry partner(EntryKind kind, Visibility visibility) => MemoryEntry(
      id: '${kind.name}-${visibility.name}',
      day: '2026-12-14',
      authorId: localPartnerProfileId,
      kind: kind,
      visibility: visibility,
      revealDate: kind == EntryKind.capsule ? '2026-12-14' : null,
      createdAt: DateTime(2026),
    );
    List<ScheduledNotification> schedule(Visibility visibility) =>
        buildScheduledNotifications(
          AppData(
            entries: [
              partner(EntryKind.capsule, visibility),
              partner(EntryKind.milestone, visibility),
            ],
          ),
          now: DateTime(2026, 12, 12),
          l10n: en,
          settings: const NotificationSettings(
            categories: {
              NotificationCategory.capsuleReady: true,
              NotificationCategory.milestoneUpcoming: true,
            },
          ),
        );

    expect(schedule(Visibility.private), isEmpty);
    expect(schedule(Visibility.sealed).map((item) => item.category), [
      NotificationCategory.capsuleReady,
    ]);
    expect(schedule(Visibility.shared).map((item) => item.category).toSet(), {
      NotificationCategory.capsuleReady,
      NotificationCategory.milestoneUpcoming,
    });
  });

  group('capsule reveal', () {
    MemoryEntry capsule(
      String reveal, {
      String id = 'capsule',
      String authorId = localPartnerProfileId,
      DateTime? deletedAt,
    }) => MemoryEntry(
      id: id,
      day: '2026-01-05',
      authorId: authorId,
      kind: EntryKind.capsule,
      visibility: Visibility.sealed,
      revealDate: reveal,
      createdAt: DateTime(2026, 1, 5),
      deletedAt: deletedAt,
    );

    List<ScheduledNotification> schedule(
      MemoryEntry entry, {
      List<String> opened = const [],
    }) => buildScheduledNotifications(
      AppData(entries: [entry], openedCapsules: opened),
      now: DateTime(2026, 3, 10, 8),
      l10n: en,
    );

    test('is scheduled on its date however far ahead it is', () {
      expect(
        schedule(capsule('2027-02-01')).single.scheduledAt,
        DateTime(2027, 2, 1, 9),
      );
    });

    test('is not scheduled when past, opened or deleted', () {
      expect(schedule(capsule('2026-03-09')), isEmpty);
      expect(schedule(capsule('2027-02-01'), opened: ['capsule']), isEmpty);
      expect(
        schedule(capsule('2027-02-01', deletedAt: DateTime(2026))),
        isEmpty,
      );
    });
  });

  group('learned from sync', () {
    Perspective mine({bool ready = true}) =>
        Perspective(day: '2026-03-01', authorId: localProfileId, ready: ready);
    Perspective theirs({bool ready = true}) => Perspective(
      day: '2026-03-01',
      authorId: localPartnerProfileId,
      ready: ready,
    );
    MemoryEntry capsule({
      String authorId = localPartnerProfileId,
      String reveal = '2026-03-10',
      DateTime? deletedAt,
    }) => MemoryEntry(
      id: 'capsule',
      day: '2026-01-05',
      authorId: authorId,
      kind: EntryKind.capsule,
      visibility: Visibility.secretCapsule,
      revealDate: reveal,
      createdAt: DateTime(2026, 1, 5),
      deletedAt: deletedAt,
    );

    List<ScheduledNotification> learned(
      AppData previous,
      AppData next, {
      DateTime? at,
    }) => learnedNotifications(
      previous,
      next,
      now: at ?? DateTime(2026, 3, 10, 12),
      l10n: en,
    );

    test('announces the second perspective of a day once', () {
      final waiting = AppData(perspectives: [mine(), theirs(ready: false)]);
      final both = AppData(perspectives: [mine(), theirs()]);

      final item = learned(waiting, both).single;
      expect(item.category, NotificationCategory.perspectivesReady);
      expect(item.body, 'Both perspectives are ready');
      expect(learned(both, both), isEmpty);
    });

    test('stays quiet when this device completed the pair', () {
      expect(
        learned(
          AppData(perspectives: [mine(ready: false), theirs()]),
          AppData(perspectives: [mine(), theirs()]),
        ),
        isEmpty,
      );
    });

    test('announces a capsule that arrives on its date', () {
      final item = learned(
        const AppData(),
        AppData(entries: [capsule()]),
      ).single;

      expect(item.category, NotificationCategory.capsuleReady);
      expect(item.body, 'Something is waiting for you in Lovely');
    });

    test('leaves other capsules to the schedule', () {
      final arrived = AppData(entries: [capsule()]);

      expect(learned(arrived, arrived), isEmpty);
      expect(
        learned(const AppData(), arrived, at: DateTime(2026, 3, 10, 8)),
        isEmpty,
      );
      for (final other in [
        capsule(authorId: localProfileId),
        capsule(reveal: '2026-03-11'),
        capsule(deletedAt: DateTime(2026)),
      ]) {
        expect(learned(const AppData(), AppData(entries: [other])), isEmpty);
      }
    });

    test('respects the category switches', () {
      const off = NotificationSettings(
        categories: {
          NotificationCategory.capsuleReady: false,
          NotificationCategory.perspectivesReady: false,
        },
      );

      expect(
        learned(
          AppData(perspectives: [mine()]),
          AppData(
            entries: [capsule()],
            perspectives: [mine(), theirs()],
          ).withSettings(const AppData().settings.copyWith(notifications: off)),
        ),
        isEmpty,
      );
    });
  });

  group('on this day recap', () {
    const enabled = NotificationSettings(
      categories: {NotificationCategory.onThisDay: true},
      quietHoursEnabled: false,
      onThisDayMinute: 20 * 60,
    );

    MemoryEntry memory(
      String day, {
      String authorId = localProfileId,
      EntryKind kind = EntryKind.note,
      Visibility visibility = Visibility.shared,
      String? revealDate,
    }) => MemoryEntry(
      id: '$day-$authorId-${kind.name}',
      day: day,
      authorId: authorId,
      kind: kind,
      visibility: visibility,
      revealDate: revealDate,
      body: _secretNote,
      createdAt: DateTime(2026),
    );

    List<ScheduledNotification> recap(
      AppData data, {
      DateTime? at,
      NotificationSettings settings = enabled,
    }) => buildScheduledNotifications(
      data,
      now: at ?? DateTime(2026, 3, 10, 8),
      l10n: en,
      settings: settings,
      horizonDays: 0,
    );

    test('is off by default', () {
      expect(
        const NotificationSettings().isEnabled(NotificationCategory.onThisDay),
        isFalse,
      );
      expect(
        recap(
          AppData(entries: [memory('2025-03-10')]),
          settings: const NotificationSettings(),
        ),
        isEmpty,
      );
    });

    test('fires at the chosen time with discreet text', () {
      final item = recap(AppData(entries: [memory('2025-03-10')])).single;

      expect(item.scheduledAt, DateTime(2026, 3, 10, 20));
      expect(item.body, 'An earlier memory is here');
      expect(item.body, isNot(contains(_secretNote)));
    });

    test('keeps the chosen time when read back', () {
      expect(
        NotificationSettings.fromJson(enabled.toJson()).onThisDayMinute,
        20 * 60,
      );
      expect(
        NotificationSettings.fromJson(const {}).onThisDayMinute,
        defaultOnThisDayMinute,
      );
    });

    test('matches the date in the couple time zone', () {
      final fires = DateTime(2026, 3, 10, 20).toUtc();
      for (final (zone, offset) in const [
        ('Pacific/Kiritimati', 14),
        ('Pacific/Pago_Pago', -11),
      ]) {
        final date = fires.add(Duration(hours: offset));
        final day = dateOnlyText(DateTime(2025, date.month, date.day));
        final schedule = recap(
          AppData(entries: [memory(day)], coupleTimezone: zone),
        );

        expect(
          schedule.single.scheduledAt,
          DateTime(2026, 3, 10, 20),
          reason: zone,
        );
      }
    });

    test('schedules each matching day once with its own id', () {
      final schedule = buildScheduledNotifications(
        AppData(
          entries: [
            memory('2025-03-28'),
            memory('2025-03-29'),
            memory('2024-03-30'),
            memory('2025-04-02'),
          ],
        ),
        now: DateTime(2026, 3, 27, 8),
        l10n: en,
        settings: enabled.copyWith(
          onThisDayMinute: 23 * 60,
          quietHoursEnabled: true,
        ),
      );

      expect(schedule.map((item) => item.scheduledAt), [
        DateTime(2026, 3, 28, 7),
        DateTime(2026, 3, 29, 7),
        DateTime(2026, 3, 30, 7),
        DateTime(2026, 4, 2, 7),
      ]);
      expect(schedule.map((item) => item.payload), [
        'onThisDay:2026-03-28',
        'onThisDay:2026-03-29',
        'onThisDay:2026-03-30',
        'onThisDay:2026-04-02',
      ]);
      expect(schedule.map((item) => item.id).toSet(), hasLength(4));
    });

    test('ignores content the member cannot read', () {
      final hidden = AppData(
        entries: [
          memory(
            '2025-03-10',
            authorId: localPartnerProfileId,
            visibility: Visibility.private,
          ),
          memory(
            '2024-03-10',
            authorId: localPartnerProfileId,
            visibility: Visibility.sealed,
          ),
          memory(
            '2023-03-10',
            kind: EntryKind.capsule,
            revealDate: '2027-01-01',
          ),
          memory('2022-03-10').copyWith(deletedAt: DateTime(2026)),
        ],
      );

      expect(recap(hidden), isEmpty);
    });

    test('still surfaces when quiet hours push it to the next morning', () {
      final late = enabled.copyWith(
        onThisDayMinute: 23 * 60,
        quietHoursEnabled: true,
      );
      expect(
        dueInAppReminders(
          AppData(entries: [memory('2025-03-11')]),
          now: DateTime(2026, 3, 11, 7, 30),
          l10n: en,
          settings: late,
        ).single.scheduledAt,
        DateTime(2026, 3, 11, 7),
      );
    });
  });

  group('milestone reminders', () {
    const enabled = NotificationSettings(
      categories: {NotificationCategory.milestoneUpcoming: true},
      quietHoursEnabled: false,
      milestoneReminderDays: 3,
    );

    test('are off by default', () {
      expect(
        const NotificationSettings().isEnabled(
          NotificationCategory.milestoneUpcoming,
        ),
        isFalse,
      );
    });

    test('fire the chosen number of days before, anniversary included', () {
      final schedule = buildScheduledNotifications(
        const AppData(anniversaryDate: '2020-12-28'),
        now: now,
        l10n: en,
        settings: enabled,
      );

      expect(schedule.single.scheduledAt, DateTime(2026, 12, 25, 9));
      expect(schedule.single.body, 'A special day is coming up');
      expect(
        schedule.single.payload,
        'milestoneUpcoming:$anniversaryMilestoneId',
      );
    });

    test('keep only offered lead times when read back', () {
      expect(
        NotificationSettings.fromJson(enabled.toJson()).milestoneReminderDays,
        3,
      );
      expect(
        NotificationSettings.fromJson({
          'milestoneReminderDays': 500,
        }).milestoneReminderDays,
        defaultMilestoneReminderDays,
      );
    });
  });
}
