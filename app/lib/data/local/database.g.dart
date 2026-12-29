// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles
    with TableInfo<$ProfilesTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ProfilesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ProfilesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ProfilesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _avatarMediaIdMeta = const VerificationMeta(
    'avatarMediaId',
  );
  @override
  late final GeneratedColumn<String> avatarMediaId = GeneratedColumn<String>(
    'avatar_media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    displayName,
    avatarMediaId,
    locale,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('avatar_media_id')) {
      context.handle(
        _avatarMediaIdMeta,
        avatarMediaId.isAcceptableOrUnknown(
          data['avatar_media_id']!,
          _avatarMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $ProfilesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ProfilesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $ProfilesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      avatarMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_media_id'],
      ),
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String displayName;
  final String? avatarMediaId;
  final String locale;
  const ProfileRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.displayName,
    this.avatarMediaId,
    required this.locale,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $ProfilesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ProfilesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ProfilesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || avatarMediaId != null) {
      map['avatar_media_id'] = Variable<String>(avatarMediaId);
    }
    map['locale'] = Variable<String>(locale);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      displayName: Value(displayName),
      avatarMediaId: avatarMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarMediaId),
      locale: Value(locale),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      displayName: serializer.fromJson<String>(json['displayName']),
      avatarMediaId: serializer.fromJson<String?>(json['avatarMediaId']),
      locale: serializer.fromJson<String>(json['locale']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'displayName': serializer.toJson<String>(displayName),
      'avatarMediaId': serializer.toJson<String?>(avatarMediaId),
      'locale': serializer.toJson<String>(locale),
    };
  }

  ProfileRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? displayName,
    Value<String?> avatarMediaId = const Value.absent(),
    String? locale,
  }) => ProfileRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    displayName: displayName ?? this.displayName,
    avatarMediaId: avatarMediaId.present
        ? avatarMediaId.value
        : this.avatarMediaId,
    locale: locale ?? this.locale,
  );
  ProfileRow copyWithCompanion(ProfilesCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      avatarMediaId: data.avatarMediaId.present
          ? data.avatarMediaId.value
          : this.avatarMediaId,
      locale: data.locale.present ? data.locale.value : this.locale,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('displayName: $displayName, ')
          ..write('avatarMediaId: $avatarMediaId, ')
          ..write('locale: $locale')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    displayName,
    avatarMediaId,
    locale,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.displayName == this.displayName &&
          other.avatarMediaId == this.avatarMediaId &&
          other.locale == this.locale);
}

class ProfilesCompanion extends UpdateCompanion<ProfileRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> displayName;
  final Value<String?> avatarMediaId;
  final Value<String> locale;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarMediaId = const Value.absent(),
    this.locale = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarMediaId = const Value.absent(),
    this.locale = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProfileRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? displayName,
    Expression<String>? avatarMediaId,
    Expression<String>? locale,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (displayName != null) 'display_name': displayName,
      if (avatarMediaId != null) 'avatar_media_id': avatarMediaId,
      if (locale != null) 'locale': locale,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? displayName,
    Value<String?>? avatarMediaId,
    Value<String>? locale,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      displayName: displayName ?? this.displayName,
      avatarMediaId: avatarMediaId ?? this.avatarMediaId,
      locale: locale ?? this.locale,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ProfilesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ProfilesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ProfilesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (avatarMediaId.present) {
      map['avatar_media_id'] = Variable<String>(avatarMediaId.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('displayName: $displayName, ')
          ..write('avatarMediaId: $avatarMediaId, ')
          ..write('locale: $locale, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CouplesTable extends Couples with TableInfo<$CouplesTable, CoupleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CouplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CouplesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CouplesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CouplesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<String?, String> anniversaryDate =
      GeneratedColumn<String>(
        'anniversary_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<String?>($CouplesTable.$converteranniversaryDaten);
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('UTC'),
  );
  static const VerificationMeta _themeIdMeta = const VerificationMeta(
    'themeId',
  );
  @override
  late final GeneratedColumn<String> themeId = GeneratedColumn<String>(
    'theme_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    name,
    anniversaryDate,
    timezone,
    themeId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'couples';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoupleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    }
    if (data.containsKey('theme_id')) {
      context.handle(
        _themeIdMeta,
        themeId.isAcceptableOrUnknown(data['theme_id']!, _themeIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CoupleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoupleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $CouplesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CouplesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $CouplesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      anniversaryDate: $CouplesTable.$converteranniversaryDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}anniversary_date'],
        ),
      ),
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      themeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_id'],
      ),
    );
  }

  @override
  $CouplesTable createAlias(String alias) {
    return $CouplesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<String, String> $converteranniversaryDate =
      const DateOnlyTextConverter();
  static TypeConverter<String?, String?> $converteranniversaryDaten =
      NullAwareTypeConverter.wrap($converteranniversaryDate);
}

class CoupleRow extends DataClass implements Insertable<CoupleRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String? name;
  final String? anniversaryDate;
  final String timezone;
  final String? themeId;
  const CoupleRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    this.name,
    this.anniversaryDate,
    required this.timezone,
    this.themeId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $CouplesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CouplesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $CouplesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || anniversaryDate != null) {
      map['anniversary_date'] = Variable<String>(
        $CouplesTable.$converteranniversaryDaten.toSql(anniversaryDate),
      );
    }
    map['timezone'] = Variable<String>(timezone);
    if (!nullToAbsent || themeId != null) {
      map['theme_id'] = Variable<String>(themeId);
    }
    return map;
  }

  CouplesCompanion toCompanion(bool nullToAbsent) {
    return CouplesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      anniversaryDate: anniversaryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(anniversaryDate),
      timezone: Value(timezone),
      themeId: themeId == null && nullToAbsent
          ? const Value.absent()
          : Value(themeId),
    );
  }

  factory CoupleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoupleRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      name: serializer.fromJson<String?>(json['name']),
      anniversaryDate: serializer.fromJson<String?>(json['anniversaryDate']),
      timezone: serializer.fromJson<String>(json['timezone']),
      themeId: serializer.fromJson<String?>(json['themeId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'name': serializer.toJson<String?>(name),
      'anniversaryDate': serializer.toJson<String?>(anniversaryDate),
      'timezone': serializer.toJson<String>(timezone),
      'themeId': serializer.toJson<String?>(themeId),
    };
  }

  CoupleRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    Value<String?> name = const Value.absent(),
    Value<String?> anniversaryDate = const Value.absent(),
    String? timezone,
    Value<String?> themeId = const Value.absent(),
  }) => CoupleRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    name: name.present ? name.value : this.name,
    anniversaryDate: anniversaryDate.present
        ? anniversaryDate.value
        : this.anniversaryDate,
    timezone: timezone ?? this.timezone,
    themeId: themeId.present ? themeId.value : this.themeId,
  );
  CoupleRow copyWithCompanion(CouplesCompanion data) {
    return CoupleRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      name: data.name.present ? data.name.value : this.name,
      anniversaryDate: data.anniversaryDate.present
          ? data.anniversaryDate.value
          : this.anniversaryDate,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      themeId: data.themeId.present ? data.themeId.value : this.themeId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoupleRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('name: $name, ')
          ..write('anniversaryDate: $anniversaryDate, ')
          ..write('timezone: $timezone, ')
          ..write('themeId: $themeId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    name,
    anniversaryDate,
    timezone,
    themeId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoupleRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.name == this.name &&
          other.anniversaryDate == this.anniversaryDate &&
          other.timezone == this.timezone &&
          other.themeId == this.themeId);
}

class CouplesCompanion extends UpdateCompanion<CoupleRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String?> name;
  final Value<String?> anniversaryDate;
  final Value<String> timezone;
  final Value<String?> themeId;
  final Value<int> rowid;
  const CouplesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.name = const Value.absent(),
    this.anniversaryDate = const Value.absent(),
    this.timezone = const Value.absent(),
    this.themeId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CouplesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.name = const Value.absent(),
    this.anniversaryDate = const Value.absent(),
    this.timezone = const Value.absent(),
    this.themeId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CoupleRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? name,
    Expression<String>? anniversaryDate,
    Expression<String>? timezone,
    Expression<String>? themeId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (name != null) 'name': name,
      if (anniversaryDate != null) 'anniversary_date': anniversaryDate,
      if (timezone != null) 'timezone': timezone,
      if (themeId != null) 'theme_id': themeId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CouplesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String?>? name,
    Value<String?>? anniversaryDate,
    Value<String>? timezone,
    Value<String?>? themeId,
    Value<int>? rowid,
  }) {
    return CouplesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      name: name ?? this.name,
      anniversaryDate: anniversaryDate ?? this.anniversaryDate,
      timezone: timezone ?? this.timezone,
      themeId: themeId ?? this.themeId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CouplesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CouplesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $CouplesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (anniversaryDate.present) {
      map['anniversary_date'] = Variable<String>(
        $CouplesTable.$converteranniversaryDaten.toSql(anniversaryDate.value),
      );
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (themeId.present) {
      map['theme_id'] = Variable<String>(themeId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CouplesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('name: $name, ')
          ..write('anniversaryDate: $anniversaryDate, ')
          ..write('timezone: $timezone, ')
          ..write('themeId: $themeId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DayPagesTable extends DayPages
    with TableInfo<$DayPagesTable, DayPageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DayPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DayPagesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DayPagesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($DayPagesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<String, String> localDate =
      GeneratedColumn<String>(
        'local_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<String>($DayPagesTable.$converterlocalDate);
  static const VerificationMeta _coverMediaIdMeta = const VerificationMeta(
    'coverMediaId',
  );
  @override
  late final GeneratedColumn<String> coverMediaId = GeneratedColumn<String>(
    'cover_media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _moodMeta = const VerificationMeta('mood');
  @override
  late final GeneratedColumn<String> mood = GeneratedColumn<String>(
    'mood',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationLabelMeta = const VerificationMeta(
    'locationLabel',
  );
  @override
  late final GeneratedColumn<String> locationLabel = GeneratedColumn<String>(
    'location_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    localDate,
    coverMediaId,
    mood,
    locationLabel,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'day_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<DayPageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coupleIdMeta);
    }
    if (data.containsKey('cover_media_id')) {
      context.handle(
        _coverMediaIdMeta,
        coverMediaId.isAcceptableOrUnknown(
          data['cover_media_id']!,
          _coverMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('mood')) {
      context.handle(
        _moodMeta,
        mood.isAcceptableOrUnknown(data['mood']!, _moodMeta),
      );
    }
    if (data.containsKey('location_label')) {
      context.handle(
        _locationLabelMeta,
        locationLabel.isAcceptableOrUnknown(
          data['location_label']!,
          _locationLabelMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {coupleId, localDate},
  ];
  @override
  DayPageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DayPageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $DayPagesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $DayPagesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $DayPagesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      )!,
      localDate: $DayPagesTable.$converterlocalDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}local_date'],
        )!,
      ),
      coverMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_media_id'],
      ),
      mood: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mood'],
      ),
      locationLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_label'],
      ),
    );
  }

  @override
  $DayPagesTable createAlias(String alias) {
    return $DayPagesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<String, String> $converterlocalDate =
      const DateOnlyTextConverter();
}

class DayPageRow extends DataClass implements Insertable<DayPageRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String coupleId;
  final String localDate;
  final String? coverMediaId;
  final String? mood;
  final String? locationLabel;
  const DayPageRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.coupleId,
    required this.localDate,
    this.coverMediaId,
    this.mood,
    this.locationLabel,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $DayPagesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $DayPagesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $DayPagesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['couple_id'] = Variable<String>(coupleId);
    {
      map['local_date'] = Variable<String>(
        $DayPagesTable.$converterlocalDate.toSql(localDate),
      );
    }
    if (!nullToAbsent || coverMediaId != null) {
      map['cover_media_id'] = Variable<String>(coverMediaId);
    }
    if (!nullToAbsent || mood != null) {
      map['mood'] = Variable<String>(mood);
    }
    if (!nullToAbsent || locationLabel != null) {
      map['location_label'] = Variable<String>(locationLabel);
    }
    return map;
  }

  DayPagesCompanion toCompanion(bool nullToAbsent) {
    return DayPagesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      coupleId: Value(coupleId),
      localDate: Value(localDate),
      coverMediaId: coverMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(coverMediaId),
      mood: mood == null && nullToAbsent ? const Value.absent() : Value(mood),
      locationLabel: locationLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(locationLabel),
    );
  }

  factory DayPageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DayPageRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      coupleId: serializer.fromJson<String>(json['coupleId']),
      localDate: serializer.fromJson<String>(json['localDate']),
      coverMediaId: serializer.fromJson<String?>(json['coverMediaId']),
      mood: serializer.fromJson<String?>(json['mood']),
      locationLabel: serializer.fromJson<String?>(json['locationLabel']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'coupleId': serializer.toJson<String>(coupleId),
      'localDate': serializer.toJson<String>(localDate),
      'coverMediaId': serializer.toJson<String?>(coverMediaId),
      'mood': serializer.toJson<String?>(mood),
      'locationLabel': serializer.toJson<String?>(locationLabel),
    };
  }

  DayPageRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? coupleId,
    String? localDate,
    Value<String?> coverMediaId = const Value.absent(),
    Value<String?> mood = const Value.absent(),
    Value<String?> locationLabel = const Value.absent(),
  }) => DayPageRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    coupleId: coupleId ?? this.coupleId,
    localDate: localDate ?? this.localDate,
    coverMediaId: coverMediaId.present ? coverMediaId.value : this.coverMediaId,
    mood: mood.present ? mood.value : this.mood,
    locationLabel: locationLabel.present
        ? locationLabel.value
        : this.locationLabel,
  );
  DayPageRow copyWithCompanion(DayPagesCompanion data) {
    return DayPageRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      coverMediaId: data.coverMediaId.present
          ? data.coverMediaId.value
          : this.coverMediaId,
      mood: data.mood.present ? data.mood.value : this.mood,
      locationLabel: data.locationLabel.present
          ? data.locationLabel.value
          : this.locationLabel,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DayPageRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('localDate: $localDate, ')
          ..write('coverMediaId: $coverMediaId, ')
          ..write('mood: $mood, ')
          ..write('locationLabel: $locationLabel')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    localDate,
    coverMediaId,
    mood,
    locationLabel,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DayPageRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.coupleId == this.coupleId &&
          other.localDate == this.localDate &&
          other.coverMediaId == this.coverMediaId &&
          other.mood == this.mood &&
          other.locationLabel == this.locationLabel);
}

class DayPagesCompanion extends UpdateCompanion<DayPageRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> coupleId;
  final Value<String> localDate;
  final Value<String?> coverMediaId;
  final Value<String?> mood;
  final Value<String?> locationLabel;
  final Value<int> rowid;
  const DayPagesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.localDate = const Value.absent(),
    this.coverMediaId = const Value.absent(),
    this.mood = const Value.absent(),
    this.locationLabel = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DayPagesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String coupleId,
    required String localDate,
    this.coverMediaId = const Value.absent(),
    this.mood = const Value.absent(),
    this.locationLabel = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       coupleId = Value(coupleId),
       localDate = Value(localDate);
  static Insertable<DayPageRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? coupleId,
    Expression<String>? localDate,
    Expression<String>? coverMediaId,
    Expression<String>? mood,
    Expression<String>? locationLabel,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (coupleId != null) 'couple_id': coupleId,
      if (localDate != null) 'local_date': localDate,
      if (coverMediaId != null) 'cover_media_id': coverMediaId,
      if (mood != null) 'mood': mood,
      if (locationLabel != null) 'location_label': locationLabel,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DayPagesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? coupleId,
    Value<String>? localDate,
    Value<String?>? coverMediaId,
    Value<String?>? mood,
    Value<String?>? locationLabel,
    Value<int>? rowid,
  }) {
    return DayPagesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      coupleId: coupleId ?? this.coupleId,
      localDate: localDate ?? this.localDate,
      coverMediaId: coverMediaId ?? this.coverMediaId,
      mood: mood ?? this.mood,
      locationLabel: locationLabel ?? this.locationLabel,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $DayPagesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $DayPagesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $DayPagesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(
        $DayPagesTable.$converterlocalDate.toSql(localDate.value),
      );
    }
    if (coverMediaId.present) {
      map['cover_media_id'] = Variable<String>(coverMediaId.value);
    }
    if (mood.present) {
      map['mood'] = Variable<String>(mood.value);
    }
    if (locationLabel.present) {
      map['location_label'] = Variable<String>(locationLabel.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DayPagesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('localDate: $localDate, ')
          ..write('coverMediaId: $coverMediaId, ')
          ..write('mood: $mood, ')
          ..write('locationLabel: $locationLabel, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MemoryEntriesTable extends MemoryEntries
    with TableInfo<$MemoryEntriesTable, MemoryEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MemoryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MemoryEntriesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MemoryEntriesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MemoryEntriesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _dayIdMeta = const VerificationMeta('dayId');
  @override
  late final GeneratedColumn<String> dayId = GeneratedColumn<String>(
    'day_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryKind>($MemoryEntriesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<Visibility, String> visibility =
      GeneratedColumn<String>(
        'visibility',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Visibility>($MemoryEntriesTable.$convertervisibility);
  static const VerificationMeta _sealedStateMeta = const VerificationMeta(
    'sealedState',
  );
  @override
  late final GeneratedColumn<String> sealedState = GeneratedColumn<String>(
    'sealed_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bodyKeyMeta = const VerificationMeta(
    'bodyKey',
  );
  @override
  late final GeneratedColumn<String> bodyKey = GeneratedColumn<String>(
    'body_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<String?, String> revealDate =
      GeneratedColumn<String>(
        'reveal_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<String?>($MemoryEntriesTable.$converterrevealDaten);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> revealedAt =
      GeneratedColumn<int>(
        'revealed_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MemoryEntriesTable.$converterrevealedAtn);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _titleKeyMeta = const VerificationMeta(
    'titleKey',
  );
  @override
  late final GeneratedColumn<String> titleKey = GeneratedColumn<String>(
    'title_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capsuleVisibleToPartnerMeta =
      const VerificationMeta('capsuleVisibleToPartner');
  @override
  late final GeneratedColumn<bool> capsuleVisibleToPartner =
      GeneratedColumn<bool>(
        'capsule_visible_to_partner',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("capsule_visible_to_partner" IN (0, 1))',
        ),
        defaultValue: const Constant(true),
      );
  static const VerificationMeta _recurrenceMeta = const VerificationMeta(
    'recurrence',
  );
  @override
  late final GeneratedColumn<String> recurrence = GeneratedColumn<String>(
    'recurrence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _wasPushedMeta = const VerificationMeta(
    'wasPushed',
  );
  @override
  late final GeneratedColumn<bool> wasPushed = GeneratedColumn<bool>(
    'was_pushed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_pushed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    dayId,
    coupleId,
    authorId,
    kind,
    visibility,
    sealedState,
    bodyKey,
    revealDate,
    revealedAt,
    title,
    titleKey,
    capsuleVisibleToPartner,
    recurrence,
    wasPushed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'memory_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemoryEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('day_id')) {
      context.handle(
        _dayIdMeta,
        dayId.isAcceptableOrUnknown(data['day_id']!, _dayIdMeta),
      );
    } else if (isInserting) {
      context.missing(_dayIdMeta);
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coupleIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('sealed_state')) {
      context.handle(
        _sealedStateMeta,
        sealedState.isAcceptableOrUnknown(
          data['sealed_state']!,
          _sealedStateMeta,
        ),
      );
    }
    if (data.containsKey('body_key')) {
      context.handle(
        _bodyKeyMeta,
        bodyKey.isAcceptableOrUnknown(data['body_key']!, _bodyKeyMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('title_key')) {
      context.handle(
        _titleKeyMeta,
        titleKey.isAcceptableOrUnknown(data['title_key']!, _titleKeyMeta),
      );
    }
    if (data.containsKey('capsule_visible_to_partner')) {
      context.handle(
        _capsuleVisibleToPartnerMeta,
        capsuleVisibleToPartner.isAcceptableOrUnknown(
          data['capsule_visible_to_partner']!,
          _capsuleVisibleToPartnerMeta,
        ),
      );
    }
    if (data.containsKey('recurrence')) {
      context.handle(
        _recurrenceMeta,
        recurrence.isAcceptableOrUnknown(data['recurrence']!, _recurrenceMeta),
      );
    }
    if (data.containsKey('was_pushed')) {
      context.handle(
        _wasPushedMeta,
        wasPushed.isAcceptableOrUnknown(data['was_pushed']!, _wasPushedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MemoryEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemoryEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $MemoryEntriesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $MemoryEntriesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $MemoryEntriesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      dayId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_id'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      kind: $MemoryEntriesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      visibility: $MemoryEntriesTable.$convertervisibility.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}visibility'],
        )!,
      ),
      sealedState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sealed_state'],
      ),
      bodyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_key'],
      ),
      revealDate: $MemoryEntriesTable.$converterrevealDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reveal_date'],
        ),
      ),
      revealedAt: $MemoryEntriesTable.$converterrevealedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}revealed_at'],
        ),
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_key'],
      ),
      capsuleVisibleToPartner: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}capsule_visible_to_partner'],
      )!,
      recurrence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence'],
      )!,
      wasPushed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_pushed'],
      )!,
    );
  }

  @override
  $MemoryEntriesTable createAlias(String alias) {
    return $MemoryEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<EntryKind, String> $converterkind =
      const EntryKindConverter();
  static TypeConverter<Visibility, String> $convertervisibility =
      const VisibilityConverter();
  static TypeConverter<String, String> $converterrevealDate =
      const DateOnlyTextConverter();
  static TypeConverter<String?, String?> $converterrevealDaten =
      NullAwareTypeConverter.wrap($converterrevealDate);
  static TypeConverter<DateTime, int> $converterrevealedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterrevealedAtn =
      NullAwareTypeConverter.wrap($converterrevealedAt);
}

