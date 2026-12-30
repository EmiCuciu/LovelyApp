import 'dart:convert';

import '../core/notification_logic.dart';
import 'local/ids.dart';

enum EntryKind { note, capsule, milestone }

enum Visibility { shared, private, sealed, secretCapsule }

extension VisibilityReach on Visibility {
  int get restriction => switch (this) {
    Visibility.shared => 0,
    Visibility.sealed => 1,
    Visibility.secretCapsule => 2,
    Visibility.private => 3,
  };
}

extension EntryKindX on EntryKind {
  String get name => switch (this) {
    EntryKind.note => 'note',
    EntryKind.capsule => 'capsule',
    EntryKind.milestone => 'milestone',
  };
  static EntryKind from(String value) => switch (value) {
    'capsule' => EntryKind.capsule,
    'milestone' => EntryKind.milestone,
    _ => EntryKind.note,
  };
}

extension VisibilityX on Visibility {
  String get name => switch (this) {
    Visibility.shared => 'shared',
    Visibility.private => 'private',
    Visibility.sealed => 'sealed',
    Visibility.secretCapsule => 'secretCapsule',
  };
  static Visibility from(String value) => switch (value) {
    'private' => Visibility.private,
    'sealed' => Visibility.sealed,
    'secretCapsule' => Visibility.secretCapsule,
    _ => Visibility.shared,
  };
}

const Object _unsetDeletedAt = Object();
const Object _unsetAnniversary = Object();

const anniversaryMilestoneId = 'couple-anniversary';

class MemoryEntry {
  final String id;
  final String day;
  final String authorId;
  final EntryKind kind;
  final Visibility visibility;
  final String body;
  final String? bodyKey;
  final String title;
  final String? titleKey;
  final String? revealDate;
  final bool capsuleVisibleToPartner;
  final String recurrence;
  final List<String> photos;
  final List<String> photoUrls;
  final DateTime createdAt;
  final DateTime? deletedAt;