class MemoryEntryRow extends DataClass implements Insertable<MemoryEntryRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String dayId;
  final String coupleId;
  final String authorId;
  final EntryKind kind;
  final Visibility visibility;
  final String? sealedState;
  final String? bodyKey;
  final String? revealDate;
  final DateTime? revealedAt;
  final String title;
  final String? titleKey;
  final bool capsuleVisibleToPartner;
  final String recurrence;
  final bool wasPushed;
  const MemoryEntryRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.dayId,
    required this.coupleId,
    required this.authorId,
    required this.kind,
    required this.visibility,
    this.sealedState,
    this.bodyKey,
    this.revealDate,
    this.revealedAt,
    required this.title,
    this.titleKey,
    required this.capsuleVisibleToPartner,
    required this.recurrence,
    required this.wasPushed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $MemoryEntriesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $MemoryEntriesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $MemoryEntriesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['day_id'] = Variable<String>(dayId);
    map['couple_id'] = Variable<String>(coupleId);
    map['author_id'] = Variable<String>(authorId);
    {
      map['kind'] = Variable<String>(
        $MemoryEntriesTable.$converterkind.toSql(kind),
      );
    }
    {
      map['visibility'] = Variable<String>(
        $MemoryEntriesTable.$convertervisibility.toSql(visibility),
      );
    }
    if (!nullToAbsent || sealedState != null) {
      map['sealed_state'] = Variable<String>(sealedState);
    }
    if (!nullToAbsent || bodyKey != null) {
      map['body_key'] = Variable<String>(bodyKey);
    }
    if (!nullToAbsent || revealDate != null) {
      map['reveal_date'] = Variable<String>(
        $MemoryEntriesTable.$converterrevealDaten.toSql(revealDate),
      );
    }
    if (!nullToAbsent || revealedAt != null) {
      map['revealed_at'] = Variable<int>(
        $MemoryEntriesTable.$converterrevealedAtn.toSql(revealedAt),
      );
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleKey != null) {
      map['title_key'] = Variable<String>(titleKey);
    }
    map['capsule_visible_to_partner'] = Variable<bool>(capsuleVisibleToPartner);
    map['recurrence'] = Variable<String>(recurrence);
    map['was_pushed'] = Variable<bool>(wasPushed);
    return map;
  }

  MemoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return MemoryEntriesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      dayId: Value(dayId),
      coupleId: Value(coupleId),
      authorId: Value(authorId),
      kind: Value(kind),
      visibility: Value(visibility),
      sealedState: sealedState == null && nullToAbsent
          ? const Value.absent()
          : Value(sealedState),
      bodyKey: bodyKey == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyKey),
      revealDate: revealDate == null && nullToAbsent
          ? const Value.absent()
          : Value(revealDate),
      revealedAt: revealedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revealedAt),
      title: Value(title),
      titleKey: titleKey == null && nullToAbsent
          ? const Value.absent()
          : Value(titleKey),
      capsuleVisibleToPartner: Value(capsuleVisibleToPartner),
      recurrence: Value(recurrence),
      wasPushed: Value(wasPushed),
    );
  }

  factory MemoryEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemoryEntryRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      dayId: serializer.fromJson<String>(json['dayId']),
      coupleId: serializer.fromJson<String>(json['coupleId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      kind: serializer.fromJson<EntryKind>(json['kind']),
      visibility: serializer.fromJson<Visibility>(json['visibility']),
      sealedState: serializer.fromJson<String?>(json['sealedState']),
      bodyKey: serializer.fromJson<String?>(json['bodyKey']),
      revealDate: serializer.fromJson<String?>(json['revealDate']),
      revealedAt: serializer.fromJson<DateTime?>(json['revealedAt']),
      title: serializer.fromJson<String>(json['title']),
      titleKey: serializer.fromJson<String?>(json['titleKey']),
      capsuleVisibleToPartner: serializer.fromJson<bool>(
        json['capsuleVisibleToPartner'],
      ),
      recurrence: serializer.fromJson<String>(json['recurrence']),
      wasPushed: serializer.fromJson<bool>(json['wasPushed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'dayId': serializer.toJson<String>(dayId),
      'coupleId': serializer.toJson<String>(coupleId),
      'authorId': serializer.toJson<String>(authorId),
      'kind': serializer.toJson<EntryKind>(kind),
      'visibility': serializer.toJson<Visibility>(visibility),
      'sealedState': serializer.toJson<String?>(sealedState),
      'bodyKey': serializer.toJson<String?>(bodyKey),
      'revealDate': serializer.toJson<String?>(revealDate),
      'revealedAt': serializer.toJson<DateTime?>(revealedAt),
      'title': serializer.toJson<String>(title),
      'titleKey': serializer.toJson<String?>(titleKey),
      'capsuleVisibleToPartner': serializer.toJson<bool>(
        capsuleVisibleToPartner,
      ),
      'recurrence': serializer.toJson<String>(recurrence),
      'wasPushed': serializer.toJson<bool>(wasPushed),
    };
  }

  MemoryEntryRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? dayId,
    String? coupleId,
    String? authorId,
    EntryKind? kind,
    Visibility? visibility,
    Value<String?> sealedState = const Value.absent(),
    Value<String?> bodyKey = const Value.absent(),
    Value<String?> revealDate = const Value.absent(),
    Value<DateTime?> revealedAt = const Value.absent(),
    String? title,
    Value<String?> titleKey = const Value.absent(),
    bool? capsuleVisibleToPartner,
    String? recurrence,
    bool? wasPushed,
  }) => MemoryEntryRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    dayId: dayId ?? this.dayId,
    coupleId: coupleId ?? this.coupleId,
    authorId: authorId ?? this.authorId,
    kind: kind ?? this.kind,
    visibility: visibility ?? this.visibility,
    sealedState: sealedState.present ? sealedState.value : this.sealedState,
    bodyKey: bodyKey.present ? bodyKey.value : this.bodyKey,
    revealDate: revealDate.present ? revealDate.value : this.revealDate,
    revealedAt: revealedAt.present ? revealedAt.value : this.revealedAt,
    title: title ?? this.title,
    titleKey: titleKey.present ? titleKey.value : this.titleKey,
    capsuleVisibleToPartner:
        capsuleVisibleToPartner ?? this.capsuleVisibleToPartner,
    recurrence: recurrence ?? this.recurrence,
    wasPushed: wasPushed ?? this.wasPushed,
  );
  MemoryEntryRow copyWithCompanion(MemoryEntriesCompanion data) {
    return MemoryEntryRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      dayId: data.dayId.present ? data.dayId.value : this.dayId,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      kind: data.kind.present ? data.kind.value : this.kind,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      sealedState: data.sealedState.present
          ? data.sealedState.value
          : this.sealedState,
      bodyKey: data.bodyKey.present ? data.bodyKey.value : this.bodyKey,
      revealDate: data.revealDate.present
          ? data.revealDate.value
          : this.revealDate,
      revealedAt: data.revealedAt.present
          ? data.revealedAt.value
          : this.revealedAt,
      title: data.title.present ? data.title.value : this.title,
      titleKey: data.titleKey.present ? data.titleKey.value : this.titleKey,
      capsuleVisibleToPartner: data.capsuleVisibleToPartner.present
          ? data.capsuleVisibleToPartner.value
          : this.capsuleVisibleToPartner,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      wasPushed: data.wasPushed.present ? data.wasPushed.value : this.wasPushed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemoryEntryRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('dayId: $dayId, ')
          ..write('coupleId: $coupleId, ')
          ..write('authorId: $authorId, ')
          ..write('kind: $kind, ')
          ..write('visibility: $visibility, ')
          ..write('sealedState: $sealedState, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('revealDate: $revealDate, ')
          ..write('revealedAt: $revealedAt, ')
          ..write('title: $title, ')
          ..write('titleKey: $titleKey, ')
          ..write('capsuleVisibleToPartner: $capsuleVisibleToPartner, ')
          ..write('recurrence: $recurrence, ')
          ..write('wasPushed: $wasPushed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    dayId,
    coupleId,
    authorId,
    kind,
    visibility,
    sealedState,
    bodyKey,
    revealDate,
    revealedAt,
    title,
    titleKey,
    capsuleVisibleToPartner,
    recurrence,
    wasPushed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemoryEntryRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.dayId == this.dayId &&
          other.coupleId == this.coupleId &&
          other.authorId == this.authorId &&
          other.kind == this.kind &&
          other.visibility == this.visibility &&
          other.sealedState == this.sealedState &&
          other.bodyKey == this.bodyKey &&
          other.revealDate == this.revealDate &&
          other.revealedAt == this.revealedAt &&
          other.title == this.title &&
          other.titleKey == this.titleKey &&
          other.capsuleVisibleToPartner == this.capsuleVisibleToPartner &&
          other.recurrence == this.recurrence &&
          other.wasPushed == this.wasPushed);
}

class MemoryEntriesCompanion extends UpdateCompanion<MemoryEntryRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> dayId;
  final Value<String> coupleId;
  final Value<String> authorId;
  final Value<EntryKind> kind;
  final Value<Visibility> visibility;
  final Value<String?> sealedState;
  final Value<String?> bodyKey;
  final Value<String?> revealDate;
  final Value<DateTime?> revealedAt;
  final Value<String> title;
  final Value<String?> titleKey;
  final Value<bool> capsuleVisibleToPartner;
  final Value<String> recurrence;
  final Value<bool> wasPushed;
  final Value<int> rowid;
  const MemoryEntriesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.dayId = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.kind = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sealedState = const Value.absent(),
    this.bodyKey = const Value.absent(),
    this.revealDate = const Value.absent(),
    this.revealedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.titleKey = const Value.absent(),
    this.capsuleVisibleToPartner = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MemoryEntriesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String dayId,
    required String coupleId,
    required String authorId,
    required EntryKind kind,
    required Visibility visibility,
    this.sealedState = const Value.absent(),
    this.bodyKey = const Value.absent(),
    this.revealDate = const Value.absent(),
    this.revealedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.titleKey = const Value.absent(),
    this.capsuleVisibleToPartner = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       dayId = Value(dayId),
       coupleId = Value(coupleId),
       authorId = Value(authorId),
       kind = Value(kind),
       visibility = Value(visibility);
  static Insertable<MemoryEntryRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? dayId,
    Expression<String>? coupleId,
    Expression<String>? authorId,
    Expression<String>? kind,
    Expression<String>? visibility,
    Expression<String>? sealedState,
    Expression<String>? bodyKey,
    Expression<String>? revealDate,
    Expression<int>? revealedAt,
    Expression<String>? title,
    Expression<String>? titleKey,
    Expression<bool>? capsuleVisibleToPartner,
    Expression<String>? recurrence,
    Expression<bool>? wasPushed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (dayId != null) 'day_id': dayId,
      if (coupleId != null) 'couple_id': coupleId,
      if (authorId != null) 'author_id': authorId,
      if (kind != null) 'kind': kind,
      if (visibility != null) 'visibility': visibility,
      if (sealedState != null) 'sealed_state': sealedState,
      if (bodyKey != null) 'body_key': bodyKey,
      if (revealDate != null) 'reveal_date': revealDate,
      if (revealedAt != null) 'revealed_at': revealedAt,
      if (title != null) 'title': title,
      if (titleKey != null) 'title_key': titleKey,
      if (capsuleVisibleToPartner != null)
        'capsule_visible_to_partner': capsuleVisibleToPartner,
      if (recurrence != null) 'recurrence': recurrence,
      if (wasPushed != null) 'was_pushed': wasPushed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MemoryEntriesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? dayId,
    Value<String>? coupleId,
    Value<String>? authorId,
    Value<EntryKind>? kind,
    Value<Visibility>? visibility,
    Value<String?>? sealedState,
    Value<String?>? bodyKey,
    Value<String?>? revealDate,
    Value<DateTime?>? revealedAt,
    Value<String>? title,
    Value<String?>? titleKey,
    Value<bool>? capsuleVisibleToPartner,
    Value<String>? recurrence,
    Value<bool>? wasPushed,
    Value<int>? rowid,
  }) {
    return MemoryEntriesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      dayId: dayId ?? this.dayId,
      coupleId: coupleId ?? this.coupleId,
      authorId: authorId ?? this.authorId,
      kind: kind ?? this.kind,
      visibility: visibility ?? this.visibility,
      sealedState: sealedState ?? this.sealedState,
      bodyKey: bodyKey ?? this.bodyKey,
      revealDate: revealDate ?? this.revealDate,
      revealedAt: revealedAt ?? this.revealedAt,
      title: title ?? this.title,
      titleKey: titleKey ?? this.titleKey,
      capsuleVisibleToPartner:
          capsuleVisibleToPartner ?? this.capsuleVisibleToPartner,
      recurrence: recurrence ?? this.recurrence,
      wasPushed: wasPushed ?? this.wasPushed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $MemoryEntriesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $MemoryEntriesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $MemoryEntriesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (dayId.present) {
      map['day_id'] = Variable<String>(dayId.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $MemoryEntriesTable.$converterkind.toSql(kind.value),
      );
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(
        $MemoryEntriesTable.$convertervisibility.toSql(visibility.value),
      );
    }
    if (sealedState.present) {
      map['sealed_state'] = Variable<String>(sealedState.value);
    }
    if (bodyKey.present) {
      map['body_key'] = Variable<String>(bodyKey.value);
    }
    if (revealDate.present) {
      map['reveal_date'] = Variable<String>(
        $MemoryEntriesTable.$converterrevealDaten.toSql(revealDate.value),
      );
    }
    if (revealedAt.present) {
      map['revealed_at'] = Variable<int>(
        $MemoryEntriesTable.$converterrevealedAtn.toSql(revealedAt.value),
      );
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleKey.present) {
      map['title_key'] = Variable<String>(titleKey.value);
    }
    if (capsuleVisibleToPartner.present) {
      map['capsule_visible_to_partner'] = Variable<bool>(
        capsuleVisibleToPartner.value,
      );
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(recurrence.value);
    }
    if (wasPushed.present) {
      map['was_pushed'] = Variable<bool>(wasPushed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MemoryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('dayId: $dayId, ')
          ..write('coupleId: $coupleId, ')
          ..write('authorId: $authorId, ')
          ..write('kind: $kind, ')
          ..write('visibility: $visibility, ')
          ..write('sealedState: $sealedState, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('revealDate: $revealDate, ')
          ..write('revealedAt: $revealedAt, ')
          ..write('title: $title, ')
          ..write('titleKey: $titleKey, ')
          ..write('capsuleVisibleToPartner: $capsuleVisibleToPartner, ')
          ..write('recurrence: $recurrence, ')
          ..write('wasPushed: $wasPushed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntryBodiesTable extends EntryBodies
    with TableInfo<$EntryBodiesTable, EntryBodyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryBodiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($EntryBodiesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [entryId, body, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_bodies';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryBodyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId};
  @override
  EntryBodyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryBodyRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      updatedAt: $EntryBodiesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $EntryBodiesTable createAlias(String alias) {
    return $EntryBodiesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
}

class EntryBodyRow extends DataClass implements Insertable<EntryBodyRow> {
  final String entryId;
  final String body;
  final DateTime updatedAt;
  const EntryBodyRow({
    required this.entryId,
    required this.body,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['body'] = Variable<String>(body);
    {
      map['updated_at'] = Variable<int>(
        $EntryBodiesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  EntryBodiesCompanion toCompanion(bool nullToAbsent) {
    return EntryBodiesCompanion(
      entryId: Value(entryId),
      body: Value(body),
      updatedAt: Value(updatedAt),
    );
  }

  factory EntryBodyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryBodyRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      body: serializer.fromJson<String>(json['body']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'body': serializer.toJson<String>(body),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EntryBodyRow copyWith({String? entryId, String? body, DateTime? updatedAt}) =>
      EntryBodyRow(
        entryId: entryId ?? this.entryId,
        body: body ?? this.body,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  EntryBodyRow copyWithCompanion(EntryBodiesCompanion data) {
    return EntryBodyRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      body: data.body.present ? data.body.value : this.body,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryBodyRow(')
          ..write('entryId: $entryId, ')
          ..write('body: $body, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, body, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryBodyRow &&
          other.entryId == this.entryId &&
          other.body == this.body &&
          other.updatedAt == this.updatedAt);
}

class EntryBodiesCompanion extends UpdateCompanion<EntryBodyRow> {
  final Value<String> entryId;
  final Value<String> body;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const EntryBodiesCompanion({
    this.entryId = const Value.absent(),
    this.body = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryBodiesCompanion.insert({
    required String entryId,
    this.body = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       updatedAt = Value(updatedAt);
  static Insertable<EntryBodyRow> custom({
    Expression<String>? entryId,
    Expression<String>? body,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (body != null) 'body': body,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryBodiesCompanion copyWith({
    Value<String>? entryId,
    Value<String>? body,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return EntryBodiesCompanion(
      entryId: entryId ?? this.entryId,
      body: body ?? this.body,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $EntryBodiesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryBodiesCompanion(')
          ..write('entryId: $entryId, ')
          ..write('body: $body, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaAttachmentsTable extends MediaAttachments
    with TableInfo<$MediaAttachmentsTable, MediaAttachmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaAttachmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MediaAttachmentsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MediaAttachmentsTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MediaAttachmentsTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayIdMeta = const VerificationMeta('dayId');
  @override
  late final GeneratedColumn<String> dayId = GeneratedColumn<String>(
    'day_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _storagePathMeta = const VerificationMeta(
    'storagePath',
  );
  @override
  late final GeneratedColumn<String> storagePath = GeneratedColumn<String>(
    'storage_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbPathMeta = const VerificationMeta(
    'thumbPath',
  );
  @override
  late final GeneratedColumn<String> thumbPath = GeneratedColumn<String>(
    'thumb_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteUrlMeta = const VerificationMeta(
    'remoteUrl',
  );
  @override
  late final GeneratedColumn<String> remoteUrl = GeneratedColumn<String>(
    'remote_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localBase64Meta = const VerificationMeta(
    'localBase64',
  );
  @override
  late final GeneratedColumn<String> localBase64 = GeneratedColumn<String>(
    'local_base64',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('photo'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> takenAt =
      GeneratedColumn<int>(
        'taken_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MediaAttachmentsTable.$convertertakenAtn);
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _byteSizeMeta = const VerificationMeta(
    'byteSize',
  );
  @override
  late final GeneratedColumn<int> byteSize = GeneratedColumn<int>(
    'byte_size',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    dayId,
    entryId,
    ownerId,
    storagePath,
    thumbPath,
    remoteUrl,
    localBase64,
    mediaType,
    takenAt,
    width,
    height,
    checksum,
    position,
    description,
    byteSize,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaAttachmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coupleIdMeta);
    }
    if (data.containsKey('day_id')) {
      context.handle(
        _dayIdMeta,
        dayId.isAcceptableOrUnknown(data['day_id']!, _dayIdMeta),
      );
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    }
    if (data.containsKey('storage_path')) {
      context.handle(
        _storagePathMeta,
        storagePath.isAcceptableOrUnknown(
          data['storage_path']!,
          _storagePathMeta,
        ),
      );
    }
    if (data.containsKey('thumb_path')) {
      context.handle(
        _thumbPathMeta,
        thumbPath.isAcceptableOrUnknown(data['thumb_path']!, _thumbPathMeta),
      );
    }
    if (data.containsKey('remote_url')) {
      context.handle(
        _remoteUrlMeta,
        remoteUrl.isAcceptableOrUnknown(data['remote_url']!, _remoteUrlMeta),
      );
    }
    if (data.containsKey('local_base64')) {
      context.handle(
        _localBase64Meta,
        localBase64.isAcceptableOrUnknown(
          data['local_base64']!,
          _localBase64Meta,
        ),
      );
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('byte_size')) {
      context.handle(
        _byteSizeMeta,
        byteSize.isAcceptableOrUnknown(data['byte_size']!, _byteSizeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaAttachmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaAttachmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $MediaAttachmentsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $MediaAttachmentsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $MediaAttachmentsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      )!,
      dayId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_id'],
      ),
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      ),
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      ),
      storagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_path'],
      ),
      thumbPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumb_path'],
      ),
      remoteUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_url'],
      ),
      localBase64: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_base64'],
      ),
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      takenAt: $MediaAttachmentsTable.$convertertakenAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}taken_at'],
        ),
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      byteSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_size'],
      ),
    );
  }

  @override
  $MediaAttachmentsTable createAlias(String alias) {
    return $MediaAttachmentsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<DateTime, int> $convertertakenAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $convertertakenAtn =
      NullAwareTypeConverter.wrap($convertertakenAt);
}

class MediaAttachmentRow extends DataClass
    implements Insertable<MediaAttachmentRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String coupleId;
  final String? dayId;
  final String? entryId;
  final String? ownerId;
  final String? storagePath;
  final String? thumbPath;
  final String? remoteUrl;
  final String? localBase64;
  final String mediaType;
  final DateTime? takenAt;
  final int? width;
  final int? height;
  final String? checksum;
  final int position;
  final String description;
  final int? byteSize;
  const MediaAttachmentRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.coupleId,
    this.dayId,
    this.entryId,
    this.ownerId,
    this.storagePath,
    this.thumbPath,
    this.remoteUrl,
    this.localBase64,
    required this.mediaType,
    this.takenAt,
    this.width,
    this.height,
    this.checksum,
    required this.position,
    required this.description,
    this.byteSize,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $MediaAttachmentsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $MediaAttachmentsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $MediaAttachmentsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['couple_id'] = Variable<String>(coupleId);
    if (!nullToAbsent || dayId != null) {
      map['day_id'] = Variable<String>(dayId);
    }
    if (!nullToAbsent || entryId != null) {
      map['entry_id'] = Variable<String>(entryId);
    }
    if (!nullToAbsent || ownerId != null) {
      map['owner_id'] = Variable<String>(ownerId);
    }
    if (!nullToAbsent || storagePath != null) {
      map['storage_path'] = Variable<String>(storagePath);
    }
    if (!nullToAbsent || thumbPath != null) {
      map['thumb_path'] = Variable<String>(thumbPath);
    }
    if (!nullToAbsent || remoteUrl != null) {
      map['remote_url'] = Variable<String>(remoteUrl);
    }
    if (!nullToAbsent || localBase64 != null) {
      map['local_base64'] = Variable<String>(localBase64);
    }
    map['media_type'] = Variable<String>(mediaType);
    if (!nullToAbsent || takenAt != null) {
      map['taken_at'] = Variable<int>(
        $MediaAttachmentsTable.$convertertakenAtn.toSql(takenAt),
      );
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || checksum != null) {
      map['checksum'] = Variable<String>(checksum);
    }
    map['position'] = Variable<int>(position);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || byteSize != null) {
      map['byte_size'] = Variable<int>(byteSize);
    }
    return map;
  }

  MediaAttachmentsCompanion toCompanion(bool nullToAbsent) {
    return MediaAttachmentsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      coupleId: Value(coupleId),
      dayId: dayId == null && nullToAbsent
          ? const Value.absent()
          : Value(dayId),
      entryId: entryId == null && nullToAbsent
          ? const Value.absent()
          : Value(entryId),
      ownerId: ownerId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerId),
      storagePath: storagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(storagePath),
      thumbPath: thumbPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbPath),
      remoteUrl: remoteUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteUrl),
      localBase64: localBase64 == null && nullToAbsent
          ? const Value.absent()
          : Value(localBase64),
      mediaType: Value(mediaType),
      takenAt: takenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(takenAt),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      checksum: checksum == null && nullToAbsent
          ? const Value.absent()
          : Value(checksum),
      position: Value(position),
      description: Value(description),
      byteSize: byteSize == null && nullToAbsent
          ? const Value.absent()
          : Value(byteSize),
    );
  }

  factory MediaAttachmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaAttachmentRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      coupleId: serializer.fromJson<String>(json['coupleId']),
      dayId: serializer.fromJson<String?>(json['dayId']),
      entryId: serializer.fromJson<String?>(json['entryId']),
      ownerId: serializer.fromJson<String?>(json['ownerId']),
      storagePath: serializer.fromJson<String?>(json['storagePath']),
      thumbPath: serializer.fromJson<String?>(json['thumbPath']),
      remoteUrl: serializer.fromJson<String?>(json['remoteUrl']),
      localBase64: serializer.fromJson<String?>(json['localBase64']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      takenAt: serializer.fromJson<DateTime?>(json['takenAt']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      checksum: serializer.fromJson<String?>(json['checksum']),
      position: serializer.fromJson<int>(json['position']),
      description: serializer.fromJson<String>(json['description']),
      byteSize: serializer.fromJson<int?>(json['byteSize']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'coupleId': serializer.toJson<String>(coupleId),
      'dayId': serializer.toJson<String?>(dayId),
      'entryId': serializer.toJson<String?>(entryId),
      'ownerId': serializer.toJson<String?>(ownerId),
      'storagePath': serializer.toJson<String?>(storagePath),
      'thumbPath': serializer.toJson<String?>(thumbPath),
      'remoteUrl': serializer.toJson<String?>(remoteUrl),
      'localBase64': serializer.toJson<String?>(localBase64),
      'mediaType': serializer.toJson<String>(mediaType),
      'takenAt': serializer.toJson<DateTime?>(takenAt),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'checksum': serializer.toJson<String?>(checksum),
      'position': serializer.toJson<int>(position),
      'description': serializer.toJson<String>(description),
      'byteSize': serializer.toJson<int?>(byteSize),
    };
  }

  MediaAttachmentRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? coupleId,
    Value<String?> dayId = const Value.absent(),
    Value<String?> entryId = const Value.absent(),
    Value<String?> ownerId = const Value.absent(),
    Value<String?> storagePath = const Value.absent(),
    Value<String?> thumbPath = const Value.absent(),
    Value<String?> remoteUrl = const Value.absent(),
    Value<String?> localBase64 = const Value.absent(),
    String? mediaType,
    Value<DateTime?> takenAt = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<String?> checksum = const Value.absent(),
    int? position,
    String? description,
    Value<int?> byteSize = const Value.absent(),
  }) => MediaAttachmentRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    coupleId: coupleId ?? this.coupleId,
    dayId: dayId.present ? dayId.value : this.dayId,
    entryId: entryId.present ? entryId.value : this.entryId,
    ownerId: ownerId.present ? ownerId.value : this.ownerId,
    storagePath: storagePath.present ? storagePath.value : this.storagePath,
    thumbPath: thumbPath.present ? thumbPath.value : this.thumbPath,
    remoteUrl: remoteUrl.present ? remoteUrl.value : this.remoteUrl,
    localBase64: localBase64.present ? localBase64.value : this.localBase64,
    mediaType: mediaType ?? this.mediaType,
    takenAt: takenAt.present ? takenAt.value : this.takenAt,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    checksum: checksum.present ? checksum.value : this.checksum,
    position: position ?? this.position,
    description: description ?? this.description,
    byteSize: byteSize.present ? byteSize.value : this.byteSize,
  );
  MediaAttachmentRow copyWithCompanion(MediaAttachmentsCompanion data) {
    return MediaAttachmentRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
      dayId: data.dayId.present ? data.dayId.value : this.dayId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      storagePath: data.storagePath.present
          ? data.storagePath.value
          : this.storagePath,
      thumbPath: data.thumbPath.present ? data.thumbPath.value : this.thumbPath,
      remoteUrl: data.remoteUrl.present ? data.remoteUrl.value : this.remoteUrl,
      localBase64: data.localBase64.present
          ? data.localBase64.value
          : this.localBase64,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      position: data.position.present ? data.position.value : this.position,
      description: data.description.present
          ? data.description.value
          : this.description,
      byteSize: data.byteSize.present ? data.byteSize.value : this.byteSize,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaAttachmentRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('dayId: $dayId, ')
          ..write('entryId: $entryId, ')
          ..write('ownerId: $ownerId, ')
          ..write('storagePath: $storagePath, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('remoteUrl: $remoteUrl, ')
          ..write('localBase64: $localBase64, ')
          ..write('mediaType: $mediaType, ')
          ..write('takenAt: $takenAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('checksum: $checksum, ')
          ..write('position: $position, ')
          ..write('description: $description, ')
          ..write('byteSize: $byteSize')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    dayId,
    entryId,
    ownerId,
    storagePath,
    thumbPath,
    remoteUrl,
    localBase64,
    mediaType,
    takenAt,
    width,
    height,
    checksum,
    position,
    description,
    byteSize,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaAttachmentRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.coupleId == this.coupleId &&
          other.dayId == this.dayId &&
          other.entryId == this.entryId &&
          other.ownerId == this.ownerId &&
          other.storagePath == this.storagePath &&
          other.thumbPath == this.thumbPath &&
          other.remoteUrl == this.remoteUrl &&
          other.localBase64 == this.localBase64 &&
          other.mediaType == this.mediaType &&
          other.takenAt == this.takenAt &&
          other.width == this.width &&
          other.height == this.height &&
          other.checksum == this.checksum &&
          other.position == this.position &&
          other.description == this.description &&
          other.byteSize == this.byteSize);
}

class MediaAttachmentsCompanion extends UpdateCompanion<MediaAttachmentRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> coupleId;
  final Value<String?> dayId;
  final Value<String?> entryId;
  final Value<String?> ownerId;
  final Value<String?> storagePath;
  final Value<String?> thumbPath;
  final Value<String?> remoteUrl;
  final Value<String?> localBase64;
  final Value<String> mediaType;
  final Value<DateTime?> takenAt;
  final Value<int?> width;
  final Value<int?> height;
  final Value<String?> checksum;
  final Value<int> position;
  final Value<String> description;
  final Value<int?> byteSize;
  final Value<int> rowid;
  const MediaAttachmentsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.dayId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.thumbPath = const Value.absent(),
    this.remoteUrl = const Value.absent(),
    this.localBase64 = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.checksum = const Value.absent(),
    this.position = const Value.absent(),
    this.description = const Value.absent(),
    this.byteSize = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaAttachmentsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String coupleId,
    this.dayId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.thumbPath = const Value.absent(),
    this.remoteUrl = const Value.absent(),
    this.localBase64 = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.checksum = const Value.absent(),
    this.position = const Value.absent(),
    this.description = const Value.absent(),
    this.byteSize = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       coupleId = Value(coupleId);
  static Insertable<MediaAttachmentRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? coupleId,
    Expression<String>? dayId,
    Expression<String>? entryId,
    Expression<String>? ownerId,
    Expression<String>? storagePath,
    Expression<String>? thumbPath,
    Expression<String>? remoteUrl,
    Expression<String>? localBase64,
    Expression<String>? mediaType,
    Expression<int>? takenAt,
    Expression<int>? width,
    Expression<int>? height,
    Expression<String>? checksum,
    Expression<int>? position,
    Expression<String>? description,
    Expression<int>? byteSize,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (coupleId != null) 'couple_id': coupleId,
      if (dayId != null) 'day_id': dayId,
      if (entryId != null) 'entry_id': entryId,
      if (ownerId != null) 'owner_id': ownerId,
      if (storagePath != null) 'storage_path': storagePath,
      if (thumbPath != null) 'thumb_path': thumbPath,
      if (remoteUrl != null) 'remote_url': remoteUrl,
      if (localBase64 != null) 'local_base64': localBase64,
      if (mediaType != null) 'media_type': mediaType,
      if (takenAt != null) 'taken_at': takenAt,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (checksum != null) 'checksum': checksum,
      if (position != null) 'position': position,
      if (description != null) 'description': description,
      if (byteSize != null) 'byte_size': byteSize,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaAttachmentsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? coupleId,
    Value<String?>? dayId,
    Value<String?>? entryId,
    Value<String?>? ownerId,
    Value<String?>? storagePath,
    Value<String?>? thumbPath,
    Value<String?>? remoteUrl,
    Value<String?>? localBase64,
    Value<String>? mediaType,
    Value<DateTime?>? takenAt,
    Value<int?>? width,
    Value<int?>? height,
    Value<String?>? checksum,
    Value<int>? position,
    Value<String>? description,
    Value<int?>? byteSize,
    Value<int>? rowid,
  }) {
    return MediaAttachmentsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      coupleId: coupleId ?? this.coupleId,
      dayId: dayId ?? this.dayId,
      entryId: entryId ?? this.entryId,
      ownerId: ownerId ?? this.ownerId,
      storagePath: storagePath ?? this.storagePath,
      thumbPath: thumbPath ?? this.thumbPath,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      localBase64: localBase64 ?? this.localBase64,
      mediaType: mediaType ?? this.mediaType,
      takenAt: takenAt ?? this.takenAt,
      width: width ?? this.width,
      height: height ?? this.height,
      checksum: checksum ?? this.checksum,
      position: position ?? this.position,
      description: description ?? this.description,
      byteSize: byteSize ?? this.byteSize,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $MediaAttachmentsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $MediaAttachmentsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $MediaAttachmentsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (dayId.present) {
      map['day_id'] = Variable<String>(dayId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (storagePath.present) {
      map['storage_path'] = Variable<String>(storagePath.value);
    }
    if (thumbPath.present) {
      map['thumb_path'] = Variable<String>(thumbPath.value);
    }
    if (remoteUrl.present) {
      map['remote_url'] = Variable<String>(remoteUrl.value);
    }
    if (localBase64.present) {
      map['local_base64'] = Variable<String>(localBase64.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<int>(
        $MediaAttachmentsTable.$convertertakenAtn.toSql(takenAt.value),
      );
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (byteSize.present) {
      map['byte_size'] = Variable<int>(byteSize.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaAttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('dayId: $dayId, ')
          ..write('entryId: $entryId, ')
          ..write('ownerId: $ownerId, ')
          ..write('storagePath: $storagePath, ')
          ..write('thumbPath: $thumbPath, ')
          ..write('remoteUrl: $remoteUrl, ')
          ..write('localBase64: $localBase64, ')
          ..write('mediaType: $mediaType, ')
          ..write('takenAt: $takenAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('checksum: $checksum, ')
          ..write('position: $position, ')
          ..write('description: $description, ')
          ..write('byteSize: $byteSize, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaBlobsTable extends MediaBlobs
    with TableInfo<$MediaBlobsTable, MediaBlobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaBlobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _variantMeta = const VerificationMeta(
    'variant',
  );
  @override
  late final GeneratedColumn<String> variant = GeneratedColumn<String>(
    'variant',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _byteSizeMeta = const VerificationMeta(
    'byteSize',
  );
  @override
  late final GeneratedColumn<int> byteSize = GeneratedColumn<int>(
    'byte_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastUsedAt =
      GeneratedColumn<int>(
        'last_used_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MediaBlobsTable.$converterlastUsedAt);
  @override
  List<GeneratedColumn> get $columns => [
    mediaId,
    variant,
    bytes,
    byteSize,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_blobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaBlobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('variant')) {
      context.handle(
        _variantMeta,
        variant.isAcceptableOrUnknown(data['variant']!, _variantMeta),
      );
    } else if (isInserting) {
      context.missing(_variantMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('byte_size')) {
      context.handle(
        _byteSizeMeta,
        byteSize.isAcceptableOrUnknown(data['byte_size']!, _byteSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_byteSizeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {mediaId, variant};
  @override
  MediaBlobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaBlobRow(
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      variant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
      byteSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_size'],
      )!,
      lastUsedAt: $MediaBlobsTable.$converterlastUsedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_used_at'],
        )!,
      ),
    );
  }

  @override
  $MediaBlobsTable createAlias(String alias) {
    return $MediaBlobsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterlastUsedAt =
      const UtcDateTimeConverter();
}

class MediaBlobRow extends DataClass implements Insertable<MediaBlobRow> {
  final String mediaId;
  final String variant;
  final Uint8List bytes;
  final int byteSize;
  final DateTime lastUsedAt;
  const MediaBlobRow({
    required this.mediaId,
    required this.variant,
    required this.bytes,
    required this.byteSize,
    required this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['media_id'] = Variable<String>(mediaId);
    map['variant'] = Variable<String>(variant);
    map['bytes'] = Variable<Uint8List>(bytes);
    map['byte_size'] = Variable<int>(byteSize);
    {
      map['last_used_at'] = Variable<int>(
        $MediaBlobsTable.$converterlastUsedAt.toSql(lastUsedAt),
      );
    }
    return map;
  }

  MediaBlobsCompanion toCompanion(bool nullToAbsent) {
    return MediaBlobsCompanion(
      mediaId: Value(mediaId),
      variant: Value(variant),
      bytes: Value(bytes),
      byteSize: Value(byteSize),
      lastUsedAt: Value(lastUsedAt),
    );
  }

  factory MediaBlobRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaBlobRow(
      mediaId: serializer.fromJson<String>(json['mediaId']),
      variant: serializer.fromJson<String>(json['variant']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      byteSize: serializer.fromJson<int>(json['byteSize']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'mediaId': serializer.toJson<String>(mediaId),
      'variant': serializer.toJson<String>(variant),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'byteSize': serializer.toJson<int>(byteSize),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
    };
  }

  MediaBlobRow copyWith({
    String? mediaId,
    String? variant,
    Uint8List? bytes,
    int? byteSize,
    DateTime? lastUsedAt,
  }) => MediaBlobRow(
    mediaId: mediaId ?? this.mediaId,
    variant: variant ?? this.variant,
    bytes: bytes ?? this.bytes,
    byteSize: byteSize ?? this.byteSize,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
  MediaBlobRow copyWithCompanion(MediaBlobsCompanion data) {
    return MediaBlobRow(
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      variant: data.variant.present ? data.variant.value : this.variant,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      byteSize: data.byteSize.present ? data.byteSize.value : this.byteSize,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaBlobRow(')
          ..write('mediaId: $mediaId, ')
          ..write('variant: $variant, ')
          ..write('bytes: $bytes, ')
          ..write('byteSize: $byteSize, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    mediaId,
    variant,
    $driftBlobEquality.hash(bytes),
    byteSize,
    lastUsedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaBlobRow &&
          other.mediaId == this.mediaId &&
          other.variant == this.variant &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.byteSize == this.byteSize &&
          other.lastUsedAt == this.lastUsedAt);
}

class MediaBlobsCompanion extends UpdateCompanion<MediaBlobRow> {
  final Value<String> mediaId;
  final Value<String> variant;
  final Value<Uint8List> bytes;
  final Value<int> byteSize;
  final Value<DateTime> lastUsedAt;
  final Value<int> rowid;
  const MediaBlobsCompanion({
    this.mediaId = const Value.absent(),
    this.variant = const Value.absent(),
    this.bytes = const Value.absent(),
    this.byteSize = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaBlobsCompanion.insert({
    required String mediaId,
    required String variant,
    required Uint8List bytes,
    required int byteSize,
    required DateTime lastUsedAt,
    this.rowid = const Value.absent(),
  }) : mediaId = Value(mediaId),
       variant = Value(variant),
       bytes = Value(bytes),
       byteSize = Value(byteSize),
       lastUsedAt = Value(lastUsedAt);
  static Insertable<MediaBlobRow> custom({
    Expression<String>? mediaId,
    Expression<String>? variant,
    Expression<Uint8List>? bytes,
    Expression<int>? byteSize,
    Expression<int>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (mediaId != null) 'media_id': mediaId,
      if (variant != null) 'variant': variant,
      if (bytes != null) 'bytes': bytes,
      if (byteSize != null) 'byte_size': byteSize,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaBlobsCompanion copyWith({
    Value<String>? mediaId,
    Value<String>? variant,
    Value<Uint8List>? bytes,
    Value<int>? byteSize,
    Value<DateTime>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return MediaBlobsCompanion(
      mediaId: mediaId ?? this.mediaId,
      variant: variant ?? this.variant,
      bytes: bytes ?? this.bytes,
      byteSize: byteSize ?? this.byteSize,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (variant.present) {
      map['variant'] = Variable<String>(variant.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (byteSize.present) {
      map['byte_size'] = Variable<int>(byteSize.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<int>(
        $MediaBlobsTable.$converterlastUsedAt.toSql(lastUsedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaBlobsCompanion(')
          ..write('mediaId: $mediaId, ')
          ..write('variant: $variant, ')
          ..write('bytes: $bytes, ')
          ..write('byteSize: $byteSize, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MilestonesTable extends Milestones
    with TableInfo<$MilestonesTable, MilestoneRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MilestonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MilestonesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MilestonesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MilestonesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<String, String> localDate =
      GeneratedColumn<String>(
        'local_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<String>($MilestonesTable.$converterlocalDate);
  static const VerificationMeta _recurrenceMeta = const VerificationMeta(
    'recurrence',
  );
  @override
  late final GeneratedColumn<String> recurrence = GeneratedColumn<String>(
    'recurrence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    title,
    localDate,
    recurrence,
    icon,
    color,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'milestones';
  @override
  VerificationContext validateIntegrity(
    Insertable<MilestoneRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coupleIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('recurrence')) {
      context.handle(
        _recurrenceMeta,
        recurrence.isAcceptableOrUnknown(data['recurrence']!, _recurrenceMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MilestoneRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MilestoneRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $MilestonesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $MilestonesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $MilestonesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      localDate: $MilestonesTable.$converterlocalDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}local_date'],
        )!,
      ),
      recurrence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
    );
  }

  @override
  $MilestonesTable createAlias(String alias) {
    return $MilestonesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<String, String> $converterlocalDate =
      const DateOnlyTextConverter();
}

class MilestoneRow extends DataClass implements Insertable<MilestoneRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String coupleId;
  final String title;
  final String localDate;
  final String recurrence;
  final String? icon;
  final String? color;
  const MilestoneRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.coupleId,
    required this.title,
    required this.localDate,
    required this.recurrence,
    this.icon,
    this.color,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $MilestonesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $MilestonesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $MilestonesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['couple_id'] = Variable<String>(coupleId);
    map['title'] = Variable<String>(title);
    {
      map['local_date'] = Variable<String>(
        $MilestonesTable.$converterlocalDate.toSql(localDate),
      );
    }
    map['recurrence'] = Variable<String>(recurrence);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    return map;
  }

  MilestonesCompanion toCompanion(bool nullToAbsent) {
    return MilestonesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      coupleId: Value(coupleId),
      title: Value(title),
      localDate: Value(localDate),
      recurrence: Value(recurrence),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
    );
  }

  factory MilestoneRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MilestoneRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      coupleId: serializer.fromJson<String>(json['coupleId']),
      title: serializer.fromJson<String>(json['title']),
      localDate: serializer.fromJson<String>(json['localDate']),
      recurrence: serializer.fromJson<String>(json['recurrence']),
      icon: serializer.fromJson<String?>(json['icon']),
      color: serializer.fromJson<String?>(json['color']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'coupleId': serializer.toJson<String>(coupleId),
      'title': serializer.toJson<String>(title),
      'localDate': serializer.toJson<String>(localDate),
      'recurrence': serializer.toJson<String>(recurrence),
      'icon': serializer.toJson<String?>(icon),
      'color': serializer.toJson<String?>(color),
    };
  }

  MilestoneRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? coupleId,
    String? title,
    String? localDate,
    String? recurrence,
    Value<String?> icon = const Value.absent(),
    Value<String?> color = const Value.absent(),
  }) => MilestoneRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    coupleId: coupleId ?? this.coupleId,
    title: title ?? this.title,
    localDate: localDate ?? this.localDate,
    recurrence: recurrence ?? this.recurrence,
    icon: icon.present ? icon.value : this.icon,
    color: color.present ? color.value : this.color,
  );
  MilestoneRow copyWithCompanion(MilestonesCompanion data) {
    return MilestoneRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
      title: data.title.present ? data.title.value : this.title,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      recurrence: data.recurrence.present
          ? data.recurrence.value
          : this.recurrence,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MilestoneRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('title: $title, ')
          ..write('localDate: $localDate, ')
          ..write('recurrence: $recurrence, ')
          ..write('icon: $icon, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    coupleId,
    title,
    localDate,
    recurrence,
    icon,
    color,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MilestoneRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.coupleId == this.coupleId &&
          other.title == this.title &&
          other.localDate == this.localDate &&
          other.recurrence == this.recurrence &&
          other.icon == this.icon &&
          other.color == this.color);
}

class MilestonesCompanion extends UpdateCompanion<MilestoneRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> coupleId;
  final Value<String> title;
  final Value<String> localDate;
  final Value<String> recurrence;
  final Value<String?> icon;
  final Value<String?> color;
  final Value<int> rowid;
  const MilestonesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.title = const Value.absent(),
    this.localDate = const Value.absent(),
    this.recurrence = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MilestonesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String coupleId,
    required String title,
    required String localDate,
    this.recurrence = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       coupleId = Value(coupleId),
       title = Value(title),
       localDate = Value(localDate);
  static Insertable<MilestoneRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? coupleId,
    Expression<String>? title,
    Expression<String>? localDate,
    Expression<String>? recurrence,
    Expression<String>? icon,
    Expression<String>? color,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (coupleId != null) 'couple_id': coupleId,
      if (title != null) 'title': title,
      if (localDate != null) 'local_date': localDate,
      if (recurrence != null) 'recurrence': recurrence,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MilestonesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? coupleId,
    Value<String>? title,
    Value<String>? localDate,
    Value<String>? recurrence,
    Value<String?>? icon,
    Value<String?>? color,
    Value<int>? rowid,
  }) {
    return MilestonesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      coupleId: coupleId ?? this.coupleId,
      title: title ?? this.title,
      localDate: localDate ?? this.localDate,
      recurrence: recurrence ?? this.recurrence,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $MilestonesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $MilestonesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $MilestonesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(
        $MilestonesTable.$converterlocalDate.toSql(localDate.value),
      );
    }
    if (recurrence.present) {
      map['recurrence'] = Variable<String>(recurrence.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MilestonesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('coupleId: $coupleId, ')
          ..write('title: $title, ')
          ..write('localDate: $localDate, ')
          ..write('recurrence: $recurrence, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PerspectivesTable extends Perspectives
    with TableInfo<$PerspectivesTable, PerspectiveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PerspectivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PerspectivesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PerspectivesTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PerspectivesTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _dayIdMeta = const VerificationMeta('dayId');
  @override
  late final GeneratedColumn<String> dayId = GeneratedColumn<String>(
    'day_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bodyKeyMeta = const VerificationMeta(
    'bodyKey',
  );
  @override
  late final GeneratedColumn<String> bodyKey = GeneratedColumn<String>(
    'body_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readyMeta = const VerificationMeta('ready');
  @override
  late final GeneratedColumn<bool> ready = GeneratedColumn<bool>(
    'ready',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ready" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revealedEarlyMeta = const VerificationMeta(
    'revealedEarly',
  );
  @override
  late final GeneratedColumn<bool> revealedEarly = GeneratedColumn<bool>(
    'revealed_early',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("revealed_early" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    dayId,
    coupleId,
    authorId,
    body,
    bodyKey,
    ready,
    revealedEarly,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'perspectives';
  @override
  VerificationContext validateIntegrity(
    Insertable<PerspectiveRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('day_id')) {
      context.handle(
        _dayIdMeta,
        dayId.isAcceptableOrUnknown(data['day_id']!, _dayIdMeta),
      );
    } else if (isInserting) {
      context.missing(_dayIdMeta);
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coupleIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('body_key')) {
      context.handle(
        _bodyKeyMeta,
        bodyKey.isAcceptableOrUnknown(data['body_key']!, _bodyKeyMeta),
      );
    }
    if (data.containsKey('ready')) {
      context.handle(
        _readyMeta,
        ready.isAcceptableOrUnknown(data['ready']!, _readyMeta),
      );
    }
    if (data.containsKey('revealed_early')) {
      context.handle(
        _revealedEarlyMeta,
        revealedEarly.isAcceptableOrUnknown(
          data['revealed_early']!,
          _revealedEarlyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {dayId, authorId},
  ];
  @override
  PerspectiveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PerspectiveRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $PerspectivesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $PerspectivesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $PerspectivesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      dayId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_id'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      bodyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_key'],
      ),
      ready: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ready'],
      )!,
      revealedEarly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}revealed_early'],
      )!,
    );
  }

  @override
  $PerspectivesTable createAlias(String alias) {
    return $PerspectivesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class PerspectiveRow extends DataClass implements Insertable<PerspectiveRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String dayId;
  final String coupleId;
  final String authorId;
  final String body;
  final String? bodyKey;
  final bool ready;
  final bool revealedEarly;
  const PerspectiveRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.dayId,
    required this.coupleId,
    required this.authorId,
    required this.body,
    this.bodyKey,
    required this.ready,
    required this.revealedEarly,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $PerspectivesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $PerspectivesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PerspectivesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['day_id'] = Variable<String>(dayId);
    map['couple_id'] = Variable<String>(coupleId);
    map['author_id'] = Variable<String>(authorId);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || bodyKey != null) {
      map['body_key'] = Variable<String>(bodyKey);
    }
    map['ready'] = Variable<bool>(ready);
    map['revealed_early'] = Variable<bool>(revealedEarly);
    return map;
  }

  PerspectivesCompanion toCompanion(bool nullToAbsent) {
    return PerspectivesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      dayId: Value(dayId),
      coupleId: Value(coupleId),
      authorId: Value(authorId),
      body: Value(body),
      bodyKey: bodyKey == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyKey),
      ready: Value(ready),
      revealedEarly: Value(revealedEarly),
    );
  }

  factory PerspectiveRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PerspectiveRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      dayId: serializer.fromJson<String>(json['dayId']),
      coupleId: serializer.fromJson<String>(json['coupleId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      body: serializer.fromJson<String>(json['body']),
      bodyKey: serializer.fromJson<String?>(json['bodyKey']),
      ready: serializer.fromJson<bool>(json['ready']),
      revealedEarly: serializer.fromJson<bool>(json['revealedEarly']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'dayId': serializer.toJson<String>(dayId),
      'coupleId': serializer.toJson<String>(coupleId),
      'authorId': serializer.toJson<String>(authorId),
      'body': serializer.toJson<String>(body),
      'bodyKey': serializer.toJson<String?>(bodyKey),
      'ready': serializer.toJson<bool>(ready),
      'revealedEarly': serializer.toJson<bool>(revealedEarly),
    };
  }

  PerspectiveRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? dayId,
    String? coupleId,
    String? authorId,
    String? body,
    Value<String?> bodyKey = const Value.absent(),
    bool? ready,
    bool? revealedEarly,
  }) => PerspectiveRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    dayId: dayId ?? this.dayId,
    coupleId: coupleId ?? this.coupleId,
    authorId: authorId ?? this.authorId,
    body: body ?? this.body,
    bodyKey: bodyKey.present ? bodyKey.value : this.bodyKey,
    ready: ready ?? this.ready,
    revealedEarly: revealedEarly ?? this.revealedEarly,
  );
  PerspectiveRow copyWithCompanion(PerspectivesCompanion data) {
    return PerspectiveRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      dayId: data.dayId.present ? data.dayId.value : this.dayId,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      body: data.body.present ? data.body.value : this.body,
      bodyKey: data.bodyKey.present ? data.bodyKey.value : this.bodyKey,
      ready: data.ready.present ? data.ready.value : this.ready,
      revealedEarly: data.revealedEarly.present
          ? data.revealedEarly.value
          : this.revealedEarly,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PerspectiveRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('dayId: $dayId, ')
          ..write('coupleId: $coupleId, ')
          ..write('authorId: $authorId, ')
          ..write('body: $body, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('ready: $ready, ')
          ..write('revealedEarly: $revealedEarly')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    dayId,
    coupleId,
    authorId,
    body,
    bodyKey,
    ready,
    revealedEarly,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PerspectiveRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.dayId == this.dayId &&
          other.coupleId == this.coupleId &&
          other.authorId == this.authorId &&
          other.body == this.body &&
          other.bodyKey == this.bodyKey &&
          other.ready == this.ready &&
          other.revealedEarly == this.revealedEarly);
}

class PerspectivesCompanion extends UpdateCompanion<PerspectiveRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> dayId;
  final Value<String> coupleId;
  final Value<String> authorId;
  final Value<String> body;
  final Value<String?> bodyKey;
  final Value<bool> ready;
  final Value<bool> revealedEarly;
  final Value<int> rowid;
  const PerspectivesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.dayId = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.body = const Value.absent(),
    this.bodyKey = const Value.absent(),
    this.ready = const Value.absent(),
    this.revealedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PerspectivesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String dayId,
    required String coupleId,
    required String authorId,
    this.body = const Value.absent(),
    this.bodyKey = const Value.absent(),
    this.ready = const Value.absent(),
    this.revealedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       dayId = Value(dayId),
       coupleId = Value(coupleId),
       authorId = Value(authorId);
  static Insertable<PerspectiveRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? dayId,
    Expression<String>? coupleId,
    Expression<String>? authorId,
    Expression<String>? body,
    Expression<String>? bodyKey,
    Expression<bool>? ready,
    Expression<bool>? revealedEarly,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (dayId != null) 'day_id': dayId,
      if (coupleId != null) 'couple_id': coupleId,
      if (authorId != null) 'author_id': authorId,
      if (body != null) 'body': body,
      if (bodyKey != null) 'body_key': bodyKey,
      if (ready != null) 'ready': ready,
      if (revealedEarly != null) 'revealed_early': revealedEarly,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PerspectivesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? dayId,
    Value<String>? coupleId,
    Value<String>? authorId,
    Value<String>? body,
    Value<String?>? bodyKey,
    Value<bool>? ready,
    Value<bool>? revealedEarly,
    Value<int>? rowid,
  }) {
    return PerspectivesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      dayId: dayId ?? this.dayId,
      coupleId: coupleId ?? this.coupleId,
      authorId: authorId ?? this.authorId,
      body: body ?? this.body,
      bodyKey: bodyKey ?? this.bodyKey,
      ready: ready ?? this.ready,
      revealedEarly: revealedEarly ?? this.revealedEarly,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PerspectivesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PerspectivesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PerspectivesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (dayId.present) {
      map['day_id'] = Variable<String>(dayId.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (bodyKey.present) {
      map['body_key'] = Variable<String>(bodyKey.value);
    }
    if (ready.present) {
      map['ready'] = Variable<bool>(ready.value);
    }
    if (revealedEarly.present) {
      map['revealed_early'] = Variable<bool>(revealedEarly.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PerspectivesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('dayId: $dayId, ')
          ..write('coupleId: $coupleId, ')
          ..write('authorId: $authorId, ')
          ..write('body: $body, ')
          ..write('bodyKey: $bodyKey, ')
          ..write('ready: $ready, ')
          ..write('revealedEarly: $revealedEarly, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOperationsTable extends SyncOperations
    with TableInfo<$SyncOperationsTable, SyncOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SyncOperationsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SyncOperationsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> nextAttemptAt =
      GeneratedColumn<int>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SyncOperationsTable.$converternextAttemptAtn);
  static const VerificationMeta _failureMeta = const VerificationMeta(
    'failure',
  );
  @override
  late final GeneratedColumn<String> failure = GeneratedColumn<String>(
    'failure',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entityType,
    entityId,
    operation,
    payload,
    attemptCount,
    createdAt,
    updatedAt,
    nextAttemptAt,
    failure,
    accountId,
    coupleId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('failure')) {
      context.handle(
        _failureMeta,
        failure.isAcceptableOrUnknown(data['failure']!, _failureMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOperationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      ),
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      createdAt: $SyncOperationsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SyncOperationsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      nextAttemptAt: $SyncOperationsTable.$converternextAttemptAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}next_attempt_at'],
        ),
      ),
      failure: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      ),
    );
  }

  @override
  $SyncOperationsTable createAlias(String alias) {
    return $SyncOperationsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converternextAttemptAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converternextAttemptAtn =
      NullAwareTypeConverter.wrap($converternextAttemptAt);
}

class SyncOperationRow extends DataClass
    implements Insertable<SyncOperationRow> {
  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final String? payload;
  final int attemptCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? nextAttemptAt;
  final String? failure;
  final String? accountId;
  final String? coupleId;
  const SyncOperationRow({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    this.payload,
    required this.attemptCount,
    required this.createdAt,
    required this.updatedAt,
    this.nextAttemptAt,
    this.failure,
    this.accountId,
    this.coupleId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    if (!nullToAbsent || payload != null) {
      map['payload'] = Variable<String>(payload);
    }
    map['attempt_count'] = Variable<int>(attemptCount);
    {
      map['created_at'] = Variable<int>(
        $SyncOperationsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SyncOperationsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<int>(
        $SyncOperationsTable.$converternextAttemptAtn.toSql(nextAttemptAt),
      );
    }
    if (!nullToAbsent || failure != null) {
      map['failure'] = Variable<String>(failure);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || coupleId != null) {
      map['couple_id'] = Variable<String>(coupleId);
    }
    return map;
  }

  SyncOperationsCompanion toCompanion(bool nullToAbsent) {
    return SyncOperationsCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      operation: Value(operation),
      payload: payload == null && nullToAbsent
          ? const Value.absent()
          : Value(payload),
      attemptCount: Value(attemptCount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      failure: failure == null && nullToAbsent
          ? const Value.absent()
          : Value(failure),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      coupleId: coupleId == null && nullToAbsent
          ? const Value.absent()
          : Value(coupleId),
    );
  }

  factory SyncOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOperationRow(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      payload: serializer.fromJson<String?>(json['payload']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
      failure: serializer.fromJson<String?>(json['failure']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      coupleId: serializer.fromJson<String?>(json['coupleId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'payload': serializer.toJson<String?>(payload),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
      'failure': serializer.toJson<String?>(failure),
      'accountId': serializer.toJson<String?>(accountId),
      'coupleId': serializer.toJson<String?>(coupleId),
    };
  }

  SyncOperationRow copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? operation,
    Value<String?> payload = const Value.absent(),
    int? attemptCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> nextAttemptAt = const Value.absent(),
    Value<String?> failure = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    Value<String?> coupleId = const Value.absent(),
  }) => SyncOperationRow(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    operation: operation ?? this.operation,
    payload: payload.present ? payload.value : this.payload,
    attemptCount: attemptCount ?? this.attemptCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    failure: failure.present ? failure.value : this.failure,
    accountId: accountId.present ? accountId.value : this.accountId,
    coupleId: coupleId.present ? coupleId.value : this.coupleId,
  );
  SyncOperationRow copyWithCompanion(SyncOperationsCompanion data) {
    return SyncOperationRow(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      payload: data.payload.present ? data.payload.value : this.payload,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      failure: data.failure.present ? data.failure.value : this.failure,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOperationRow(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payload: $payload, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('failure: $failure, ')
          ..write('accountId: $accountId, ')
          ..write('coupleId: $coupleId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entityType,
    entityId,
    operation,
    payload,
    attemptCount,
    createdAt,
    updatedAt,
    nextAttemptAt,
    failure,
    accountId,
    coupleId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOperationRow &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.payload == this.payload &&
          other.attemptCount == this.attemptCount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.failure == this.failure &&
          other.accountId == this.accountId &&
          other.coupleId == this.coupleId);
}

class SyncOperationsCompanion extends UpdateCompanion<SyncOperationRow> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<String?> payload;
  final Value<int> attemptCount;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> nextAttemptAt;
  final Value<String?> failure;
  final Value<String?> accountId;
  final Value<String?> coupleId;
  final Value<int> rowid;
  const SyncOperationsCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.payload = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.failure = const Value.absent(),
    this.accountId = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOperationsCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String operation,
    this.payload = const Value.absent(),
    this.attemptCount = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.nextAttemptAt = const Value.absent(),
    this.failure = const Value.absent(),
    this.accountId = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entityType = Value(entityType),
       entityId = Value(entityId),
       operation = Value(operation),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SyncOperationRow> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<String>? payload,
    Expression<int>? attemptCount,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? nextAttemptAt,
    Expression<String>? failure,
    Expression<String>? accountId,
    Expression<String>? coupleId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (payload != null) 'payload': payload,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (failure != null) 'failure': failure,
      if (accountId != null) 'account_id': accountId,
      if (coupleId != null) 'couple_id': coupleId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOperationsCompanion copyWith({
    Value<String>? id,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? operation,
    Value<String?>? payload,
    Value<int>? attemptCount,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? failure,
    Value<String?>? accountId,
    Value<String?>? coupleId,
    Value<int>? rowid,
  }) {
    return SyncOperationsCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      attemptCount: attemptCount ?? this.attemptCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      failure: failure ?? this.failure,
      accountId: accountId ?? this.accountId,
      coupleId: coupleId ?? this.coupleId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SyncOperationsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SyncOperationsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(
        $SyncOperationsTable.$converternextAttemptAtn.toSql(
          nextAttemptAt.value,
        ),
      );
    }
    if (failure.present) {
      map['failure'] = Variable<String>(failure.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOperationsCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('payload: $payload, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('failure: $failure, ')
          ..write('accountId: $accountId, ')
          ..write('coupleId: $coupleId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSettingsTable extends LocalSettings
    with TableInfo<$LocalSettingsTable, LocalSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _themeModeMeta = const VerificationMeta(
    'themeMode',
  );
  @override
  late final GeneratedColumn<String> themeMode = GeneratedColumn<String>(
    'theme_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('light'),
  );
  static const VerificationMeta _discreetMeta = const VerificationMeta(
    'discreet',
  );
  @override
  late final GeneratedColumn<bool> discreet = GeneratedColumn<bool>(
    'discreet',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("discreet" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _welcomeSeenMeta = const VerificationMeta(
    'welcomeSeen',
  );
  @override
  late final GeneratedColumn<bool> welcomeSeen = GeneratedColumn<bool>(
    'welcome_seen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("welcome_seen" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _viewYearMeta = const VerificationMeta(
    'viewYear',
  );
  @override
  late final GeneratedColumn<int> viewYear = GeneratedColumn<int>(
    'view_year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _viewMonthMeta = const VerificationMeta(
    'viewMonth',
  );
  @override
  late final GeneratedColumn<int> viewMonth = GeneratedColumn<int>(
    'view_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedDayMeta = const VerificationMeta(
    'selectedDay',
  );
  @override
  late final GeneratedColumn<int> selectedDay = GeneratedColumn<int>(
    'selected_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notificationSettingsMeta =
      const VerificationMeta('notificationSettings');
  @override
  late final GeneratedColumn<String> notificationSettings =
      GeneratedColumn<String>(
        'notification_settings',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _notificationTimezoneMeta =
      const VerificationMeta('notificationTimezone');
  @override
  late final GeneratedColumn<String> notificationTimezone =
      GeneratedColumn<String>(
        'notification_timezone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _wifiOnlyUploadsMeta = const VerificationMeta(
    'wifiOnlyUploads',
  );
  @override
  late final GeneratedColumn<bool> wifiOnlyUploads = GeneratedColumn<bool>(
    'wifi_only_uploads',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wifi_only_uploads" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LocalSettingsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    locale,
    themeMode,
    discreet,
    welcomeSeen,
    viewYear,
    viewMonth,
    selectedDay,
    notificationSettings,
    notificationTimezone,
    wifiOnlyUploads,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    }
    if (data.containsKey('theme_mode')) {
      context.handle(
        _themeModeMeta,
        themeMode.isAcceptableOrUnknown(data['theme_mode']!, _themeModeMeta),
      );
    }
    if (data.containsKey('discreet')) {
      context.handle(
        _discreetMeta,
        discreet.isAcceptableOrUnknown(data['discreet']!, _discreetMeta),
      );
    }
    if (data.containsKey('welcome_seen')) {
      context.handle(
        _welcomeSeenMeta,
        welcomeSeen.isAcceptableOrUnknown(
          data['welcome_seen']!,
          _welcomeSeenMeta,
        ),
      );
    }
    if (data.containsKey('view_year')) {
      context.handle(
        _viewYearMeta,
        viewYear.isAcceptableOrUnknown(data['view_year']!, _viewYearMeta),
      );
    } else if (isInserting) {
      context.missing(_viewYearMeta);
    }
    if (data.containsKey('view_month')) {
      context.handle(
        _viewMonthMeta,
        viewMonth.isAcceptableOrUnknown(data['view_month']!, _viewMonthMeta),
      );
    } else if (isInserting) {
      context.missing(_viewMonthMeta);
    }
    if (data.containsKey('selected_day')) {
      context.handle(
        _selectedDayMeta,
        selectedDay.isAcceptableOrUnknown(
          data['selected_day']!,
          _selectedDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_selectedDayMeta);
    }
    if (data.containsKey('notification_settings')) {
      context.handle(
        _notificationSettingsMeta,
        notificationSettings.isAcceptableOrUnknown(
          data['notification_settings']!,
          _notificationSettingsMeta,
        ),
      );
    }
    if (data.containsKey('notification_timezone')) {
      context.handle(
        _notificationTimezoneMeta,
        notificationTimezone.isAcceptableOrUnknown(
          data['notification_timezone']!,
          _notificationTimezoneMeta,
        ),
      );
    }
    if (data.containsKey('wifi_only_uploads')) {
      context.handle(
        _wifiOnlyUploadsMeta,
        wifiOnlyUploads.isAcceptableOrUnknown(
          data['wifi_only_uploads']!,
          _wifiOnlyUploadsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      themeMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_mode'],
      )!,
      discreet: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}discreet'],
      )!,
      welcomeSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}welcome_seen'],
      )!,
      viewYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}view_year'],
      )!,
      viewMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}view_month'],
      )!,
      selectedDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selected_day'],
      )!,
      notificationSettings: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_settings'],
      )!,
      notificationTimezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_timezone'],
      ),
      wifiOnlyUploads: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wifi_only_uploads'],
      )!,
      updatedAt: $LocalSettingsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $LocalSettingsTable createAlias(String alias) {
    return $LocalSettingsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
}

class LocalSettingsRow extends DataClass
    implements Insertable<LocalSettingsRow> {
  final String id;
  final String locale;
  final String themeMode;
  final bool discreet;
  final bool welcomeSeen;
  final int viewYear;
  final int viewMonth;
  final int selectedDay;

  /// JSON-serialized [NotificationSettings] (issue #29).
  final String notificationSettings;

  /// Last known device timezone, used to reschedule on timezone changes.
  final String? notificationTimezone;
  final bool wifiOnlyUploads;
  final DateTime updatedAt;
  const LocalSettingsRow({
    required this.id,
    required this.locale,
    required this.themeMode,
    required this.discreet,
    required this.welcomeSeen,
    required this.viewYear,
    required this.viewMonth,
    required this.selectedDay,
    required this.notificationSettings,
    this.notificationTimezone,
    required this.wifiOnlyUploads,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['locale'] = Variable<String>(locale);
    map['theme_mode'] = Variable<String>(themeMode);
    map['discreet'] = Variable<bool>(discreet);
    map['welcome_seen'] = Variable<bool>(welcomeSeen);
    map['view_year'] = Variable<int>(viewYear);
    map['view_month'] = Variable<int>(viewMonth);
    map['selected_day'] = Variable<int>(selectedDay);
    map['notification_settings'] = Variable<String>(notificationSettings);
    if (!nullToAbsent || notificationTimezone != null) {
      map['notification_timezone'] = Variable<String>(notificationTimezone);
    }
    map['wifi_only_uploads'] = Variable<bool>(wifiOnlyUploads);
    {
      map['updated_at'] = Variable<int>(
        $LocalSettingsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  LocalSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalSettingsCompanion(
      id: Value(id),
      locale: Value(locale),
      themeMode: Value(themeMode),
      discreet: Value(discreet),
      welcomeSeen: Value(welcomeSeen),
      viewYear: Value(viewYear),
      viewMonth: Value(viewMonth),
      selectedDay: Value(selectedDay),
      notificationSettings: Value(notificationSettings),
      notificationTimezone: notificationTimezone == null && nullToAbsent
          ? const Value.absent()
          : Value(notificationTimezone),
      wifiOnlyUploads: Value(wifiOnlyUploads),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSettingsRow(
      id: serializer.fromJson<String>(json['id']),
      locale: serializer.fromJson<String>(json['locale']),
      themeMode: serializer.fromJson<String>(json['themeMode']),
      discreet: serializer.fromJson<bool>(json['discreet']),
      welcomeSeen: serializer.fromJson<bool>(json['welcomeSeen']),
      viewYear: serializer.fromJson<int>(json['viewYear']),
      viewMonth: serializer.fromJson<int>(json['viewMonth']),
      selectedDay: serializer.fromJson<int>(json['selectedDay']),
      notificationSettings: serializer.fromJson<String>(
        json['notificationSettings'],
      ),
      notificationTimezone: serializer.fromJson<String?>(
        json['notificationTimezone'],
      ),
      wifiOnlyUploads: serializer.fromJson<bool>(json['wifiOnlyUploads']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'locale': serializer.toJson<String>(locale),
      'themeMode': serializer.toJson<String>(themeMode),
      'discreet': serializer.toJson<bool>(discreet),
      'welcomeSeen': serializer.toJson<bool>(welcomeSeen),
      'viewYear': serializer.toJson<int>(viewYear),
      'viewMonth': serializer.toJson<int>(viewMonth),
      'selectedDay': serializer.toJson<int>(selectedDay),
      'notificationSettings': serializer.toJson<String>(notificationSettings),
      'notificationTimezone': serializer.toJson<String?>(notificationTimezone),
      'wifiOnlyUploads': serializer.toJson<bool>(wifiOnlyUploads),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalSettingsRow copyWith({
    String? id,
    String? locale,
    String? themeMode,
    bool? discreet,
    bool? welcomeSeen,
    int? viewYear,
    int? viewMonth,
    int? selectedDay,
    String? notificationSettings,
    Value<String?> notificationTimezone = const Value.absent(),
    bool? wifiOnlyUploads,
    DateTime? updatedAt,
  }) => LocalSettingsRow(
    id: id ?? this.id,
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    discreet: discreet ?? this.discreet,
    welcomeSeen: welcomeSeen ?? this.welcomeSeen,
    viewYear: viewYear ?? this.viewYear,
    viewMonth: viewMonth ?? this.viewMonth,
    selectedDay: selectedDay ?? this.selectedDay,
    notificationSettings: notificationSettings ?? this.notificationSettings,
    notificationTimezone: notificationTimezone.present
        ? notificationTimezone.value
        : this.notificationTimezone,
    wifiOnlyUploads: wifiOnlyUploads ?? this.wifiOnlyUploads,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalSettingsRow copyWithCompanion(LocalSettingsCompanion data) {
    return LocalSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      locale: data.locale.present ? data.locale.value : this.locale,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      discreet: data.discreet.present ? data.discreet.value : this.discreet,
      welcomeSeen: data.welcomeSeen.present
          ? data.welcomeSeen.value
          : this.welcomeSeen,
      viewYear: data.viewYear.present ? data.viewYear.value : this.viewYear,
      viewMonth: data.viewMonth.present ? data.viewMonth.value : this.viewMonth,
      selectedDay: data.selectedDay.present
          ? data.selectedDay.value
          : this.selectedDay,
      notificationSettings: data.notificationSettings.present
          ? data.notificationSettings.value
          : this.notificationSettings,
      notificationTimezone: data.notificationTimezone.present
          ? data.notificationTimezone.value
          : this.notificationTimezone,
      wifiOnlyUploads: data.wifiOnlyUploads.present
          ? data.wifiOnlyUploads.value
          : this.wifiOnlyUploads,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettingsRow(')
          ..write('id: $id, ')
          ..write('locale: $locale, ')
          ..write('themeMode: $themeMode, ')
          ..write('discreet: $discreet, ')
          ..write('welcomeSeen: $welcomeSeen, ')
          ..write('viewYear: $viewYear, ')
          ..write('viewMonth: $viewMonth, ')
          ..write('selectedDay: $selectedDay, ')
          ..write('notificationSettings: $notificationSettings, ')
          ..write('notificationTimezone: $notificationTimezone, ')
          ..write('wifiOnlyUploads: $wifiOnlyUploads, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    locale,
    themeMode,
    discreet,
    welcomeSeen,
    viewYear,
    viewMonth,
    selectedDay,
    notificationSettings,
    notificationTimezone,
    wifiOnlyUploads,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSettingsRow &&
          other.id == this.id &&
          other.locale == this.locale &&
          other.themeMode == this.themeMode &&
          other.discreet == this.discreet &&
          other.welcomeSeen == this.welcomeSeen &&
          other.viewYear == this.viewYear &&
          other.viewMonth == this.viewMonth &&
          other.selectedDay == this.selectedDay &&
          other.notificationSettings == this.notificationSettings &&
          other.notificationTimezone == this.notificationTimezone &&
          other.wifiOnlyUploads == this.wifiOnlyUploads &&
          other.updatedAt == this.updatedAt);
}

class LocalSettingsCompanion extends UpdateCompanion<LocalSettingsRow> {
  final Value<String> id;
  final Value<String> locale;
  final Value<String> themeMode;
  final Value<bool> discreet;
  final Value<bool> welcomeSeen;
  final Value<int> viewYear;
  final Value<int> viewMonth;
  final Value<int> selectedDay;
  final Value<String> notificationSettings;
  final Value<String?> notificationTimezone;
  final Value<bool> wifiOnlyUploads;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalSettingsCompanion({
    this.id = const Value.absent(),
    this.locale = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.discreet = const Value.absent(),
    this.welcomeSeen = const Value.absent(),
    this.viewYear = const Value.absent(),
    this.viewMonth = const Value.absent(),
    this.selectedDay = const Value.absent(),
    this.notificationSettings = const Value.absent(),
    this.notificationTimezone = const Value.absent(),
    this.wifiOnlyUploads = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSettingsCompanion.insert({
    required String id,
    this.locale = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.discreet = const Value.absent(),
    this.welcomeSeen = const Value.absent(),
    required int viewYear,
    required int viewMonth,
    required int selectedDay,
    this.notificationSettings = const Value.absent(),
    this.notificationTimezone = const Value.absent(),
    this.wifiOnlyUploads = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       viewYear = Value(viewYear),
       viewMonth = Value(viewMonth),
       selectedDay = Value(selectedDay),
       updatedAt = Value(updatedAt);
  static Insertable<LocalSettingsRow> custom({
    Expression<String>? id,
    Expression<String>? locale,
    Expression<String>? themeMode,
    Expression<bool>? discreet,
    Expression<bool>? welcomeSeen,
    Expression<int>? viewYear,
    Expression<int>? viewMonth,
    Expression<int>? selectedDay,
    Expression<String>? notificationSettings,
    Expression<String>? notificationTimezone,
    Expression<bool>? wifiOnlyUploads,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (locale != null) 'locale': locale,
      if (themeMode != null) 'theme_mode': themeMode,
      if (discreet != null) 'discreet': discreet,
      if (welcomeSeen != null) 'welcome_seen': welcomeSeen,
      if (viewYear != null) 'view_year': viewYear,
      if (viewMonth != null) 'view_month': viewMonth,
      if (selectedDay != null) 'selected_day': selectedDay,
      if (notificationSettings != null)
        'notification_settings': notificationSettings,
      if (notificationTimezone != null)
        'notification_timezone': notificationTimezone,
      if (wifiOnlyUploads != null) 'wifi_only_uploads': wifiOnlyUploads,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? locale,
    Value<String>? themeMode,
    Value<bool>? discreet,
    Value<bool>? welcomeSeen,
    Value<int>? viewYear,
    Value<int>? viewMonth,
    Value<int>? selectedDay,
    Value<String>? notificationSettings,
    Value<String?>? notificationTimezone,
    Value<bool>? wifiOnlyUploads,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalSettingsCompanion(
      id: id ?? this.id,
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      discreet: discreet ?? this.discreet,
      welcomeSeen: welcomeSeen ?? this.welcomeSeen,
      viewYear: viewYear ?? this.viewYear,
      viewMonth: viewMonth ?? this.viewMonth,
      selectedDay: selectedDay ?? this.selectedDay,
      notificationSettings: notificationSettings ?? this.notificationSettings,
      notificationTimezone: notificationTimezone ?? this.notificationTimezone,
      wifiOnlyUploads: wifiOnlyUploads ?? this.wifiOnlyUploads,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(themeMode.value);
    }
    if (discreet.present) {
      map['discreet'] = Variable<bool>(discreet.value);
    }
    if (welcomeSeen.present) {
      map['welcome_seen'] = Variable<bool>(welcomeSeen.value);
    }
    if (viewYear.present) {
      map['view_year'] = Variable<int>(viewYear.value);
    }
    if (viewMonth.present) {
      map['view_month'] = Variable<int>(viewMonth.value);
    }
    if (selectedDay.present) {
      map['selected_day'] = Variable<int>(selectedDay.value);
    }
    if (notificationSettings.present) {
      map['notification_settings'] = Variable<String>(
        notificationSettings.value,
      );
    }
    if (notificationTimezone.present) {
      map['notification_timezone'] = Variable<String>(
        notificationTimezone.value,
      );
    }
    if (wifiOnlyUploads.present) {
      map['wifi_only_uploads'] = Variable<bool>(wifiOnlyUploads.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $LocalSettingsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettingsCompanion(')
          ..write('id: $id, ')
          ..write('locale: $locale, ')
          ..write('themeMode: $themeMode, ')
          ..write('discreet: $discreet, ')
          ..write('welcomeSeen: $welcomeSeen, ')
          ..write('viewYear: $viewYear, ')
          ..write('viewMonth: $viewMonth, ')
          ..write('selectedDay: $selectedDay, ')
          ..write('notificationSettings: $notificationSettings, ')
          ..write('notificationTimezone: $notificationTimezone, ')
          ..write('wifiOnlyUploads: $wifiOnlyUploads, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OpenedCapsulesTable extends OpenedCapsules
    with TableInfo<$OpenedCapsulesTable, OpenedCapsuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpenedCapsulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> openedAt =
      GeneratedColumn<int>(
        'opened_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($OpenedCapsulesTable.$converteropenedAt);
  @override
  List<GeneratedColumn> get $columns => [entryId, openedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'opened_capsules';
  @override
  VerificationContext validateIntegrity(
    Insertable<OpenedCapsuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId};
  @override
  OpenedCapsuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OpenedCapsuleRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      openedAt: $OpenedCapsulesTable.$converteropenedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}opened_at'],
        )!,
      ),
    );
  }

  @override
  $OpenedCapsulesTable createAlias(String alias) {
    return $OpenedCapsulesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converteropenedAt =
      const UtcDateTimeConverter();
}

class OpenedCapsuleRow extends DataClass
    implements Insertable<OpenedCapsuleRow> {
  final String entryId;
  final DateTime openedAt;
  const OpenedCapsuleRow({required this.entryId, required this.openedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    {
      map['opened_at'] = Variable<int>(
        $OpenedCapsulesTable.$converteropenedAt.toSql(openedAt),
      );
    }
    return map;
  }

  OpenedCapsulesCompanion toCompanion(bool nullToAbsent) {
    return OpenedCapsulesCompanion(
      entryId: Value(entryId),
      openedAt: Value(openedAt),
    );
  }

  factory OpenedCapsuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OpenedCapsuleRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'openedAt': serializer.toJson<DateTime>(openedAt),
    };
  }

  OpenedCapsuleRow copyWith({String? entryId, DateTime? openedAt}) =>
      OpenedCapsuleRow(
        entryId: entryId ?? this.entryId,
        openedAt: openedAt ?? this.openedAt,
      );
  OpenedCapsuleRow copyWithCompanion(OpenedCapsulesCompanion data) {
    return OpenedCapsuleRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OpenedCapsuleRow(')
          ..write('entryId: $entryId, ')
          ..write('openedAt: $openedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, openedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpenedCapsuleRow &&
          other.entryId == this.entryId &&
          other.openedAt == this.openedAt);
}

class OpenedCapsulesCompanion extends UpdateCompanion<OpenedCapsuleRow> {
  final Value<String> entryId;
  final Value<DateTime> openedAt;
  final Value<int> rowid;
  const OpenedCapsulesCompanion({
    this.entryId = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OpenedCapsulesCompanion.insert({
    required String entryId,
    required DateTime openedAt,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       openedAt = Value(openedAt);
  static Insertable<OpenedCapsuleRow> custom({
    Expression<String>? entryId,
    Expression<int>? openedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (openedAt != null) 'opened_at': openedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OpenedCapsulesCompanion copyWith({
    Value<String>? entryId,
    Value<DateTime>? openedAt,
    Value<int>? rowid,
  }) {
    return OpenedCapsulesCompanion(
      entryId: entryId ?? this.entryId,
      openedAt: openedAt ?? this.openedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(
        $OpenedCapsulesTable.$converteropenedAt.toSql(openedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpenedCapsulesCompanion(')
          ..write('entryId: $entryId, ')
          ..write('openedAt: $openedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTable extends SyncCursors
    with TableInfo<$SyncCursorsTable, SyncCursorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCursorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope};
  @override
  SyncCursorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursorRow(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncCursorsTable createAlias(String alias) {
    return $SyncCursorsTable(attachedDatabase, alias);
  }
}

class SyncCursorRow extends DataClass implements Insertable<SyncCursorRow> {
  final String scope;
  final String updatedAt;
  const SyncCursorRow({required this.scope, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SyncCursorsCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsCompanion(
      scope: Value(scope),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncCursorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursorRow(
      scope: serializer.fromJson<String>(json['scope']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SyncCursorRow copyWith({String? scope, String? updatedAt}) => SyncCursorRow(
    scope: scope ?? this.scope,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncCursorRow copyWithCompanion(SyncCursorsCompanion data) {
    return SyncCursorRow(
      scope: data.scope.present ? data.scope.value : this.scope,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorRow(')
          ..write('scope: $scope, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCursorRow &&
          other.scope == this.scope &&
          other.updatedAt == this.updatedAt);
}

class SyncCursorsCompanion extends UpdateCompanion<SyncCursorRow> {
  final Value<String> scope;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SyncCursorsCompanion({
    this.scope = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCursorsCompanion.insert({
    required String scope,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : scope = Value(scope),
       updatedAt = Value(updatedAt);
  static Insertable<SyncCursorRow> custom({
    Expression<String>? scope,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCursorsCompanion copyWith({
    Value<String>? scope,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncCursorsCompanion(
      scope: scope ?? this.scope,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsCompanion(')
          ..write('scope: $scope, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncAccountsTable extends SyncAccounts
    with TableInfo<$SyncAccountsTable, SyncAccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coupleIdMeta = const VerificationMeta(
    'coupleId',
  );
  @override
  late final GeneratedColumn<String> coupleId = GeneratedColumn<String>(
    'couple_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, userId, coupleId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncAccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('couple_id')) {
      context.handle(
        _coupleIdMeta,
        coupleId.isAcceptableOrUnknown(data['couple_id']!, _coupleIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncAccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncAccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      coupleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}couple_id'],
      ),
    );
  }

  @override
  $SyncAccountsTable createAlias(String alias) {
    return $SyncAccountsTable(attachedDatabase, alias);
  }
}

class SyncAccountRow extends DataClass implements Insertable<SyncAccountRow> {
  final String id;
  final String userId;
  final String? coupleId;
  const SyncAccountRow({required this.id, required this.userId, this.coupleId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || coupleId != null) {
      map['couple_id'] = Variable<String>(coupleId);
    }
    return map;
  }

  SyncAccountsCompanion toCompanion(bool nullToAbsent) {
    return SyncAccountsCompanion(
      id: Value(id),
      userId: Value(userId),
      coupleId: coupleId == null && nullToAbsent
          ? const Value.absent()
          : Value(coupleId),
    );
  }

  factory SyncAccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncAccountRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      coupleId: serializer.fromJson<String?>(json['coupleId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'coupleId': serializer.toJson<String?>(coupleId),
    };
  }

  SyncAccountRow copyWith({
    String? id,
    String? userId,
    Value<String?> coupleId = const Value.absent(),
  }) => SyncAccountRow(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    coupleId: coupleId.present ? coupleId.value : this.coupleId,
  );
  SyncAccountRow copyWithCompanion(SyncAccountsCompanion data) {
    return SyncAccountRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      coupleId: data.coupleId.present ? data.coupleId.value : this.coupleId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncAccountRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('coupleId: $coupleId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userId, coupleId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncAccountRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.coupleId == this.coupleId);
}

class SyncAccountsCompanion extends UpdateCompanion<SyncAccountRow> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> coupleId;
  final Value<int> rowid;
  const SyncAccountsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.coupleId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncAccountsCompanion.insert({
    required String id,
    required String userId,
    this.coupleId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId);
  static Insertable<SyncAccountRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? coupleId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (coupleId != null) 'couple_id': coupleId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncAccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? coupleId,
    Value<int>? rowid,
  }) {
    return SyncAccountsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      coupleId: coupleId ?? this.coupleId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (coupleId.present) {
      map['couple_id'] = Variable<String>(coupleId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncAccountsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('coupleId: $coupleId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncRevisionsTable extends SyncRevisions
    with TableInfo<$SyncRevisionsTable, SyncRevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncRevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [entityType, entityId, revision];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncRevisionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entityType, entityId};
  @override
  SyncRevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRevisionRow(
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $SyncRevisionsTable createAlias(String alias) {
    return $SyncRevisionsTable(attachedDatabase, alias);
  }
}

class SyncRevisionRow extends DataClass implements Insertable<SyncRevisionRow> {
  final String entityType;
  final String entityId;
  final int revision;
  const SyncRevisionRow({
    required this.entityType,
    required this.entityId,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['revision'] = Variable<int>(revision);
    return map;
  }

  SyncRevisionsCompanion toCompanion(bool nullToAbsent) {
    return SyncRevisionsCompanion(
      entityType: Value(entityType),
      entityId: Value(entityId),
      revision: Value(revision),
    );
  }

  factory SyncRevisionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncRevisionRow(
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'revision': serializer.toJson<int>(revision),
    };
  }

  SyncRevisionRow copyWith({
    String? entityType,
    String? entityId,
    int? revision,
  }) => SyncRevisionRow(
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    revision: revision ?? this.revision,
  );
  SyncRevisionRow copyWithCompanion(SyncRevisionsCompanion data) {
    return SyncRevisionRow(
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncRevisionRow(')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entityType, entityId, revision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncRevisionRow &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.revision == this.revision);
}

class SyncRevisionsCompanion extends UpdateCompanion<SyncRevisionRow> {
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<int> revision;
  final Value<int> rowid;
  const SyncRevisionsCompanion({
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncRevisionsCompanion.insert({
    required String entityType,
    required String entityId,
    required int revision,
    this.rowid = const Value.absent(),
  }) : entityType = Value(entityType),
       entityId = Value(entityId),
       revision = Value(revision);
  static Insertable<SyncRevisionRow> custom({
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncRevisionsCompanion copyWith({
    Value<String>? entityType,
    Value<String>? entityId,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return SyncRevisionsCompanion(
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncRevisionsCompanion(')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TextVersionsTable extends TextVersions
    with TableInfo<$TextVersionsTable, TextVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TextVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entityType,
    entityId,
    kind,
    title,
    body,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'text_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TextVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TextVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TextVersionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TextVersionsTable createAlias(String alias) {
    return $TextVersionsTable(attachedDatabase, alias);
  }
}

class TextVersionRow extends DataClass implements Insertable<TextVersionRow> {
  final String id;
  final String entityType;
  final String entityId;
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;
  const TextVersionRow({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TextVersionsCompanion toCompanion(bool nullToAbsent) {
    return TextVersionsCompanion(
      id: Value(id),
      entityType: Value(entityType),
      entityId: Value(entityId),
      kind: Value(kind),
      title: Value(title),
      body: Value(body),
      createdAt: Value(createdAt),
    );
  }

  factory TextVersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TextVersionRow(
      id: serializer.fromJson<String>(json['id']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TextVersionRow copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? kind,
    String? title,
    String? body,
    DateTime? createdAt,
  }) => TextVersionRow(
    id: id ?? this.id,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    body: body ?? this.body,
    createdAt: createdAt ?? this.createdAt,
  );
  TextVersionRow copyWithCompanion(TextVersionsCompanion data) {
    return TextVersionRow(
      id: data.id.present ? data.id.value : this.id,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TextVersionRow(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entityType, entityId, kind, title, body, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TextVersionRow &&
          other.id == this.id &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.body == this.body &&
          other.createdAt == this.createdAt);
}

class TextVersionsCompanion extends UpdateCompanion<TextVersionRow> {
  final Value<String> id;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> body;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const TextVersionsCompanion({
    this.id = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TextVersionsCompanion.insert({
    required String id,
    required String entityType,
    required String entityId,
    required String kind,
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entityType = Value(entityType),
       entityId = Value(entityId),
       kind = Value(kind),
       createdAt = Value(createdAt);
  static Insertable<TextVersionRow> custom({
    Expression<String>? id,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? body,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TextVersionsCompanion copyWith({
    Value<String>? id,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? body,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return TextVersionsCompanion(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TextVersionsCompanion(')
          ..write('id: $id, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CommentsTable extends Comments
    with TableInfo<$CommentsTable, CommentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CommentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CommentsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CommentsTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CommentsTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wasPushedMeta = const VerificationMeta(
    'wasPushed',
  );
  @override
  late final GeneratedColumn<bool> wasPushed = GeneratedColumn<bool>(
    'was_pushed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_pushed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    entryId,
    authorId,
    body,
    wasPushed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'comments';
  @override
  VerificationContext validateIntegrity(
    Insertable<CommentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('was_pushed')) {
      context.handle(
        _wasPushedMeta,
        wasPushed.isAcceptableOrUnknown(data['was_pushed']!, _wasPushedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CommentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CommentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $CommentsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CommentsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $CommentsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      wasPushed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_pushed'],
      )!,
    );
  }

  @override
  $CommentsTable createAlias(String alias) {
    return $CommentsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class CommentRow extends DataClass implements Insertable<CommentRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String entryId;
  final String authorId;
  final String body;
  final bool wasPushed;
  const CommentRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.entryId,
    required this.authorId,
    required this.body,
    required this.wasPushed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $CommentsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CommentsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $CommentsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['entry_id'] = Variable<String>(entryId);
    map['author_id'] = Variable<String>(authorId);
    map['body'] = Variable<String>(body);
    map['was_pushed'] = Variable<bool>(wasPushed);
    return map;
  }

  CommentsCompanion toCompanion(bool nullToAbsent) {
    return CommentsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      entryId: Value(entryId),
      authorId: Value(authorId),
      body: Value(body),
      wasPushed: Value(wasPushed),
    );
  }

  factory CommentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CommentRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      entryId: serializer.fromJson<String>(json['entryId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      body: serializer.fromJson<String>(json['body']),
      wasPushed: serializer.fromJson<bool>(json['wasPushed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'entryId': serializer.toJson<String>(entryId),
      'authorId': serializer.toJson<String>(authorId),
      'body': serializer.toJson<String>(body),
      'wasPushed': serializer.toJson<bool>(wasPushed),
    };
  }

  CommentRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? entryId,
    String? authorId,
    String? body,
    bool? wasPushed,
  }) => CommentRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    entryId: entryId ?? this.entryId,
    authorId: authorId ?? this.authorId,
    body: body ?? this.body,
    wasPushed: wasPushed ?? this.wasPushed,
  );
  CommentRow copyWithCompanion(CommentsCompanion data) {
    return CommentRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      body: data.body.present ? data.body.value : this.body,
      wasPushed: data.wasPushed.present ? data.wasPushed.value : this.wasPushed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CommentRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('entryId: $entryId, ')
          ..write('authorId: $authorId, ')
          ..write('body: $body, ')
          ..write('wasPushed: $wasPushed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    entryId,
    authorId,
    body,
    wasPushed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CommentRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.entryId == this.entryId &&
          other.authorId == this.authorId &&
          other.body == this.body &&
          other.wasPushed == this.wasPushed);
}

class CommentsCompanion extends UpdateCompanion<CommentRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> entryId;
  final Value<String> authorId;
  final Value<String> body;
  final Value<bool> wasPushed;
  final Value<int> rowid;
  const CommentsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.entryId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.body = const Value.absent(),
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CommentsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String entryId,
    required String authorId,
    required String body,
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       entryId = Value(entryId),
       authorId = Value(authorId),
       body = Value(body);
  static Insertable<CommentRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? entryId,
    Expression<String>? authorId,
    Expression<String>? body,
    Expression<bool>? wasPushed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (entryId != null) 'entry_id': entryId,
      if (authorId != null) 'author_id': authorId,
      if (body != null) 'body': body,
      if (wasPushed != null) 'was_pushed': wasPushed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CommentsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? entryId,
    Value<String>? authorId,
    Value<String>? body,
    Value<bool>? wasPushed,
    Value<int>? rowid,
  }) {
    return CommentsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      entryId: entryId ?? this.entryId,
      authorId: authorId ?? this.authorId,
      body: body ?? this.body,
      wasPushed: wasPushed ?? this.wasPushed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CommentsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CommentsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $CommentsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (wasPushed.present) {
      map['was_pushed'] = Variable<bool>(wasPushed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CommentsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('entryId: $entryId, ')
          ..write('authorId: $authorId, ')
          ..write('body: $body, ')
          ..write('wasPushed: $wasPushed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReactionsTable extends Reactions
    with TableInfo<$ReactionsTable, ReactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ReactionsTable.$convertercreatedAt);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    authorId,
    createdAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, authorId};
  @override
  ReactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReactionRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      createdAt: $ReactionsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $ReactionsTable createAlias(String alias) {
    return $ReactionsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
}

class ReactionRow extends DataClass implements Insertable<ReactionRow> {
  final String entryId;
  final String authorId;
  final DateTime createdAt;
  final String syncState;
  const ReactionRow({
    required this.entryId,
    required this.authorId,
    required this.createdAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['author_id'] = Variable<String>(authorId);
    {
      map['created_at'] = Variable<int>(
        $ReactionsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  ReactionsCompanion toCompanion(bool nullToAbsent) {
    return ReactionsCompanion(
      entryId: Value(entryId),
      authorId: Value(authorId),
      createdAt: Value(createdAt),
      syncState: Value(syncState),
    );
  }

  factory ReactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReactionRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'authorId': serializer.toJson<String>(authorId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  ReactionRow copyWith({
    String? entryId,
    String? authorId,
    DateTime? createdAt,
    String? syncState,
  }) => ReactionRow(
    entryId: entryId ?? this.entryId,
    authorId: authorId ?? this.authorId,
    createdAt: createdAt ?? this.createdAt,
    syncState: syncState ?? this.syncState,
  );
  ReactionRow copyWithCompanion(ReactionsCompanion data) {
    return ReactionRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReactionRow(')
          ..write('entryId: $entryId, ')
          ..write('authorId: $authorId, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, authorId, createdAt, syncState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReactionRow &&
          other.entryId == this.entryId &&
          other.authorId == this.authorId &&
          other.createdAt == this.createdAt &&
          other.syncState == this.syncState);
}

class ReactionsCompanion extends UpdateCompanion<ReactionRow> {
  final Value<String> entryId;
  final Value<String> authorId;
  final Value<DateTime> createdAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const ReactionsCompanion({
    this.entryId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReactionsCompanion.insert({
    required String entryId,
    required String authorId,
    required DateTime createdAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       authorId = Value(authorId),
       createdAt = Value(createdAt);
  static Insertable<ReactionRow> custom({
    Expression<String>? entryId,
    Expression<String>? authorId,
    Expression<int>? createdAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (authorId != null) 'author_id': authorId,
      if (createdAt != null) 'created_at': createdAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReactionsCompanion copyWith({
    Value<String>? entryId,
    Value<String>? authorId,
    Value<DateTime>? createdAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return ReactionsCompanion(
      entryId: entryId ?? this.entryId,
      authorId: authorId ?? this.authorId,
      createdAt: createdAt ?? this.createdAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ReactionsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReactionsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('authorId: $authorId, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DateIdeasTable extends DateIdeas
    with TableInfo<$DateIdeasTable, DateIdeaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DateIdeasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DateIdeasTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DateIdeasTable.$converterupdatedAt);
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($DateIdeasTable.$converterdeletedAtn);
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(SyncStates.local),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedDateMeta = const VerificationMeta(
    'plannedDate',
  );
  @override
  late final GeneratedColumn<String> plannedDate = GeneratedColumn<String>(
    'planned_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wasPushedMeta = const VerificationMeta(
    'wasPushed',
  );
  @override
  late final GeneratedColumn<bool> wasPushed = GeneratedColumn<bool>(
    'was_pushed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_pushed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    title,
    details,
    status,
    plannedDate,
    wasPushed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'date_ideas';
  @override
  VerificationContext validateIntegrity(
    Insertable<DateIdeaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    } else if (isInserting) {
      context.missing(_detailsMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('planned_date')) {
      context.handle(
        _plannedDateMeta,
        plannedDate.isAcceptableOrUnknown(
          data['planned_date']!,
          _plannedDateMeta,
        ),
      );
    }
    if (data.containsKey('was_pushed')) {
      context.handle(
        _wasPushedMeta,
        wasPushed.isAcceptableOrUnknown(data['was_pushed']!, _wasPushedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DateIdeaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DateIdeaRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $DateIdeasTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $DateIdeasTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      deletedAt: $DateIdeasTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      plannedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}planned_date'],
      ),
      wasPushed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_pushed'],
      )!,
    );
  }

  @override
  $DateIdeasTable createAlias(String alias) {
    return $DateIdeasTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class DateIdeaRow extends DataClass implements Insertable<DateIdeaRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;
  final DateTime? deletedAt;
  final String syncState;
  final String title;
  final String details;
  final String status;
  final String? plannedDate;
  final bool wasPushed;
  const DateIdeaRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.revision,
    this.deletedAt,
    required this.syncState,
    required this.title,
    required this.details,
    required this.status,
    this.plannedDate,
    required this.wasPushed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $DateIdeasTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $DateIdeasTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $DateIdeasTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['sync_state'] = Variable<String>(syncState);
    map['title'] = Variable<String>(title);
    map['details'] = Variable<String>(details);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || plannedDate != null) {
      map['planned_date'] = Variable<String>(plannedDate);
    }
    map['was_pushed'] = Variable<bool>(wasPushed);
    return map;
  }

  DateIdeasCompanion toCompanion(bool nullToAbsent) {
    return DateIdeasCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      revision: Value(revision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncState: Value(syncState),
      title: Value(title),
      details: Value(details),
      status: Value(status),
      plannedDate: plannedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(plannedDate),
      wasPushed: Value(wasPushed),
    );
  }

  factory DateIdeaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DateIdeaRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
      title: serializer.fromJson<String>(json['title']),
      details: serializer.fromJson<String>(json['details']),
      status: serializer.fromJson<String>(json['status']),
      plannedDate: serializer.fromJson<String?>(json['plannedDate']),
      wasPushed: serializer.fromJson<bool>(json['wasPushed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncState': serializer.toJson<String>(syncState),
      'title': serializer.toJson<String>(title),
      'details': serializer.toJson<String>(details),
      'status': serializer.toJson<String>(status),
      'plannedDate': serializer.toJson<String?>(plannedDate),
      'wasPushed': serializer.toJson<bool>(wasPushed),
    };
  }

  DateIdeaRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? revision,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? syncState,
    String? title,
    String? details,
    String? status,
    Value<String?> plannedDate = const Value.absent(),
    bool? wasPushed,
  }) => DateIdeaRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    revision: revision ?? this.revision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncState: syncState ?? this.syncState,
    title: title ?? this.title,
    details: details ?? this.details,
    status: status ?? this.status,
    plannedDate: plannedDate.present ? plannedDate.value : this.plannedDate,
    wasPushed: wasPushed ?? this.wasPushed,
  );
  DateIdeaRow copyWithCompanion(DateIdeasCompanion data) {
    return DateIdeaRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      title: data.title.present ? data.title.value : this.title,
      details: data.details.present ? data.details.value : this.details,
      status: data.status.present ? data.status.value : this.status,
      plannedDate: data.plannedDate.present
          ? data.plannedDate.value
          : this.plannedDate,
      wasPushed: data.wasPushed.present ? data.wasPushed.value : this.wasPushed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DateIdeaRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('status: $status, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('wasPushed: $wasPushed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    updatedAt,
    revision,
    deletedAt,
    syncState,
    title,
    details,
    status,
    plannedDate,
    wasPushed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DateIdeaRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.deletedAt == this.deletedAt &&
          other.syncState == this.syncState &&
          other.title == this.title &&
          other.details == this.details &&
          other.status == this.status &&
          other.plannedDate == this.plannedDate &&
          other.wasPushed == this.wasPushed);
}

class DateIdeasCompanion extends UpdateCompanion<DateIdeaRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> revision;
  final Value<DateTime?> deletedAt;
  final Value<String> syncState;
  final Value<String> title;
  final Value<String> details;
  final Value<String> status;
  final Value<String?> plannedDate;
  final Value<bool> wasPushed;
  final Value<int> rowid;
  const DateIdeasCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.title = const Value.absent(),
    this.details = const Value.absent(),
    this.status = const Value.absent(),
    this.plannedDate = const Value.absent(),
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DateIdeasCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.revision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    required String title,
    required String details,
    required String status,
    this.plannedDate = const Value.absent(),
    this.wasPushed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       title = Value(title),
       details = Value(details),
       status = Value(status);
  static Insertable<DateIdeaRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<int>? deletedAt,
    Expression<String>? syncState,
    Expression<String>? title,
    Expression<String>? details,
    Expression<String>? status,
    Expression<String>? plannedDate,
    Expression<bool>? wasPushed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncState != null) 'sync_state': syncState,
      if (title != null) 'title': title,
      if (details != null) 'details': details,
      if (status != null) 'status': status,
      if (plannedDate != null) 'planned_date': plannedDate,
      if (wasPushed != null) 'was_pushed': wasPushed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DateIdeasCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? revision,
    Value<DateTime?>? deletedAt,
    Value<String>? syncState,
    Value<String>? title,
    Value<String>? details,
    Value<String>? status,
    Value<String?>? plannedDate,
    Value<bool>? wasPushed,
    Value<int>? rowid,
  }) {
    return DateIdeasCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      syncState: syncState ?? this.syncState,
      title: title ?? this.title,
      details: details ?? this.details,
      status: status ?? this.status,
      plannedDate: plannedDate ?? this.plannedDate,
      wasPushed: wasPushed ?? this.wasPushed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $DateIdeasTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $DateIdeasTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $DateIdeasTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (plannedDate.present) {
      map['planned_date'] = Variable<String>(plannedDate.value);
    }
    if (wasPushed.present) {
      map['was_pushed'] = Variable<bool>(wasPushed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DateIdeasCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncState: $syncState, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('status: $status, ')
          ..write('plannedDate: $plannedDate, ')
          ..write('wasPushed: $wasPushed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $CouplesTable couples = $CouplesTable(this);
  late final $DayPagesTable dayPages = $DayPagesTable(this);
  late final $MemoryEntriesTable memoryEntries = $MemoryEntriesTable(this);
  late final $EntryBodiesTable entryBodies = $EntryBodiesTable(this);
  late final $MediaAttachmentsTable mediaAttachments = $MediaAttachmentsTable(
    this,
  );
  late final $MediaBlobsTable mediaBlobs = $MediaBlobsTable(this);
  late final $MilestonesTable milestones = $MilestonesTable(this);
  late final $PerspectivesTable perspectives = $PerspectivesTable(this);
  late final $SyncOperationsTable syncOperations = $SyncOperationsTable(this);
  late final $LocalSettingsTable localSettings = $LocalSettingsTable(this);
  late final $OpenedCapsulesTable openedCapsules = $OpenedCapsulesTable(this);
  late final $SyncCursorsTable syncCursors = $SyncCursorsTable(this);
  late final $SyncAccountsTable syncAccounts = $SyncAccountsTable(this);
  late final $SyncRevisionsTable syncRevisions = $SyncRevisionsTable(this);
  late final $TextVersionsTable textVersions = $TextVersionsTable(this);
  late final $CommentsTable comments = $CommentsTable(this);
  late final $ReactionsTable reactions = $ReactionsTable(this);
  late final $DateIdeasTable dateIdeas = $DateIdeasTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profiles,
    couples,
    dayPages,
    memoryEntries,
    entryBodies,
    mediaAttachments,
    mediaBlobs,
    milestones,
    perspectives,
    syncOperations,
    localSettings,
    openedCapsules,
    syncCursors,
    syncAccounts,
    syncRevisions,
    textVersions,
    comments,
    reactions,
    dateIdeas,
  ];
}

typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> displayName,
      Value<String?> avatarMediaId,
      Value<String> locale,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> displayName,
      Value<String?> avatarMediaId,
      Value<String> locale,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarMediaId => $composableBuilder(
    column: $table.avatarMediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarMediaId => $composableBuilder(
    column: $table.avatarMediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get avatarMediaId => $composableBuilder(
    column: $table.avatarMediaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          ProfileRow,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> avatarMediaId = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                displayName: displayName,
                avatarMediaId: avatarMediaId,
                locale: locale,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> avatarMediaId = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                displayName: displayName,
                avatarMediaId: avatarMediaId,
                locale: locale,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      ProfileRow,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (ProfileRow, BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$CouplesTableCreateCompanionBuilder =
    CouplesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String?> name,
      Value<String?> anniversaryDate,
      Value<String> timezone,
      Value<String?> themeId,
      Value<int> rowid,
    });
typedef $$CouplesTableUpdateCompanionBuilder =
    CouplesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String?> name,
      Value<String?> anniversaryDate,
      Value<String> timezone,
      Value<String?> themeId,
      Value<int> rowid,
    });

class $$CouplesTableFilterComposer
    extends Composer<_$AppDatabase, $CouplesTable> {
  $$CouplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<String?, String, String> get anniversaryDate =>
      $composableBuilder(
        column: $table.anniversaryDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CouplesTableOrderingComposer
    extends Composer<_$AppDatabase, $CouplesTable> {
  $$CouplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anniversaryDate => $composableBuilder(
    column: $table.anniversaryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeId => $composableBuilder(
    column: $table.themeId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CouplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CouplesTable> {
  $$CouplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<String?, String> get anniversaryDate =>
      $composableBuilder(
        column: $table.anniversaryDate,
        builder: (column) => column,
      );

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<String> get themeId =>
      $composableBuilder(column: $table.themeId, builder: (column) => column);
}

class $$CouplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CouplesTable,
          CoupleRow,
          $$CouplesTableFilterComposer,
          $$CouplesTableOrderingComposer,
          $$CouplesTableAnnotationComposer,
          $$CouplesTableCreateCompanionBuilder,
          $$CouplesTableUpdateCompanionBuilder,
          (CoupleRow, BaseReferences<_$AppDatabase, $CouplesTable, CoupleRow>),
          CoupleRow,
          PrefetchHooks Function()
        > {
  $$CouplesTableTableManager(_$AppDatabase db, $CouplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CouplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CouplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CouplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> anniversaryDate = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<String?> themeId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CouplesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                name: name,
                anniversaryDate: anniversaryDate,
                timezone: timezone,
                themeId: themeId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> anniversaryDate = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<String?> themeId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CouplesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                name: name,
                anniversaryDate: anniversaryDate,
                timezone: timezone,
                themeId: themeId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CouplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CouplesTable,
      CoupleRow,
      $$CouplesTableFilterComposer,
      $$CouplesTableOrderingComposer,
      $$CouplesTableAnnotationComposer,
      $$CouplesTableCreateCompanionBuilder,
      $$CouplesTableUpdateCompanionBuilder,
      (CoupleRow, BaseReferences<_$AppDatabase, $CouplesTable, CoupleRow>),
      CoupleRow,
      PrefetchHooks Function()
    >;
typedef $$DayPagesTableCreateCompanionBuilder =
    DayPagesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String coupleId,
      required String localDate,
      Value<String?> coverMediaId,
      Value<String?> mood,
      Value<String?> locationLabel,
      Value<int> rowid,
    });
typedef $$DayPagesTableUpdateCompanionBuilder =
    DayPagesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> coupleId,
      Value<String> localDate,
      Value<String?> coverMediaId,
      Value<String?> mood,
      Value<String?> locationLabel,
      Value<int> rowid,
    });

class $$DayPagesTableFilterComposer
    extends Composer<_$AppDatabase, $DayPagesTable> {
  $$DayPagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<String, String, String> get localDate =>
      $composableBuilder(
        column: $table.localDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get coverMediaId => $composableBuilder(
    column: $table.coverMediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationLabel => $composableBuilder(
    column: $table.locationLabel,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DayPagesTableOrderingComposer
    extends Composer<_$AppDatabase, $DayPagesTable> {
  $$DayPagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverMediaId => $composableBuilder(
    column: $table.coverMediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mood => $composableBuilder(
    column: $table.mood,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationLabel => $composableBuilder(
    column: $table.locationLabel,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DayPagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DayPagesTable> {
  $$DayPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<String, String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get coverMediaId => $composableBuilder(
    column: $table.coverMediaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mood =>
      $composableBuilder(column: $table.mood, builder: (column) => column);

  GeneratedColumn<String> get locationLabel => $composableBuilder(
    column: $table.locationLabel,
    builder: (column) => column,
  );
}

class $$DayPagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DayPagesTable,
          DayPageRow,
          $$DayPagesTableFilterComposer,
          $$DayPagesTableOrderingComposer,
          $$DayPagesTableAnnotationComposer,
          $$DayPagesTableCreateCompanionBuilder,
          $$DayPagesTableUpdateCompanionBuilder,
          (
            DayPageRow,
            BaseReferences<_$AppDatabase, $DayPagesTable, DayPageRow>,
          ),
          DayPageRow,
          PrefetchHooks Function()
        > {
  $$DayPagesTableTableManager(_$AppDatabase db, $DayPagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DayPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DayPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DayPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> coupleId = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String?> coverMediaId = const Value.absent(),
                Value<String?> mood = const Value.absent(),
                Value<String?> locationLabel = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayPagesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                localDate: localDate,
                coverMediaId: coverMediaId,
                mood: mood,
                locationLabel: locationLabel,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String coupleId,
                required String localDate,
                Value<String?> coverMediaId = const Value.absent(),
                Value<String?> mood = const Value.absent(),
                Value<String?> locationLabel = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DayPagesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                localDate: localDate,
                coverMediaId: coverMediaId,
                mood: mood,
                locationLabel: locationLabel,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DayPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DayPagesTable,
      DayPageRow,
      $$DayPagesTableFilterComposer,
      $$DayPagesTableOrderingComposer,
      $$DayPagesTableAnnotationComposer,
      $$DayPagesTableCreateCompanionBuilder,
      $$DayPagesTableUpdateCompanionBuilder,
      (DayPageRow, BaseReferences<_$AppDatabase, $DayPagesTable, DayPageRow>),
      DayPageRow,
      PrefetchHooks Function()
    >;
typedef $$MemoryEntriesTableCreateCompanionBuilder =
    MemoryEntriesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String dayId,
      required String coupleId,
      required String authorId,
      required EntryKind kind,
      required Visibility visibility,
      Value<String?> sealedState,
      Value<String?> bodyKey,
      Value<String?> revealDate,
      Value<DateTime?> revealedAt,
      Value<String> title,
      Value<String?> titleKey,
      Value<bool> capsuleVisibleToPartner,
      Value<String> recurrence,
      Value<bool> wasPushed,
      Value<int> rowid,
    });
typedef $$MemoryEntriesTableUpdateCompanionBuilder =
    MemoryEntriesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> dayId,
      Value<String> coupleId,
      Value<String> authorId,
      Value<EntryKind> kind,
      Value<Visibility> visibility,
      Value<String?> sealedState,
      Value<String?> bodyKey,
      Value<String?> revealDate,
      Value<DateTime?> revealedAt,
      Value<String> title,
      Value<String?> titleKey,
      Value<bool> capsuleVisibleToPartner,
      Value<String> recurrence,
      Value<bool> wasPushed,
      Value<int> rowid,
    });

class $$MemoryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryKind, EntryKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Visibility, Visibility, String>
  get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get sealedState => $composableBuilder(
    column: $table.sealedState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<String?, String, String> get revealDate =>
      $composableBuilder(
        column: $table.revealDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get revealedAt =>
      $composableBuilder(
        column: $table.revealedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get capsuleVisibleToPartner => $composableBuilder(
    column: $table.capsuleVisibleToPartner,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MemoryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sealedState => $composableBuilder(
    column: $table.sealedState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revealDate => $composableBuilder(
    column: $table.revealDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revealedAt => $composableBuilder(
    column: $table.revealedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleKey => $composableBuilder(
    column: $table.titleKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get capsuleVisibleToPartner => $composableBuilder(
    column: $table.capsuleVisibleToPartner,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MemoryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MemoryEntriesTable> {
  $$MemoryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get dayId =>
      $composableBuilder(column: $table.dayId, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntryKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Visibility, String> get visibility =>
      $composableBuilder(
        column: $table.visibility,
        builder: (column) => column,
      );

  GeneratedColumn<String> get sealedState => $composableBuilder(
    column: $table.sealedState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bodyKey =>
      $composableBuilder(column: $table.bodyKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<String?, String> get revealDate =>
      $composableBuilder(
        column: $table.revealDate,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime?, int> get revealedAt =>
      $composableBuilder(
        column: $table.revealedAt,
        builder: (column) => column,
      );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleKey =>
      $composableBuilder(column: $table.titleKey, builder: (column) => column);

  GeneratedColumn<bool> get capsuleVisibleToPartner => $composableBuilder(
    column: $table.capsuleVisibleToPartner,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wasPushed =>
      $composableBuilder(column: $table.wasPushed, builder: (column) => column);
}

class $$MemoryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MemoryEntriesTable,
          MemoryEntryRow,
          $$MemoryEntriesTableFilterComposer,
          $$MemoryEntriesTableOrderingComposer,
          $$MemoryEntriesTableAnnotationComposer,
          $$MemoryEntriesTableCreateCompanionBuilder,
          $$MemoryEntriesTableUpdateCompanionBuilder,
          (
            MemoryEntryRow,
            BaseReferences<_$AppDatabase, $MemoryEntriesTable, MemoryEntryRow>,
          ),
          MemoryEntryRow,
          PrefetchHooks Function()
        > {
  $$MemoryEntriesTableTableManager(_$AppDatabase db, $MemoryEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MemoryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MemoryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MemoryEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> dayId = const Value.absent(),
                Value<String> coupleId = const Value.absent(),
                Value<String> authorId = const Value.absent(),
                Value<EntryKind> kind = const Value.absent(),
                Value<Visibility> visibility = const Value.absent(),
                Value<String?> sealedState = const Value.absent(),
                Value<String?> bodyKey = const Value.absent(),
                Value<String?> revealDate = const Value.absent(),
                Value<DateTime?> revealedAt = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleKey = const Value.absent(),
                Value<bool> capsuleVisibleToPartner = const Value.absent(),
                Value<String> recurrence = const Value.absent(),
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MemoryEntriesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                dayId: dayId,
                coupleId: coupleId,
                authorId: authorId,
                kind: kind,
                visibility: visibility,
                sealedState: sealedState,
                bodyKey: bodyKey,
                revealDate: revealDate,
                revealedAt: revealedAt,
                title: title,
                titleKey: titleKey,
                capsuleVisibleToPartner: capsuleVisibleToPartner,
                recurrence: recurrence,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String dayId,
                required String coupleId,
                required String authorId,
                required EntryKind kind,
                required Visibility visibility,
                Value<String?> sealedState = const Value.absent(),
                Value<String?> bodyKey = const Value.absent(),
                Value<String?> revealDate = const Value.absent(),
                Value<DateTime?> revealedAt = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleKey = const Value.absent(),
                Value<bool> capsuleVisibleToPartner = const Value.absent(),
                Value<String> recurrence = const Value.absent(),
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MemoryEntriesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                dayId: dayId,
                coupleId: coupleId,
                authorId: authorId,
                kind: kind,
                visibility: visibility,
                sealedState: sealedState,
                bodyKey: bodyKey,
                revealDate: revealDate,
                revealedAt: revealedAt,
                title: title,
                titleKey: titleKey,
                capsuleVisibleToPartner: capsuleVisibleToPartner,
                recurrence: recurrence,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MemoryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MemoryEntriesTable,
      MemoryEntryRow,
      $$MemoryEntriesTableFilterComposer,
      $$MemoryEntriesTableOrderingComposer,
      $$MemoryEntriesTableAnnotationComposer,
      $$MemoryEntriesTableCreateCompanionBuilder,
      $$MemoryEntriesTableUpdateCompanionBuilder,
      (
        MemoryEntryRow,
        BaseReferences<_$AppDatabase, $MemoryEntriesTable, MemoryEntryRow>,
      ),
      MemoryEntryRow,
      PrefetchHooks Function()
    >;
typedef $$EntryBodiesTableCreateCompanionBuilder =
    EntryBodiesCompanion Function({
      required String entryId,
      Value<String> body,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$EntryBodiesTableUpdateCompanionBuilder =
    EntryBodiesCompanion Function({
      Value<String> entryId,
      Value<String> body,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$EntryBodiesTableFilterComposer
    extends Composer<_$AppDatabase, $EntryBodiesTable> {
  $$EntryBodiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$EntryBodiesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntryBodiesTable> {
  $$EntryBodiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntryBodiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntryBodiesTable> {
  $$EntryBodiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EntryBodiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntryBodiesTable,
          EntryBodyRow,
          $$EntryBodiesTableFilterComposer,
          $$EntryBodiesTableOrderingComposer,
          $$EntryBodiesTableAnnotationComposer,
          $$EntryBodiesTableCreateCompanionBuilder,
          $$EntryBodiesTableUpdateCompanionBuilder,
          (
            EntryBodyRow,
            BaseReferences<_$AppDatabase, $EntryBodiesTable, EntryBodyRow>,
          ),
          EntryBodyRow,
          PrefetchHooks Function()
        > {
  $$EntryBodiesTableTableManager(_$AppDatabase db, $EntryBodiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntryBodiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntryBodiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntryBodiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntryBodiesCompanion(
                entryId: entryId,
                body: body,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                Value<String> body = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => EntryBodiesCompanion.insert(
                entryId: entryId,
                body: body,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntryBodiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntryBodiesTable,
      EntryBodyRow,
      $$EntryBodiesTableFilterComposer,
      $$EntryBodiesTableOrderingComposer,
      $$EntryBodiesTableAnnotationComposer,
      $$EntryBodiesTableCreateCompanionBuilder,
      $$EntryBodiesTableUpdateCompanionBuilder,
      (
        EntryBodyRow,
        BaseReferences<_$AppDatabase, $EntryBodiesTable, EntryBodyRow>,
      ),
      EntryBodyRow,
      PrefetchHooks Function()
    >;
typedef $$MediaAttachmentsTableCreateCompanionBuilder =
    MediaAttachmentsCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String coupleId,
      Value<String?> dayId,
      Value<String?> entryId,
      Value<String?> ownerId,
      Value<String?> storagePath,
      Value<String?> thumbPath,
      Value<String?> remoteUrl,
      Value<String?> localBase64,
      Value<String> mediaType,
      Value<DateTime?> takenAt,
      Value<int?> width,
      Value<int?> height,
      Value<String?> checksum,
      Value<int> position,
      Value<String> description,
      Value<int?> byteSize,
      Value<int> rowid,
    });
typedef $$MediaAttachmentsTableUpdateCompanionBuilder =
    MediaAttachmentsCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> coupleId,
      Value<String?> dayId,
      Value<String?> entryId,
      Value<String?> ownerId,
      Value<String?> storagePath,
      Value<String?> thumbPath,
      Value<String?> remoteUrl,
      Value<String?> localBase64,
      Value<String> mediaType,
      Value<DateTime?> takenAt,
      Value<int?> width,
      Value<int?> height,
      Value<String?> checksum,
      Value<int> position,
      Value<String> description,
      Value<int?> byteSize,
      Value<int> rowid,
    });

class $$MediaAttachmentsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteUrl => $composableBuilder(
    column: $table.remoteUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localBase64 => $composableBuilder(
    column: $table.localBase64,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get takenAt =>
      $composableBuilder(
        column: $table.takenAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaAttachmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbPath => $composableBuilder(
    column: $table.thumbPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteUrl => $composableBuilder(
    column: $table.remoteUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localBase64 => $composableBuilder(
    column: $table.localBase64,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaAttachmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaAttachmentsTable> {
  $$MediaAttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);

  GeneratedColumn<String> get dayId =>
      $composableBuilder(column: $table.dayId, builder: (column) => column);

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get thumbPath =>
      $composableBuilder(column: $table.thumbPath, builder: (column) => column);

  GeneratedColumn<String> get remoteUrl =>
      $composableBuilder(column: $table.remoteUrl, builder: (column) => column);

  GeneratedColumn<String> get localBase64 => $composableBuilder(
    column: $table.localBase64,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get byteSize =>
      $composableBuilder(column: $table.byteSize, builder: (column) => column);
}

class $$MediaAttachmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaAttachmentsTable,
          MediaAttachmentRow,
          $$MediaAttachmentsTableFilterComposer,
          $$MediaAttachmentsTableOrderingComposer,
          $$MediaAttachmentsTableAnnotationComposer,
          $$MediaAttachmentsTableCreateCompanionBuilder,
          $$MediaAttachmentsTableUpdateCompanionBuilder,
          (
            MediaAttachmentRow,
            BaseReferences<
              _$AppDatabase,
              $MediaAttachmentsTable,
              MediaAttachmentRow
            >,
          ),
          MediaAttachmentRow,
          PrefetchHooks Function()
        > {
  $$MediaAttachmentsTableTableManager(
    _$AppDatabase db,
    $MediaAttachmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaAttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaAttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaAttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> coupleId = const Value.absent(),
                Value<String?> dayId = const Value.absent(),
                Value<String?> entryId = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<String?> storagePath = const Value.absent(),
                Value<String?> thumbPath = const Value.absent(),
                Value<String?> remoteUrl = const Value.absent(),
                Value<String?> localBase64 = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<DateTime?> takenAt = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int?> byteSize = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAttachmentsCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                dayId: dayId,
                entryId: entryId,
                ownerId: ownerId,
                storagePath: storagePath,
                thumbPath: thumbPath,
                remoteUrl: remoteUrl,
                localBase64: localBase64,
                mediaType: mediaType,
                takenAt: takenAt,
                width: width,
                height: height,
                checksum: checksum,
                position: position,
                description: description,
                byteSize: byteSize,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String coupleId,
                Value<String?> dayId = const Value.absent(),
                Value<String?> entryId = const Value.absent(),
                Value<String?> ownerId = const Value.absent(),
                Value<String?> storagePath = const Value.absent(),
                Value<String?> thumbPath = const Value.absent(),
                Value<String?> remoteUrl = const Value.absent(),
                Value<String?> localBase64 = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<DateTime?> takenAt = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int?> byteSize = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAttachmentsCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                dayId: dayId,
                entryId: entryId,
                ownerId: ownerId,
                storagePath: storagePath,
                thumbPath: thumbPath,
                remoteUrl: remoteUrl,
                localBase64: localBase64,
                mediaType: mediaType,
                takenAt: takenAt,
                width: width,
                height: height,
                checksum: checksum,
                position: position,
                description: description,
                byteSize: byteSize,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaAttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaAttachmentsTable,
      MediaAttachmentRow,
      $$MediaAttachmentsTableFilterComposer,
      $$MediaAttachmentsTableOrderingComposer,
      $$MediaAttachmentsTableAnnotationComposer,
      $$MediaAttachmentsTableCreateCompanionBuilder,
      $$MediaAttachmentsTableUpdateCompanionBuilder,
      (
        MediaAttachmentRow,
        BaseReferences<
          _$AppDatabase,
          $MediaAttachmentsTable,
          MediaAttachmentRow
        >,
      ),
      MediaAttachmentRow,
      PrefetchHooks Function()
    >;
typedef $$MediaBlobsTableCreateCompanionBuilder =
    MediaBlobsCompanion Function({
      required String mediaId,
      required String variant,
      required Uint8List bytes,
      required int byteSize,
      required DateTime lastUsedAt,
      Value<int> rowid,
    });
typedef $$MediaBlobsTableUpdateCompanionBuilder =
    MediaBlobsCompanion Function({
      Value<String> mediaId,
      Value<String> variant,
      Value<Uint8List> bytes,
      Value<int> byteSize,
      Value<DateTime> lastUsedAt,
      Value<int> rowid,
    });

class $$MediaBlobsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaBlobsTable> {
  $$MediaBlobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get variant => $composableBuilder(
    column: $table.variant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastUsedAt =>
      $composableBuilder(
        column: $table.lastUsedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$MediaBlobsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaBlobsTable> {
  $$MediaBlobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get variant => $composableBuilder(
    column: $table.variant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaBlobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaBlobsTable> {
  $$MediaBlobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get variant =>
      $composableBuilder(column: $table.variant, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get byteSize =>
      $composableBuilder(column: $table.byteSize, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get lastUsedAt =>
      $composableBuilder(
        column: $table.lastUsedAt,
        builder: (column) => column,
      );
}

class $$MediaBlobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaBlobsTable,
          MediaBlobRow,
          $$MediaBlobsTableFilterComposer,
          $$MediaBlobsTableOrderingComposer,
          $$MediaBlobsTableAnnotationComposer,
          $$MediaBlobsTableCreateCompanionBuilder,
          $$MediaBlobsTableUpdateCompanionBuilder,
          (
            MediaBlobRow,
            BaseReferences<_$AppDatabase, $MediaBlobsTable, MediaBlobRow>,
          ),
          MediaBlobRow,
          PrefetchHooks Function()
        > {
  $$MediaBlobsTableTableManager(_$AppDatabase db, $MediaBlobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaBlobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaBlobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaBlobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> mediaId = const Value.absent(),
                Value<String> variant = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<int> byteSize = const Value.absent(),
                Value<DateTime> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaBlobsCompanion(
                mediaId: mediaId,
                variant: variant,
                bytes: bytes,
                byteSize: byteSize,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String mediaId,
                required String variant,
                required Uint8List bytes,
                required int byteSize,
                required DateTime lastUsedAt,
                Value<int> rowid = const Value.absent(),
              }) => MediaBlobsCompanion.insert(
                mediaId: mediaId,
                variant: variant,
                bytes: bytes,
                byteSize: byteSize,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaBlobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaBlobsTable,
      MediaBlobRow,
      $$MediaBlobsTableFilterComposer,
      $$MediaBlobsTableOrderingComposer,
      $$MediaBlobsTableAnnotationComposer,
      $$MediaBlobsTableCreateCompanionBuilder,
      $$MediaBlobsTableUpdateCompanionBuilder,
      (
        MediaBlobRow,
        BaseReferences<_$AppDatabase, $MediaBlobsTable, MediaBlobRow>,
      ),
      MediaBlobRow,
      PrefetchHooks Function()
    >;
typedef $$MilestonesTableCreateCompanionBuilder =
    MilestonesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String coupleId,
      required String title,
      required String localDate,
      Value<String> recurrence,
      Value<String?> icon,
      Value<String?> color,
      Value<int> rowid,
    });
typedef $$MilestonesTableUpdateCompanionBuilder =
    MilestonesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> coupleId,
      Value<String> title,
      Value<String> localDate,
      Value<String> recurrence,
      Value<String?> icon,
      Value<String?> color,
      Value<int> rowid,
    });

class $$MilestonesTableFilterComposer
    extends Composer<_$AppDatabase, $MilestonesTable> {
  $$MilestonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<String, String, String> get localDate =>
      $composableBuilder(
        column: $table.localDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MilestonesTableOrderingComposer
    extends Composer<_$AppDatabase, $MilestonesTable> {
  $$MilestonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MilestonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MilestonesTable> {
  $$MilestonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<String, String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get recurrence => $composableBuilder(
    column: $table.recurrence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);
}

class $$MilestonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MilestonesTable,
          MilestoneRow,
          $$MilestonesTableFilterComposer,
          $$MilestonesTableOrderingComposer,
          $$MilestonesTableAnnotationComposer,
          $$MilestonesTableCreateCompanionBuilder,
          $$MilestonesTableUpdateCompanionBuilder,
          (
            MilestoneRow,
            BaseReferences<_$AppDatabase, $MilestonesTable, MilestoneRow>,
          ),
          MilestoneRow,
          PrefetchHooks Function()
        > {
  $$MilestonesTableTableManager(_$AppDatabase db, $MilestonesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MilestonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MilestonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MilestonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> coupleId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String> recurrence = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MilestonesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                title: title,
                localDate: localDate,
                recurrence: recurrence,
                icon: icon,
                color: color,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String coupleId,
                required String title,
                required String localDate,
                Value<String> recurrence = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MilestonesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                coupleId: coupleId,
                title: title,
                localDate: localDate,
                recurrence: recurrence,
                icon: icon,
                color: color,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MilestonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MilestonesTable,
      MilestoneRow,
      $$MilestonesTableFilterComposer,
      $$MilestonesTableOrderingComposer,
      $$MilestonesTableAnnotationComposer,
      $$MilestonesTableCreateCompanionBuilder,
      $$MilestonesTableUpdateCompanionBuilder,
      (
        MilestoneRow,
        BaseReferences<_$AppDatabase, $MilestonesTable, MilestoneRow>,
      ),
      MilestoneRow,
      PrefetchHooks Function()
    >;
typedef $$PerspectivesTableCreateCompanionBuilder =
    PerspectivesCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String dayId,
      required String coupleId,
      required String authorId,
      Value<String> body,
      Value<String?> bodyKey,
      Value<bool> ready,
      Value<bool> revealedEarly,
      Value<int> rowid,
    });
typedef $$PerspectivesTableUpdateCompanionBuilder =
    PerspectivesCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> dayId,
      Value<String> coupleId,
      Value<String> authorId,
      Value<String> body,
      Value<String?> bodyKey,
      Value<bool> ready,
      Value<bool> revealedEarly,
      Value<int> rowid,
    });

class $$PerspectivesTableFilterComposer
    extends Composer<_$AppDatabase, $PerspectivesTable> {
  $$PerspectivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ready => $composableBuilder(
    column: $table.ready,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get revealedEarly => $composableBuilder(
    column: $table.revealedEarly,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PerspectivesTableOrderingComposer
    extends Composer<_$AppDatabase, $PerspectivesTable> {
  $$PerspectivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayId => $composableBuilder(
    column: $table.dayId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyKey => $composableBuilder(
    column: $table.bodyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ready => $composableBuilder(
    column: $table.ready,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get revealedEarly => $composableBuilder(
    column: $table.revealedEarly,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PerspectivesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PerspectivesTable> {
  $$PerspectivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get dayId =>
      $composableBuilder(column: $table.dayId, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get bodyKey =>
      $composableBuilder(column: $table.bodyKey, builder: (column) => column);

  GeneratedColumn<bool> get ready =>
      $composableBuilder(column: $table.ready, builder: (column) => column);

  GeneratedColumn<bool> get revealedEarly => $composableBuilder(
    column: $table.revealedEarly,
    builder: (column) => column,
  );
}

class $$PerspectivesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PerspectivesTable,
          PerspectiveRow,
          $$PerspectivesTableFilterComposer,
          $$PerspectivesTableOrderingComposer,
          $$PerspectivesTableAnnotationComposer,
          $$PerspectivesTableCreateCompanionBuilder,
          $$PerspectivesTableUpdateCompanionBuilder,
          (
            PerspectiveRow,
            BaseReferences<_$AppDatabase, $PerspectivesTable, PerspectiveRow>,
          ),
          PerspectiveRow,
          PrefetchHooks Function()
        > {
  $$PerspectivesTableTableManager(_$AppDatabase db, $PerspectivesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PerspectivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PerspectivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PerspectivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> dayId = const Value.absent(),
                Value<String> coupleId = const Value.absent(),
                Value<String> authorId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> bodyKey = const Value.absent(),
                Value<bool> ready = const Value.absent(),
                Value<bool> revealedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerspectivesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                dayId: dayId,
                coupleId: coupleId,
                authorId: authorId,
                body: body,
                bodyKey: bodyKey,
                ready: ready,
                revealedEarly: revealedEarly,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String dayId,
                required String coupleId,
                required String authorId,
                Value<String> body = const Value.absent(),
                Value<String?> bodyKey = const Value.absent(),
                Value<bool> ready = const Value.absent(),
                Value<bool> revealedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerspectivesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                dayId: dayId,
                coupleId: coupleId,
                authorId: authorId,
                body: body,
                bodyKey: bodyKey,
                ready: ready,
                revealedEarly: revealedEarly,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PerspectivesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PerspectivesTable,
      PerspectiveRow,
      $$PerspectivesTableFilterComposer,
      $$PerspectivesTableOrderingComposer,
      $$PerspectivesTableAnnotationComposer,
      $$PerspectivesTableCreateCompanionBuilder,
      $$PerspectivesTableUpdateCompanionBuilder,
      (
        PerspectiveRow,
        BaseReferences<_$AppDatabase, $PerspectivesTable, PerspectiveRow>,
      ),
      PerspectiveRow,
      PrefetchHooks Function()
    >;
typedef $$SyncOperationsTableCreateCompanionBuilder =
    SyncOperationsCompanion Function({
      required String id,
      required String entityType,
      required String entityId,
      required String operation,
      Value<String?> payload,
      Value<int> attemptCount,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> nextAttemptAt,
      Value<String?> failure,
      Value<String?> accountId,
      Value<String?> coupleId,
      Value<int> rowid,
    });
typedef $$SyncOperationsTableUpdateCompanionBuilder =
    SyncOperationsCompanion Function({
      Value<String> id,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> operation,
      Value<String?> payload,
      Value<int> attemptCount,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> nextAttemptAt,
      Value<String?> failure,
      Value<String?> accountId,
      Value<String?> coupleId,
      Value<int> rowid,
    });

class $$SyncOperationsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOperationsTable> {
  $$SyncOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get nextAttemptAt =>
      $composableBuilder(
        column: $table.nextAttemptAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOperationsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOperationsTable> {
  $$SyncOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOperationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOperationsTable> {
  $$SyncOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get nextAttemptAt =>
      $composableBuilder(
        column: $table.nextAttemptAt,
        builder: (column) => column,
      );

  GeneratedColumn<String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);
}

class $$SyncOperationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOperationsTable,
          SyncOperationRow,
          $$SyncOperationsTableFilterComposer,
          $$SyncOperationsTableOrderingComposer,
          $$SyncOperationsTableAnnotationComposer,
          $$SyncOperationsTableCreateCompanionBuilder,
          $$SyncOperationsTableUpdateCompanionBuilder,
          (
            SyncOperationRow,
            BaseReferences<
              _$AppDatabase,
              $SyncOperationsTable,
              SyncOperationRow
            >,
          ),
          SyncOperationRow,
          PrefetchHooks Function()
        > {
  $$SyncOperationsTableTableManager(
    _$AppDatabase db,
    $SyncOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String?> payload = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> failure = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> coupleId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOperationsCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payload: payload,
                attemptCount: attemptCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                nextAttemptAt: nextAttemptAt,
                failure: failure,
                accountId: accountId,
                coupleId: coupleId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entityType,
                required String entityId,
                required String operation,
                Value<String?> payload = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> failure = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> coupleId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOperationsCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                operation: operation,
                payload: payload,
                attemptCount: attemptCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                nextAttemptAt: nextAttemptAt,
                failure: failure,
                accountId: accountId,
                coupleId: coupleId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOperationsTable,
      SyncOperationRow,
      $$SyncOperationsTableFilterComposer,
      $$SyncOperationsTableOrderingComposer,
      $$SyncOperationsTableAnnotationComposer,
      $$SyncOperationsTableCreateCompanionBuilder,
      $$SyncOperationsTableUpdateCompanionBuilder,
      (
        SyncOperationRow,
        BaseReferences<_$AppDatabase, $SyncOperationsTable, SyncOperationRow>,
      ),
      SyncOperationRow,
      PrefetchHooks Function()
    >;
typedef $$LocalSettingsTableCreateCompanionBuilder =
    LocalSettingsCompanion Function({
      required String id,
      Value<String> locale,
      Value<String> themeMode,
      Value<bool> discreet,
      Value<bool> welcomeSeen,
      required int viewYear,
      required int viewMonth,
      required int selectedDay,
      Value<String> notificationSettings,
      Value<String?> notificationTimezone,
      Value<bool> wifiOnlyUploads,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalSettingsTableUpdateCompanionBuilder =
    LocalSettingsCompanion Function({
      Value<String> id,
      Value<String> locale,
      Value<String> themeMode,
      Value<bool> discreet,
      Value<bool> welcomeSeen,
      Value<int> viewYear,
      Value<int> viewMonth,
      Value<int> selectedDay,
      Value<String> notificationSettings,
      Value<String?> notificationTimezone,
      Value<bool> wifiOnlyUploads,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get discreet => $composableBuilder(
    column: $table.discreet,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get welcomeSeen => $composableBuilder(
    column: $table.welcomeSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get viewYear => $composableBuilder(
    column: $table.viewYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get viewMonth => $composableBuilder(
    column: $table.viewMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selectedDay => $composableBuilder(
    column: $table.selectedDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationSettings => $composableBuilder(
    column: $table.notificationSettings,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notificationTimezone => $composableBuilder(
    column: $table.notificationTimezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wifiOnlyUploads => $composableBuilder(
    column: $table.wifiOnlyUploads,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$LocalSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get discreet => $composableBuilder(
    column: $table.discreet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get welcomeSeen => $composableBuilder(
    column: $table.welcomeSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get viewYear => $composableBuilder(
    column: $table.viewYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get viewMonth => $composableBuilder(
    column: $table.viewMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selectedDay => $composableBuilder(
    column: $table.selectedDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationSettings => $composableBuilder(
    column: $table.notificationSettings,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notificationTimezone => $composableBuilder(
    column: $table.notificationTimezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wifiOnlyUploads => $composableBuilder(
    column: $table.wifiOnlyUploads,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<bool> get discreet =>
      $composableBuilder(column: $table.discreet, builder: (column) => column);

  GeneratedColumn<bool> get welcomeSeen => $composableBuilder(
    column: $table.welcomeSeen,
    builder: (column) => column,
  );

  GeneratedColumn<int> get viewYear =>
      $composableBuilder(column: $table.viewYear, builder: (column) => column);

  GeneratedColumn<int> get viewMonth =>
      $composableBuilder(column: $table.viewMonth, builder: (column) => column);

  GeneratedColumn<int> get selectedDay => $composableBuilder(
    column: $table.selectedDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationSettings => $composableBuilder(
    column: $table.notificationSettings,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notificationTimezone => $composableBuilder(
    column: $table.notificationTimezone,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wifiOnlyUploads => $composableBuilder(
    column: $table.wifiOnlyUploads,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSettingsTable,
          LocalSettingsRow,
          $$LocalSettingsTableFilterComposer,
          $$LocalSettingsTableOrderingComposer,
          $$LocalSettingsTableAnnotationComposer,
          $$LocalSettingsTableCreateCompanionBuilder,
          $$LocalSettingsTableUpdateCompanionBuilder,
          (
            LocalSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $LocalSettingsTable,
              LocalSettingsRow
            >,
          ),
          LocalSettingsRow,
          PrefetchHooks Function()
        > {
  $$LocalSettingsTableTableManager(_$AppDatabase db, $LocalSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<bool> discreet = const Value.absent(),
                Value<bool> welcomeSeen = const Value.absent(),
                Value<int> viewYear = const Value.absent(),
                Value<int> viewMonth = const Value.absent(),
                Value<int> selectedDay = const Value.absent(),
                Value<String> notificationSettings = const Value.absent(),
                Value<String?> notificationTimezone = const Value.absent(),
                Value<bool> wifiOnlyUploads = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSettingsCompanion(
                id: id,
                locale: locale,
                themeMode: themeMode,
                discreet: discreet,
                welcomeSeen: welcomeSeen,
                viewYear: viewYear,
                viewMonth: viewMonth,
                selectedDay: selectedDay,
                notificationSettings: notificationSettings,
                notificationTimezone: notificationTimezone,
                wifiOnlyUploads: wifiOnlyUploads,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> locale = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<bool> discreet = const Value.absent(),
                Value<bool> welcomeSeen = const Value.absent(),
                required int viewYear,
                required int viewMonth,
                required int selectedDay,
                Value<String> notificationSettings = const Value.absent(),
                Value<String?> notificationTimezone = const Value.absent(),
                Value<bool> wifiOnlyUploads = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalSettingsCompanion.insert(
                id: id,
                locale: locale,
                themeMode: themeMode,
                discreet: discreet,
                welcomeSeen: welcomeSeen,
                viewYear: viewYear,
                viewMonth: viewMonth,
                selectedDay: selectedDay,
                notificationSettings: notificationSettings,
                notificationTimezone: notificationTimezone,
                wifiOnlyUploads: wifiOnlyUploads,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSettingsTable,
      LocalSettingsRow,
      $$LocalSettingsTableFilterComposer,
      $$LocalSettingsTableOrderingComposer,
      $$LocalSettingsTableAnnotationComposer,
      $$LocalSettingsTableCreateCompanionBuilder,
      $$LocalSettingsTableUpdateCompanionBuilder,
      (
        LocalSettingsRow,
        BaseReferences<_$AppDatabase, $LocalSettingsTable, LocalSettingsRow>,
      ),
      LocalSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$OpenedCapsulesTableCreateCompanionBuilder =
    OpenedCapsulesCompanion Function({
      required String entryId,
      required DateTime openedAt,
      Value<int> rowid,
    });
typedef $$OpenedCapsulesTableUpdateCompanionBuilder =
    OpenedCapsulesCompanion Function({
      Value<String> entryId,
      Value<DateTime> openedAt,
      Value<int> rowid,
    });

class $$OpenedCapsulesTableFilterComposer
    extends Composer<_$AppDatabase, $OpenedCapsulesTable> {
  $$OpenedCapsulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get openedAt =>
      $composableBuilder(
        column: $table.openedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$OpenedCapsulesTableOrderingComposer
    extends Composer<_$AppDatabase, $OpenedCapsulesTable> {
  $$OpenedCapsulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OpenedCapsulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OpenedCapsulesTable> {
  $$OpenedCapsulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);
}

class $$OpenedCapsulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpenedCapsulesTable,
          OpenedCapsuleRow,
          $$OpenedCapsulesTableFilterComposer,
          $$OpenedCapsulesTableOrderingComposer,
          $$OpenedCapsulesTableAnnotationComposer,
          $$OpenedCapsulesTableCreateCompanionBuilder,
          $$OpenedCapsulesTableUpdateCompanionBuilder,
          (
            OpenedCapsuleRow,
            BaseReferences<
              _$AppDatabase,
              $OpenedCapsulesTable,
              OpenedCapsuleRow
            >,
          ),
          OpenedCapsuleRow,
          PrefetchHooks Function()
        > {
  $$OpenedCapsulesTableTableManager(
    _$AppDatabase db,
    $OpenedCapsulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpenedCapsulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpenedCapsulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpenedCapsulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenedCapsulesCompanion(
                entryId: entryId,
                openedAt: openedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required DateTime openedAt,
                Value<int> rowid = const Value.absent(),
              }) => OpenedCapsulesCompanion.insert(
                entryId: entryId,
                openedAt: openedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OpenedCapsulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpenedCapsulesTable,
      OpenedCapsuleRow,
      $$OpenedCapsulesTableFilterComposer,
      $$OpenedCapsulesTableOrderingComposer,
      $$OpenedCapsulesTableAnnotationComposer,
      $$OpenedCapsulesTableCreateCompanionBuilder,
      $$OpenedCapsulesTableUpdateCompanionBuilder,
      (
        OpenedCapsuleRow,
        BaseReferences<_$AppDatabase, $OpenedCapsulesTable, OpenedCapsuleRow>,
      ),
      OpenedCapsuleRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableCreateCompanionBuilder =
    SyncCursorsCompanion Function({
      required String scope,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SyncCursorsTableUpdateCompanionBuilder =
    SyncCursorsCompanion Function({
      Value<String> scope,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$SyncCursorsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCursorsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCursorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncCursorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncCursorsTable,
          SyncCursorRow,
          $$SyncCursorsTableFilterComposer,
          $$SyncCursorsTableOrderingComposer,
          $$SyncCursorsTableAnnotationComposer,
          $$SyncCursorsTableCreateCompanionBuilder,
          $$SyncCursorsTableUpdateCompanionBuilder,
          (
            SyncCursorRow,
            BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursorRow>,
          ),
          SyncCursorRow,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableManager(_$AppDatabase db, $SyncCursorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCursorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCursorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCursorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion(
                scope: scope,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion.insert(
                scope: scope,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCursorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncCursorsTable,
      SyncCursorRow,
      $$SyncCursorsTableFilterComposer,
      $$SyncCursorsTableOrderingComposer,
      $$SyncCursorsTableAnnotationComposer,
      $$SyncCursorsTableCreateCompanionBuilder,
      $$SyncCursorsTableUpdateCompanionBuilder,
      (
        SyncCursorRow,
        BaseReferences<_$AppDatabase, $SyncCursorsTable, SyncCursorRow>,
      ),
      SyncCursorRow,
      PrefetchHooks Function()
    >;
typedef $$SyncAccountsTableCreateCompanionBuilder =
    SyncAccountsCompanion Function({
      required String id,
      required String userId,
      Value<String?> coupleId,
      Value<int> rowid,
    });
typedef $$SyncAccountsTableUpdateCompanionBuilder =
    SyncAccountsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String?> coupleId,
      Value<int> rowid,
    });

class $$SyncAccountsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncAccountsTable> {
  $$SyncAccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncAccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncAccountsTable> {
  $$SyncAccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coupleId => $composableBuilder(
    column: $table.coupleId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncAccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncAccountsTable> {
  $$SyncAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get coupleId =>
      $composableBuilder(column: $table.coupleId, builder: (column) => column);
}

class $$SyncAccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncAccountsTable,
          SyncAccountRow,
          $$SyncAccountsTableFilterComposer,
          $$SyncAccountsTableOrderingComposer,
          $$SyncAccountsTableAnnotationComposer,
          $$SyncAccountsTableCreateCompanionBuilder,
          $$SyncAccountsTableUpdateCompanionBuilder,
          (
            SyncAccountRow,
            BaseReferences<_$AppDatabase, $SyncAccountsTable, SyncAccountRow>,
          ),
          SyncAccountRow,
          PrefetchHooks Function()
        > {
  $$SyncAccountsTableTableManager(_$AppDatabase db, $SyncAccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncAccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> coupleId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncAccountsCompanion(
                id: id,
                userId: userId,
                coupleId: coupleId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<String?> coupleId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncAccountsCompanion.insert(
                id: id,
                userId: userId,
                coupleId: coupleId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncAccountsTable,
      SyncAccountRow,
      $$SyncAccountsTableFilterComposer,
      $$SyncAccountsTableOrderingComposer,
      $$SyncAccountsTableAnnotationComposer,
      $$SyncAccountsTableCreateCompanionBuilder,
      $$SyncAccountsTableUpdateCompanionBuilder,
      (
        SyncAccountRow,
        BaseReferences<_$AppDatabase, $SyncAccountsTable, SyncAccountRow>,
      ),
      SyncAccountRow,
      PrefetchHooks Function()
    >;
typedef $$SyncRevisionsTableCreateCompanionBuilder =
    SyncRevisionsCompanion Function({
      required String entityType,
      required String entityId,
      required int revision,
      Value<int> rowid,
    });
typedef $$SyncRevisionsTableUpdateCompanionBuilder =
    SyncRevisionsCompanion Function({
      Value<String> entityType,
      Value<String> entityId,
      Value<int> revision,
      Value<int> rowid,
    });

class $$SyncRevisionsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncRevisionsTable> {
  $$SyncRevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncRevisionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncRevisionsTable> {
  $$SyncRevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncRevisionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncRevisionsTable> {
  $$SyncRevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);
}

class $$SyncRevisionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncRevisionsTable,
          SyncRevisionRow,
          $$SyncRevisionsTableFilterComposer,
          $$SyncRevisionsTableOrderingComposer,
          $$SyncRevisionsTableAnnotationComposer,
          $$SyncRevisionsTableCreateCompanionBuilder,
          $$SyncRevisionsTableUpdateCompanionBuilder,
          (
            SyncRevisionRow,
            BaseReferences<_$AppDatabase, $SyncRevisionsTable, SyncRevisionRow>,
          ),
          SyncRevisionRow,
          PrefetchHooks Function()
        > {
  $$SyncRevisionsTableTableManager(_$AppDatabase db, $SyncRevisionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncRevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncRevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncRevisionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncRevisionsCompanion(
                entityType: entityType,
                entityId: entityId,
                revision: revision,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entityType,
                required String entityId,
                required int revision,
                Value<int> rowid = const Value.absent(),
              }) => SyncRevisionsCompanion.insert(
                entityType: entityType,
                entityId: entityId,
                revision: revision,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncRevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncRevisionsTable,
      SyncRevisionRow,
      $$SyncRevisionsTableFilterComposer,
      $$SyncRevisionsTableOrderingComposer,
      $$SyncRevisionsTableAnnotationComposer,
      $$SyncRevisionsTableCreateCompanionBuilder,
      $$SyncRevisionsTableUpdateCompanionBuilder,
      (
        SyncRevisionRow,
        BaseReferences<_$AppDatabase, $SyncRevisionsTable, SyncRevisionRow>,
      ),
      SyncRevisionRow,
      PrefetchHooks Function()
    >;
typedef $$TextVersionsTableCreateCompanionBuilder =
    TextVersionsCompanion Function({
      required String id,
      required String entityType,
      required String entityId,
      required String kind,
      Value<String> title,
      Value<String> body,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$TextVersionsTableUpdateCompanionBuilder =
    TextVersionsCompanion Function({
      Value<String> id,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> kind,
      Value<String> title,
      Value<String> body,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$TextVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $TextVersionsTable> {
  $$TextVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TextVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TextVersionsTable> {
  $$TextVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TextVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TextVersionsTable> {
  $$TextVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TextVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TextVersionsTable,
          TextVersionRow,
          $$TextVersionsTableFilterComposer,
          $$TextVersionsTableOrderingComposer,
          $$TextVersionsTableAnnotationComposer,
          $$TextVersionsTableCreateCompanionBuilder,
          $$TextVersionsTableUpdateCompanionBuilder,
          (
            TextVersionRow,
            BaseReferences<_$AppDatabase, $TextVersionsTable, TextVersionRow>,
          ),
          TextVersionRow,
          PrefetchHooks Function()
        > {
  $$TextVersionsTableTableManager(_$AppDatabase db, $TextVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TextVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TextVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TextVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TextVersionsCompanion(
                id: id,
                entityType: entityType,
                entityId: entityId,
                kind: kind,
                title: title,
                body: body,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entityType,
                required String entityId,
                required String kind,
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TextVersionsCompanion.insert(
                id: id,
                entityType: entityType,
                entityId: entityId,
                kind: kind,
                title: title,
                body: body,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TextVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TextVersionsTable,
      TextVersionRow,
      $$TextVersionsTableFilterComposer,
      $$TextVersionsTableOrderingComposer,
      $$TextVersionsTableAnnotationComposer,
      $$TextVersionsTableCreateCompanionBuilder,
      $$TextVersionsTableUpdateCompanionBuilder,
      (
        TextVersionRow,
        BaseReferences<_$AppDatabase, $TextVersionsTable, TextVersionRow>,
      ),
      TextVersionRow,
      PrefetchHooks Function()
    >;
typedef $$CommentsTableCreateCompanionBuilder =
    CommentsCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String entryId,
      required String authorId,
      required String body,
      Value<bool> wasPushed,
      Value<int> rowid,
    });
typedef $$CommentsTableUpdateCompanionBuilder =
    CommentsCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> entryId,
      Value<String> authorId,
      Value<String> body,
      Value<bool> wasPushed,
      Value<int> rowid,
    });

class $$CommentsTableFilterComposer
    extends Composer<_$AppDatabase, $CommentsTable> {
  $$CommentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CommentsTableOrderingComposer
    extends Composer<_$AppDatabase, $CommentsTable> {
  $$CommentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CommentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CommentsTable> {
  $$CommentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get wasPushed =>
      $composableBuilder(column: $table.wasPushed, builder: (column) => column);
}

class $$CommentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CommentsTable,
          CommentRow,
          $$CommentsTableFilterComposer,
          $$CommentsTableOrderingComposer,
          $$CommentsTableAnnotationComposer,
          $$CommentsTableCreateCompanionBuilder,
          $$CommentsTableUpdateCompanionBuilder,
          (
            CommentRow,
            BaseReferences<_$AppDatabase, $CommentsTable, CommentRow>,
          ),
          CommentRow,
          PrefetchHooks Function()
        > {
  $$CommentsTableTableManager(_$AppDatabase db, $CommentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CommentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CommentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CommentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> authorId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CommentsCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                entryId: entryId,
                authorId: authorId,
                body: body,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String entryId,
                required String authorId,
                required String body,
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CommentsCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                entryId: entryId,
                authorId: authorId,
                body: body,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CommentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CommentsTable,
      CommentRow,
      $$CommentsTableFilterComposer,
      $$CommentsTableOrderingComposer,
      $$CommentsTableAnnotationComposer,
      $$CommentsTableCreateCompanionBuilder,
      $$CommentsTableUpdateCompanionBuilder,
      (CommentRow, BaseReferences<_$AppDatabase, $CommentsTable, CommentRow>),
      CommentRow,
      PrefetchHooks Function()
    >;
typedef $$ReactionsTableCreateCompanionBuilder =
    ReactionsCompanion Function({
      required String entryId,
      required String authorId,
      required DateTime createdAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $$ReactionsTableUpdateCompanionBuilder =
    ReactionsCompanion Function({
      Value<String> entryId,
      Value<String> authorId,
      Value<DateTime> createdAt,
      Value<String> syncState,
      Value<int> rowid,
    });

class $$ReactionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReactionsTable> {
  $$ReactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);
}

class $$ReactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReactionsTable,
          ReactionRow,
          $$ReactionsTableFilterComposer,
          $$ReactionsTableOrderingComposer,
          $$ReactionsTableAnnotationComposer,
          $$ReactionsTableCreateCompanionBuilder,
          $$ReactionsTableUpdateCompanionBuilder,
          (
            ReactionRow,
            BaseReferences<_$AppDatabase, $ReactionsTable, ReactionRow>,
          ),
          ReactionRow,
          PrefetchHooks Function()
        > {
  $$ReactionsTableTableManager(_$AppDatabase db, $ReactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> authorId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReactionsCompanion(
                entryId: entryId,
                authorId: authorId,
                createdAt: createdAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String authorId,
                required DateTime createdAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReactionsCompanion.insert(
                entryId: entryId,
                authorId: authorId,
                createdAt: createdAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReactionsTable,
      ReactionRow,
      $$ReactionsTableFilterComposer,
      $$ReactionsTableOrderingComposer,
      $$ReactionsTableAnnotationComposer,
      $$ReactionsTableCreateCompanionBuilder,
      $$ReactionsTableUpdateCompanionBuilder,
      (
        ReactionRow,
        BaseReferences<_$AppDatabase, $ReactionsTable, ReactionRow>,
      ),
      ReactionRow,
      PrefetchHooks Function()
    >;
typedef $$DateIdeasTableCreateCompanionBuilder =
    DateIdeasCompanion Function({
      required String id,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      required String title,
      required String details,
      required String status,
      Value<String?> plannedDate,
      Value<bool> wasPushed,
      Value<int> rowid,
    });
typedef $$DateIdeasTableUpdateCompanionBuilder =
    DateIdeasCompanion Function({
      Value<String> id,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> revision,
      Value<DateTime?> deletedAt,
      Value<String> syncState,
      Value<String> title,
      Value<String> details,
      Value<String> status,
      Value<String?> plannedDate,
      Value<bool> wasPushed,
      Value<int> rowid,
    });

class $$DateIdeasTableFilterComposer
    extends Composer<_$AppDatabase, $DateIdeasTable> {
  $$DateIdeasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DateIdeasTableOrderingComposer
    extends Composer<_$AppDatabase, $DateIdeasTable> {
  $$DateIdeasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasPushed => $composableBuilder(
    column: $table.wasPushed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DateIdeasTableAnnotationComposer
    extends Composer<_$AppDatabase, $DateIdeasTable> {
  $$DateIdeasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get plannedDate => $composableBuilder(
    column: $table.plannedDate,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wasPushed =>
      $composableBuilder(column: $table.wasPushed, builder: (column) => column);
}

class $$DateIdeasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DateIdeasTable,
          DateIdeaRow,
          $$DateIdeasTableFilterComposer,
          $$DateIdeasTableOrderingComposer,
          $$DateIdeasTableAnnotationComposer,
          $$DateIdeasTableCreateCompanionBuilder,
          $$DateIdeasTableUpdateCompanionBuilder,
          (
            DateIdeaRow,
            BaseReferences<_$AppDatabase, $DateIdeasTable, DateIdeaRow>,
          ),
          DateIdeaRow,
          PrefetchHooks Function()
        > {
  $$DateIdeasTableTableManager(_$AppDatabase db, $DateIdeasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DateIdeasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DateIdeasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DateIdeasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> details = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> plannedDate = const Value.absent(),
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DateIdeasCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                title: title,
                details: details,
                status: status,
                plannedDate: plannedDate,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> revision = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                required String title,
                required String details,
                required String status,
                Value<String?> plannedDate = const Value.absent(),
                Value<bool> wasPushed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DateIdeasCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                revision: revision,
                deletedAt: deletedAt,
                syncState: syncState,
                title: title,
                details: details,
                status: status,
                plannedDate: plannedDate,
                wasPushed: wasPushed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DateIdeasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DateIdeasTable,
      DateIdeaRow,
      $$DateIdeasTableFilterComposer,
      $$DateIdeasTableOrderingComposer,
      $$DateIdeasTableAnnotationComposer,
      $$DateIdeasTableCreateCompanionBuilder,
      $$DateIdeasTableUpdateCompanionBuilder,
      (
        DateIdeaRow,
        BaseReferences<_$AppDatabase, $DateIdeasTable, DateIdeaRow>,
      ),
      DateIdeaRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$CouplesTableTableManager get couples =>
      $$CouplesTableTableManager(_db, _db.couples);
  $$DayPagesTableTableManager get dayPages =>
      $$DayPagesTableTableManager(_db, _db.dayPages);
  $$MemoryEntriesTableTableManager get memoryEntries =>
      $$MemoryEntriesTableTableManager(_db, _db.memoryEntries);
  $$EntryBodiesTableTableManager get entryBodies =>
      $$EntryBodiesTableTableManager(_db, _db.entryBodies);
  $$MediaAttachmentsTableTableManager get mediaAttachments =>
      $$MediaAttachmentsTableTableManager(_db, _db.mediaAttachments);
  $$MediaBlobsTableTableManager get mediaBlobs =>
      $$MediaBlobsTableTableManager(_db, _db.mediaBlobs);
  $$MilestonesTableTableManager get milestones =>
      $$MilestonesTableTableManager(_db, _db.milestones);
  $$PerspectivesTableTableManager get perspectives =>
      $$PerspectivesTableTableManager(_db, _db.perspectives);
  $$SyncOperationsTableTableManager get syncOperations =>
      $$SyncOperationsTableTableManager(_db, _db.syncOperations);
  $$LocalSettingsTableTableManager get localSettings =>
      $$LocalSettingsTableTableManager(_db, _db.localSettings);
  $$OpenedCapsulesTableTableManager get openedCapsules =>
      $$OpenedCapsulesTableTableManager(_db, _db.openedCapsules);
  $$SyncCursorsTableTableManager get syncCursors =>
      $$SyncCursorsTableTableManager(_db, _db.syncCursors);
  $$SyncAccountsTableTableManager get syncAccounts =>
      $$SyncAccountsTableTableManager(_db, _db.syncAccounts);
  $$SyncRevisionsTableTableManager get syncRevisions =>
      $$SyncRevisionsTableTableManager(_db, _db.syncRevisions);
  $$TextVersionsTableTableManager get textVersions =>
      $$TextVersionsTableTableManager(_db, _db.textVersions);
  $$CommentsTableTableManager get comments =>
      $$CommentsTableTableManager(_db, _db.comments);
  $$ReactionsTableTableManager get reactions =>
      $$ReactionsTableTableManager(_db, _db.reactions);
  $$DateIdeasTableTableManager get dateIdeas =>
      $$DateIdeasTableTableManager(_db, _db.dateIdeas);
}