  const MemoryEntry({
    required this.id,
    required this.day,
    this.authorId = '',
    this.kind = EntryKind.note,
    this.visibility = Visibility.shared,
    this.body = '',
    this.bodyKey,
    this.title = '',
    this.titleKey,
    this.revealDate,
    this.capsuleVisibleToPartner = true,
    this.recurrence = 'none',
    this.photos = const [],
    this.photoUrls = const [],
    required this.createdAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'day': day,
    'authorId': authorId,
    'kind': kind.name,
    'visibility': visibility.name,
    'body': body,
    'bodyKey': bodyKey,
    'title': title,
    'titleKey': titleKey,
    'revealDate': revealDate,
    'capsuleVisibleToPartner': capsuleVisibleToPartner,
    'recurrence': recurrence,
    'photos': photos,
    'photoUrls': photoUrls,
    'createdAt': createdAt.toIso8601String(),
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory MemoryEntry.fromJson(Map<String, dynamic> json) => MemoryEntry(
    id: json['id'] as String,
    day: json['day'] as String,
    authorId: json['authorId'] as String? ?? '',
    kind: EntryKindX.from(json['kind'] as String? ?? 'note'),
    visibility: VisibilityX.from(json['visibility'] as String? ?? 'shared'),
    body: json['body'] as String? ?? '',
    bodyKey: json['bodyKey'] as String?,
    title: json['title'] as String? ?? '',
    titleKey: json['titleKey'] as String?,
    revealDate: json['revealDate'] as String?,
    capsuleVisibleToPartner: json['capsuleVisibleToPartner'] as bool? ?? true,
    recurrence: json['recurrence'] as String? ?? 'none',
    photos: (json['photos'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    photoUrls: (json['photoUrls'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    deletedAt: json['deletedAt'] == null
        ? null
        : DateTime.tryParse(json['deletedAt'] as String),
  );

  MemoryEntry copyWith({
    String? authorId,
    String? body,
    String? title,
    Visibility? visibility,
    String? revealDate,
    bool? capsuleVisibleToPartner,
    String? recurrence,
    List<String>? photos,
    Object? deletedAt = _unsetDeletedAt,
  }) => MemoryEntry(
    id: id,
    day: day,
    authorId: authorId ?? this.authorId,
    kind: kind,
    visibility: visibility ?? this.visibility,
    body: body ?? this.body,
    bodyKey: body == null ? bodyKey : null,
    title: title ?? this.title,
    titleKey: title == null ? titleKey : null,
    revealDate: revealDate ?? this.revealDate,
    capsuleVisibleToPartner:
        capsuleVisibleToPartner ?? this.capsuleVisibleToPartner,
    recurrence: recurrence ?? this.recurrence,
    photos: photos ?? this.photos,
    photoUrls: photoUrls,
    createdAt: createdAt,
    deletedAt: identical(deletedAt, _unsetDeletedAt)
        ? this.deletedAt
        : deletedAt as DateTime?,
  );
}

class Perspective {
  final String day;
  final String authorId;
  final String body;
  final String? bodyKey;
  final bool ready;
  final bool revealedEarly;

  const Perspective({
    required this.day,
    this.authorId = '',
    this.body = '',
    this.bodyKey,
    this.ready = false,
    this.revealedEarly = false,
  });

  Map<String, dynamic> toJson() => {
    'day': day,
    'authorId': authorId,
    'body': body,
    'bodyKey': bodyKey,
    'ready': ready,
    'revealedEarly': revealedEarly,
  };

  factory Perspective.fromJson(Map<String, dynamic> json) => Perspective(
    day: json['day'] as String,
    authorId: json['authorId'] as String? ?? '',
    body: json['body'] as String? ?? '',
    bodyKey: json['bodyKey'] as String?,
    ready: json['ready'] as bool? ?? false,
    revealedEarly: json['revealedEarly'] as bool? ?? false,
  );

  Perspective copyWith({
    bool? ready,
    bool? revealedEarly,
    String? body,
    String? authorId,
  }) => Perspective(
    day: day,
    authorId: authorId ?? this.authorId,
    body: body ?? this.body,
    bodyKey: body == null ? bodyKey : null,
    ready: ready ?? this.ready,
    revealedEarly: revealedEarly ?? this.revealedEarly,
  );
}

/// One member of the couple space, mirroring `public.profiles`.
class Profile {
  final String id;
  final String displayName;
  final String? avatar;
  final String locale;

  const Profile({
    required this.id,
    this.displayName = '',
    this.avatar,
    this.locale = 'en',
    this.former = false,
  });

  final bool former;

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'avatar': avatar,
    'locale': locale,
  };

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    displayName: json['displayName'] as String? ?? '',
    avatar: json['avatar'] as String?,
    locale: json['locale'] as String? ?? 'en',
  );

  Profile copyWith({String? displayName, String? avatar, String? locale}) =>
      Profile(
        id: id,
        displayName: displayName ?? this.displayName,
        avatar: avatar ?? this.avatar,
        locale: locale ?? this.locale,
        former: former,
      );
}

/// The device settings that used to live in the JSON blob.
class AppSettings {
  final String locale;
  final String themeMode;
  final bool discreet;
  final bool welcomeSeen;
  final int viewYear;
  final int viewMonth;
  final int selectedDay;
  final NotificationSettings notifications;
  final String? notificationTimezone;

  const AppSettings({
    this.locale = 'en',
    this.themeMode = 'light',
    this.discreet = false,
    this.welcomeSeen = false,
    this.viewYear = 2026,
    this.viewMonth = 12,
    this.selectedDay = 12,
    this.notifications = const NotificationSettings(),
    this.notificationTimezone,
  });

  AppSettings copyWith({
    String? locale,
    String? themeMode,
    bool? discreet,
    bool? welcomeSeen,
    int? viewYear,
    int? viewMonth,
    int? selectedDay,
    NotificationSettings? notifications,
    String? notificationTimezone,
  }) => AppSettings(
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    discreet: discreet ?? this.discreet,
    welcomeSeen: welcomeSeen ?? this.welcomeSeen,
    viewYear: viewYear ?? this.viewYear,
    viewMonth: viewMonth ?? this.viewMonth,
    selectedDay: selectedDay ?? this.selectedDay,
    notifications: notifications ?? this.notifications,
    notificationTimezone: notificationTimezone ?? this.notificationTimezone,
  );
}

enum MediaVariant { original, display, thumb }

const _mediaRefPrefix = 'media:';

String mediaRef(String id) => '$_mediaRefPrefix$id';

String? mediaIdOf(String ref) => ref.startsWith(_mediaRefPrefix)
    ? ref.substring(_mediaRefPrefix.length)
    : null;

/// One photo attached to an entry or a day page.
///
/// A row either holds a picked photo as base64 ([localBase64]) until upload,
/// or points at a stored file ([storagePath]) or a remote [remoteUrl].
class MediaAttachment {
  final String id;
  final String? entryId;
  final String? dayId;
  final String? storagePath;
  final String? thumbPath;
  final int? byteSize;
  final String? remoteUrl;
  final String? localBase64;
  final String mediaType;
  final int position;
  final int? width;
  final int? height;
  final String? checksum;
  final DateTime? takenAt;

  const MediaAttachment({
    required this.id,
    this.entryId,
    this.dayId,
    this.storagePath,
    this.thumbPath,
    this.byteSize,
    this.remoteUrl,
    this.localBase64,
    this.mediaType = 'photo',
    this.position = 0,
    this.width,
    this.height,
    this.checksum,
    this.takenAt,
  });
}

/// A queued local mutation waiting to be pushed to the server.
class SyncOperation {
  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String? payload;
  final int attemptCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SyncOperation({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    this.payload,
    this.attemptCount = 0,
    this.nextAttemptAt,
    this.failure,
    this.accountId,
    this.coupleId,
    required this.createdAt,
    required this.updatedAt,
  });

  final DateTime? nextAttemptAt;
  final String? failure;
  final String? accountId;
  final String? coupleId;
}

enum Mood { happy, calm, loved, excited, tired, sad }

enum DayField { mood, location }

const maxLocationLength = 80;
const maxCommentLength = 500;
const maxDateIdeaTitleLength = 120;
const maxDateIdeaDetailsLength = 1000;

enum DateIdeaStatus { idea, done }

class DateIdea {
  final String id;
  final String title;
  final String details;
  final DateIdeaStatus status;
  final String? plannedDate;
  final DateTime createdAt;

  const DateIdea({
    required this.id,
    required this.title,
    this.details = '',
    this.status = DateIdeaStatus.idea,
    this.plannedDate,
    required this.createdAt,
  });

  bool get isDone => status == DateIdeaStatus.done;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'details': details,
    'status': status.name,
    'plannedDate': plannedDate,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DateIdea.fromJson(Map<String, dynamic> json) => DateIdea(
    id: json['id'] as String,
    title: json['title'] as String,
    details: json['details'] as String,
    status: DateIdeaStatus.values.byName(json['status'] as String),
    plannedDate: json['plannedDate'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  DateIdea copyWith({
    String? title,
    String? details,
    DateIdeaStatus? status,
    Object? plannedDate = _unsetPlannedDate,
  }) => DateIdea(
    id: id,
    title: title ?? this.title,
    details: details ?? this.details,
    status: status ?? this.status,
    plannedDate: identical(plannedDate, _unsetPlannedDate)
        ? this.plannedDate
        : plannedDate as String?,
    createdAt: createdAt,
  );
}

const _unsetPlannedDate = Object();

class Comment {
  final String id;
  final String entryId;
  final String authorId;
  final String body;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.entryId,
    required this.authorId,
    required this.body,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'entryId': entryId,
    'authorId': authorId,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    id: json['id'] as String,
    entryId: json['entryId'] as String,
    authorId: json['authorId'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  Comment copyWith({String? authorId, String? body}) => Comment(
    id: id,
    entryId: entryId,
    authorId: authorId ?? this.authorId,
    body: body ?? this.body,
    createdAt: createdAt,
  );
}

class Reaction {
  final String entryId;
  final String authorId;

  const Reaction({required this.entryId, required this.authorId});

  Map<String, dynamic> toJson() => {'entryId': entryId, 'authorId': authorId};

  factory Reaction.fromJson(Map<String, dynamic> json) => Reaction(
    entryId: json['entryId'] as String,
    authorId: json['authorId'] as String,
  );
}

class AppData {
  final List<MemoryEntry> entries;
  final List<Perspective> perspectives;
  final List<Profile> profiles;
  final List<String> openedCapsules;
  final String locale;
  final String themeMode;
  final bool discreet;
  final bool welcomeSeen;
  final int viewYear;
  final int viewMonth;
  final int selectedDay;
  final NotificationSettings notificationSettings;
  final String? notificationTimezone;
  final String? anniversaryDate;
  final String? coupleTimezone;
  final String? coupleName;
  final Map<String, String> covers;
  final Map<String, String> moods;
  final Map<String, String> locations;
  final List<Comment> comments;
  final List<Reaction> reactions;
  final List<DateIdea> dateIdeas;

  const AppData({
    this.entries = const [],
    this.perspectives = const [],
    this.profiles = const [],
    this.openedCapsules = const [],
    this.locale = 'en',
    this.themeMode = 'light',
    this.discreet = false,
    this.welcomeSeen = false,
    this.viewYear = 2026,
    this.viewMonth = 12,
    this.selectedDay = 12,
    this.notificationSettings = const NotificationSettings(),
    this.notificationTimezone,
    this.anniversaryDate,
    this.coupleTimezone,
    this.coupleName,
    this.covers = const {},
    this.moods = const {},
    this.locations = const {},
    this.comments = const [],
    this.reactions = const [],
    this.dateIdeas = const [],
  });

  MemoryEntry? get anniversaryMilestone {
    final date = anniversaryDate;
    if (date == null) return null;
    return MemoryEntry(
      id: anniversaryMilestoneId,
      day: date,
      kind: EntryKind.milestone,
      title: 'Our anniversary',
      titleKey: 'milestoneAnniversary',
      recurrence: 'yearly',
      createdAt: DateTime.parse(date),
    );
  }

  List<MemoryEntry> withAnniversary(Iterable<MemoryEntry> milestones) {
    final anniversary = anniversaryMilestone;
    if (anniversary == null) return milestones.toList();
    return [
      for (final milestone in milestones)
        if (milestone.titleKey != anniversary.titleKey) milestone,
      anniversary,
    ];
  }

  /// The device settings part of this state, as stored by the settings table.
  AppSettings get settings => AppSettings(
    locale: locale,
    themeMode: themeMode,
    discreet: discreet,
    welcomeSeen: welcomeSeen,
    viewYear: viewYear,
    viewMonth: viewMonth,
    selectedDay: selectedDay,
    notifications: notificationSettings,
    notificationTimezone: notificationTimezone,
  );

  AppData withSettings(AppSettings settings) => copyWith(
    locale: settings.locale,
    themeMode: settings.themeMode,
    discreet: settings.discreet,
    welcomeSeen: settings.welcomeSeen,
    viewYear: settings.viewYear,
    viewMonth: settings.viewMonth,
    selectedDay: settings.selectedDay,
    notificationSettings: settings.notifications,
    notificationTimezone: settings.notificationTimezone,
  );

  Map<String, dynamic> toJson() => {
    'version': 1,
    'entries': entries.map((e) => e.toJson()).toList(),
    'perspectives': perspectives.map((e) => e.toJson()).toList(),
    'profiles': profiles.map((e) => e.toJson()).toList(),
    'openedCapsules': openedCapsules,
    'locale': locale,
    'themeMode': themeMode,
    'discreet': discreet,
    'welcomeSeen': welcomeSeen,
    'viewYear': viewYear,
    'viewMonth': viewMonth,
    'selectedDay': selectedDay,
    'notificationSettings': notificationSettings.toJson(),
    'notificationTimezone': notificationTimezone,
    'anniversaryDate': anniversaryDate,
  };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
    entries: (json['entries'] as List<dynamic>? ?? [])
        .map((e) => MemoryEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    perspectives: (json['perspectives'] as List<dynamic>? ?? [])
        .map((e) => Perspective.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    profiles: (json['profiles'] as List<dynamic>? ?? [])
        .map((e) => Profile.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    openedCapsules: (json['openedCapsules'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    locale: json['locale'] as String? ?? 'en',
    themeMode: json['themeMode'] as String? ?? 'light',
    discreet: json['discreet'] as bool? ?? false,
    welcomeSeen: json['welcomeSeen'] as bool? ?? false,
    viewYear: json['viewYear'] as int? ?? 2026,
    viewMonth: json['viewMonth'] as int? ?? 12,
    selectedDay: json['selectedDay'] as int? ?? 12,
    notificationSettings: NotificationSettings.fromJson(
      json['notificationSettings'],
    ),
    notificationTimezone: json['notificationTimezone'] as String?,
    anniversaryDate: json['anniversaryDate'] as String?,
  );

  AppData copyWith({
    List<MemoryEntry>? entries,
    List<Comment>? comments,
    List<Reaction>? reactions,
    List<DateIdea>? dateIdeas,
    List<Perspective>? perspectives,
    List<Profile>? profiles,
    List<String>? openedCapsules,
    String? locale,
    String? themeMode,
    bool? discreet,
    bool? welcomeSeen,
    int? viewYear,
    int? viewMonth,
    int? selectedDay,
    NotificationSettings? notificationSettings,
    String? notificationTimezone,
    Object? anniversaryDate = _unsetAnniversary,
    String? coupleTimezone,
    String? coupleName,
    Map<String, String>? covers,
    Map<String, String>? moods,
    Map<String, String>? locations,
  }) => AppData(
    entries: entries ?? this.entries,
    comments: comments ?? this.comments,
    reactions: reactions ?? this.reactions,
    dateIdeas: dateIdeas ?? this.dateIdeas,
    perspectives: perspectives ?? this.perspectives,
    profiles: profiles ?? this.profiles,
    openedCapsules: openedCapsules ?? this.openedCapsules,
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    discreet: discreet ?? this.discreet,
    welcomeSeen: welcomeSeen ?? this.welcomeSeen,
    viewYear: viewYear ?? this.viewYear,
    viewMonth: viewMonth ?? this.viewMonth,
    selectedDay: selectedDay ?? this.selectedDay,
    notificationSettings: notificationSettings ?? this.notificationSettings,
    notificationTimezone: notificationTimezone ?? this.notificationTimezone,
    anniversaryDate: identical(anniversaryDate, _unsetAnniversary)
        ? this.anniversaryDate
        : anniversaryDate as String?,
    coupleTimezone: coupleTimezone ?? this.coupleTimezone,
    coupleName: coupleName ?? this.coupleName,
    covers: covers ?? this.covers,
    moods: moods ?? this.moods,
    locations: locations ?? this.locations,
  );

  factory AppData.firstStart({
    required bool production,
    required DateTime now,
  }) => production
      ? AppData(
          profiles: const [Profile(id: localProfileId)],
          viewYear: now.year,
          viewMonth: now.month,
          selectedDay: now.day,
        )
      : AppData.seed();

  factory AppData.seed() {
    final now = DateTime.now();
    MemoryEntry entry(
      String day,
      EntryKind kind, {
      String id = '',
      String title = '',
      String? titleKey,
      String body = '',
      String? bodyKey,
      Visibility visibility = Visibility.shared,
      String? revealDate,
      String recurrence = 'none',
      List<String> photoUrls = const [],
    }) => MemoryEntry(
      id: id.isEmpty ? 'seed-$day-$kind-${titleKey ?? title}' : id,
      day: day,
      authorId: localProfileId,
      kind: kind,
      title: title,
      titleKey: titleKey,
      body: body,
      bodyKey: bodyKey,
      visibility: visibility,
      revealDate: revealDate,
      recurrence: recurrence,
      photoUrls: photoUrls,
      createdAt: now,
    );

    return AppData(
      entries: [
        entry(
          '2026-12-08',
          EntryKind.milestone,
          title: 'Pizza place we love',
          titleKey: 'milestoneDateNight',
          recurrence: 'monthly',
        ),
        entry(
          '2026-12-12',
          EntryKind.note,
          body: 'We took the long way home and talked about everything.',
          bodyKey: 'demoSharedNote',
          photoUrls: const [
            'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?w=900&q=80&auto=format&fit=crop',
          ],
        ),
        entry(
          '2026-12-22',
          EntryKind.note,
          body: 'Sunday pancakes and slow music.',
        ),
        entry(
          '2026-12-24',
          EntryKind.capsule,
          body: 'Open this when winter feels long.',
          bodyKey: 'capsuleDefaultNote',
          revealDate: '2026-12-30',
        ),
        entry(
          '2026-12-30',
          EntryKind.milestone,
          title: 'Our anniversary',
          titleKey: 'milestoneAnniversary',
          recurrence: 'yearly',
        ),
        entry(
          '2027-02-14',
          EntryKind.milestone,
          title: 'Vienna weekend',
          titleKey: 'milestoneTrip',
        ),
        entry(
          '2024-04-08',
          EntryKind.milestone,
          title: 'Where it started',
          titleKey: 'milestoneFirstDate',
          recurrence: 'yearly',
        ),
      ],
      profiles: const [Profile(id: localProfileId)],
      perspectives: const [
        Perspective(
          day: '2026-12-12',
          authorId: localProfileId,
          body: 'I loved how easy today felt. No plans, just us.',
          bodyKey: 'demoPerspectiveNote',
          ready: true,
        ),
        Perspective(
          day: '2026-12-12',
          authorId: localPartnerProfileId,
          body: 'Me too. I want to remember this.',
          bodyKey: 'demoPerspectiveReply',
        ),
      ],
    );
  }

  String encode() => jsonEncode(toJson());

  static AppData decode(String raw) {
    try {
      return AppData.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return AppData.seed();
    }
  }
}
