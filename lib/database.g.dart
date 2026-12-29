// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  @override
  late final GeneratedColumn<int> slot = GeneratedColumn<int>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [slot, id];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Profile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slot};
  @override
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class Profile extends DataClass implements Insertable<Profile> {
  final int slot;
  final String id;
  const Profile({required this.slot, required this.id});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot'] = Variable<int>(slot);
    map['id'] = Variable<String>(id);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(slot: Value(slot), id: Value(id));
  }

  factory Profile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      slot: serializer.fromJson<int>(json['slot']),
      id: serializer.fromJson<String>(json['id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slot': serializer.toJson<int>(slot),
      'id': serializer.toJson<String>(id),
    };
  }

  Profile copyWith({int? slot, String? id}) =>
      Profile(slot: slot ?? this.slot, id: id ?? this.id);
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      slot: data.slot.present ? data.slot.value : this.slot,
      id: data.id.present ? data.id.value : this.id,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('slot: $slot, ')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slot, id);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile && other.slot == this.slot && other.id == this.id);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<int> slot;
  final Value<String> id;
  const ProfilesCompanion({
    this.slot = const Value.absent(),
    this.id = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.slot = const Value.absent(),
    required String id,
  }) : id = Value(id);
  static Insertable<Profile> custom({
    Expression<int>? slot,
    Expression<String>? id,
  }) {
    return RawValuesInsertable({
      if (slot != null) 'slot': slot,
      if (id != null) 'id': id,
    });
  }

  ProfilesCompanion copyWith({Value<int>? slot, Value<String>? id}) {
    return ProfilesCompanion(slot: slot ?? this.slot, id: id ?? this.id);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slot.present) {
      map['slot'] = Variable<int>(slot.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('slot: $slot, ')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }
}

class $ResultsTable extends Results with TableInfo<$ResultsTable, Result> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES profiles (id)',
    ),
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GameMode, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GameMode>($ResultsTable.$convertermode);
  static const VerificationMeta _startPointsMeta = const VerificationMeta(
    'startPoints',
  );
  @override
  late final GeneratedColumn<int> startPoints = GeneratedColumn<int>(
    'start_points',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _doubleInMeta = const VerificationMeta(
    'doubleIn',
  );
  @override
  late final GeneratedColumn<bool> doubleIn = GeneratedColumn<bool>(
    'double_in',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("double_in" IN (0, 1))',
    ),
  );
  static const VerificationMeta _doubleOutMeta = const VerificationMeta(
    'doubleOut',
  );
  @override
  late final GeneratedColumn<bool> doubleOut = GeneratedColumn<bool>(
    'double_out',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("double_out" IN (0, 1))',
    ),
  );
  static const VerificationMeta _playerCountMeta = const VerificationMeta(
    'playerCount',
  );
  @override
  late final GeneratedColumn<int> playerCount = GeneratedColumn<int>(
    'player_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placementMeta = const VerificationMeta(
    'placement',
  );
  @override
  late final GeneratedColumn<int> placement = GeneratedColumn<int>(
    'placement',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roundsMeta = const VerificationMeta('rounds');
  @override
  late final GeneratedColumn<int> rounds = GeneratedColumn<int>(
    'rounds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cricketRoundLimitMeta = const VerificationMeta(
    'cricketRoundLimit',
  );
  @override
  late final GeneratedColumn<int> cricketRoundLimit = GeneratedColumn<int>(
    'cricket_round_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GameOutcome, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GameOutcome>($ResultsTable.$converteroutcome);
  @override
  late final GeneratedColumnWithTypeConverter<CaptureMethod, String>
  captureMethod = GeneratedColumn<String>(
    'capture_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CaptureMethod>($ResultsTable.$convertercaptureMethod);
  static const VerificationMeta _machineTypeMeta = const VerificationMeta(
    'machineType',
  );
  @override
  late final GeneratedColumn<String> machineType = GeneratedColumn<String>(
    'machine_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    profileId,
    playedAt,
    mode,
    startPoints,
    doubleIn,
    doubleOut,
    playerCount,
    placement,
    rounds,
    cricketRoundLimit,
    outcome,
    captureMethod,
    machineType,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'results';
  @override
  VerificationContext validateIntegrity(
    Insertable<Result> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('start_points')) {
      context.handle(
        _startPointsMeta,
        startPoints.isAcceptableOrUnknown(
          data['start_points']!,
          _startPointsMeta,
        ),
      );
    }
    if (data.containsKey('double_in')) {
      context.handle(
        _doubleInMeta,
        doubleIn.isAcceptableOrUnknown(data['double_in']!, _doubleInMeta),
      );
    }
    if (data.containsKey('double_out')) {
      context.handle(
        _doubleOutMeta,
        doubleOut.isAcceptableOrUnknown(data['double_out']!, _doubleOutMeta),
      );
    }
    if (data.containsKey('player_count')) {
      context.handle(
        _playerCountMeta,
        playerCount.isAcceptableOrUnknown(
          data['player_count']!,
          _playerCountMeta,
        ),
      );
    }
    if (data.containsKey('placement')) {
      context.handle(
        _placementMeta,
        placement.isAcceptableOrUnknown(data['placement']!, _placementMeta),
      );
    }
    if (data.containsKey('rounds')) {
      context.handle(
        _roundsMeta,
        rounds.isAcceptableOrUnknown(data['rounds']!, _roundsMeta),
      );
    }
    if (data.containsKey('cricket_round_limit')) {
      context.handle(
        _cricketRoundLimitMeta,
        cricketRoundLimit.isAcceptableOrUnknown(
          data['cricket_round_limit']!,
          _cricketRoundLimitMeta,
        ),
      );
    }
    if (data.containsKey('machine_type')) {
      context.handle(
        _machineTypeMeta,
        machineType.isAcceptableOrUnknown(
          data['machine_type']!,
          _machineTypeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Result map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Result(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}played_at'],
      )!,
      mode: $ResultsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        )!,
      ),
      startPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_points'],
      ),
      doubleIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}double_in'],
      ),
      doubleOut: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}double_out'],
      ),
      playerCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}player_count'],
      ),
      placement: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}placement'],
      ),
      rounds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rounds'],
      ),
      cricketRoundLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cricket_round_limit'],
      ),
      outcome: $ResultsTable.$converteroutcome.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        )!,
      ),
      captureMethod: $ResultsTable.$convertercaptureMethod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}capture_method'],
        )!,
      ),
      machineType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_type'],
      ),
    );
  }

  @override
  $ResultsTable createAlias(String alias) {
    return $ResultsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GameMode, String, String> $convertermode =
      const EnumNameConverter<GameMode>(GameMode.values);
  static JsonTypeConverter2<GameOutcome, String, String> $converteroutcome =
      const EnumNameConverter<GameOutcome>(GameOutcome.values);
  static JsonTypeConverter2<CaptureMethod, String, String>
  $convertercaptureMethod = const EnumNameConverter<CaptureMethod>(
    CaptureMethod.values,
  );
}

class Result extends DataClass implements Insertable<Result> {
  final String id;
  final String profileId;
  final DateTime playedAt;
  final GameMode mode;
  final int? startPoints;
  final bool? doubleIn;
  final bool? doubleOut;
  final int? playerCount;
  final int? placement;
  final int? rounds;
  final int? cricketRoundLimit;
  final GameOutcome outcome;
  final CaptureMethod captureMethod;
  final String? machineType;
  const Result({
    required this.id,
    required this.profileId,
    required this.playedAt,
    required this.mode,
    this.startPoints,
    this.doubleIn,
    this.doubleOut,
    this.playerCount,
    this.placement,
    this.rounds,
    this.cricketRoundLimit,
    required this.outcome,
    required this.captureMethod,
    this.machineType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['profile_id'] = Variable<String>(profileId);
    map['played_at'] = Variable<DateTime>(playedAt);
    {
      map['mode'] = Variable<String>($ResultsTable.$convertermode.toSql(mode));
    }
    if (!nullToAbsent || startPoints != null) {
      map['start_points'] = Variable<int>(startPoints);
    }
    if (!nullToAbsent || doubleIn != null) {
      map['double_in'] = Variable<bool>(doubleIn);
    }
    if (!nullToAbsent || doubleOut != null) {
      map['double_out'] = Variable<bool>(doubleOut);
    }
    if (!nullToAbsent || playerCount != null) {
      map['player_count'] = Variable<int>(playerCount);
    }
    if (!nullToAbsent || placement != null) {
      map['placement'] = Variable<int>(placement);
    }
    if (!nullToAbsent || rounds != null) {
      map['rounds'] = Variable<int>(rounds);
    }
    if (!nullToAbsent || cricketRoundLimit != null) {
      map['cricket_round_limit'] = Variable<int>(cricketRoundLimit);
    }
    {
      map['outcome'] = Variable<String>(
        $ResultsTable.$converteroutcome.toSql(outcome),
      );
    }
    {
      map['capture_method'] = Variable<String>(
        $ResultsTable.$convertercaptureMethod.toSql(captureMethod),
      );
    }
    if (!nullToAbsent || machineType != null) {
      map['machine_type'] = Variable<String>(machineType);
    }
    return map;
  }

  ResultsCompanion toCompanion(bool nullToAbsent) {
    return ResultsCompanion(
      id: Value(id),
      profileId: Value(profileId),
      playedAt: Value(playedAt),
      mode: Value(mode),
      startPoints: startPoints == null && nullToAbsent
          ? const Value.absent()
          : Value(startPoints),
      doubleIn: doubleIn == null && nullToAbsent
          ? const Value.absent()
          : Value(doubleIn),
      doubleOut: doubleOut == null && nullToAbsent
          ? const Value.absent()
          : Value(doubleOut),
      playerCount: playerCount == null && nullToAbsent
          ? const Value.absent()
          : Value(playerCount),
      placement: placement == null && nullToAbsent
          ? const Value.absent()
          : Value(placement),
      rounds: rounds == null && nullToAbsent
          ? const Value.absent()
          : Value(rounds),
      cricketRoundLimit: cricketRoundLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(cricketRoundLimit),
      outcome: Value(outcome),
      captureMethod: Value(captureMethod),
      machineType: machineType == null && nullToAbsent
          ? const Value.absent()
          : Value(machineType),
    );
  }

  factory Result.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Result(
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String>(json['profileId']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      mode: $ResultsTable.$convertermode.fromJson(
        serializer.fromJson<String>(json['mode']),
      ),
      startPoints: serializer.fromJson<int?>(json['startPoints']),
      doubleIn: serializer.fromJson<bool?>(json['doubleIn']),
      doubleOut: serializer.fromJson<bool?>(json['doubleOut']),
      playerCount: serializer.fromJson<int?>(json['playerCount']),
      placement: serializer.fromJson<int?>(json['placement']),
      rounds: serializer.fromJson<int?>(json['rounds']),
      cricketRoundLimit: serializer.fromJson<int?>(json['cricketRoundLimit']),
      outcome: $ResultsTable.$converteroutcome.fromJson(
        serializer.fromJson<String>(json['outcome']),
      ),
      captureMethod: $ResultsTable.$convertercaptureMethod.fromJson(
        serializer.fromJson<String>(json['captureMethod']),
      ),
      machineType: serializer.fromJson<String?>(json['machineType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String>(profileId),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'mode': serializer.toJson<String>(
        $ResultsTable.$convertermode.toJson(mode),
      ),
      'startPoints': serializer.toJson<int?>(startPoints),
      'doubleIn': serializer.toJson<bool?>(doubleIn),
      'doubleOut': serializer.toJson<bool?>(doubleOut),
      'playerCount': serializer.toJson<int?>(playerCount),
      'placement': serializer.toJson<int?>(placement),
      'rounds': serializer.toJson<int?>(rounds),
      'cricketRoundLimit': serializer.toJson<int?>(cricketRoundLimit),
      'outcome': serializer.toJson<String>(
        $ResultsTable.$converteroutcome.toJson(outcome),
      ),
      'captureMethod': serializer.toJson<String>(
        $ResultsTable.$convertercaptureMethod.toJson(captureMethod),
      ),
      'machineType': serializer.toJson<String?>(machineType),
    };
  }

  Result copyWith({
    String? id,
    String? profileId,
    DateTime? playedAt,
    GameMode? mode,
    Value<int?> startPoints = const Value.absent(),
    Value<bool?> doubleIn = const Value.absent(),
    Value<bool?> doubleOut = const Value.absent(),
    Value<int?> playerCount = const Value.absent(),
    Value<int?> placement = const Value.absent(),
    Value<int?> rounds = const Value.absent(),
    Value<int?> cricketRoundLimit = const Value.absent(),
    GameOutcome? outcome,
    CaptureMethod? captureMethod,
    Value<String?> machineType = const Value.absent(),
  }) => Result(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    playedAt: playedAt ?? this.playedAt,
    mode: mode ?? this.mode,
    startPoints: startPoints.present ? startPoints.value : this.startPoints,
    doubleIn: doubleIn.present ? doubleIn.value : this.doubleIn,
    doubleOut: doubleOut.present ? doubleOut.value : this.doubleOut,
    playerCount: playerCount.present ? playerCount.value : this.playerCount,
    placement: placement.present ? placement.value : this.placement,
    rounds: rounds.present ? rounds.value : this.rounds,
    cricketRoundLimit: cricketRoundLimit.present
        ? cricketRoundLimit.value
        : this.cricketRoundLimit,
    outcome: outcome ?? this.outcome,
    captureMethod: captureMethod ?? this.captureMethod,
    machineType: machineType.present ? machineType.value : this.machineType,
  );
  Result copyWithCompanion(ResultsCompanion data) {
    return Result(
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      mode: data.mode.present ? data.mode.value : this.mode,
      startPoints: data.startPoints.present
          ? data.startPoints.value
          : this.startPoints,
      doubleIn: data.doubleIn.present ? data.doubleIn.value : this.doubleIn,
      doubleOut: data.doubleOut.present ? data.doubleOut.value : this.doubleOut,
      playerCount: data.playerCount.present
          ? data.playerCount.value
          : this.playerCount,
      placement: data.placement.present ? data.placement.value : this.placement,
      rounds: data.rounds.present ? data.rounds.value : this.rounds,
      cricketRoundLimit: data.cricketRoundLimit.present
          ? data.cricketRoundLimit.value
          : this.cricketRoundLimit,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      captureMethod: data.captureMethod.present
          ? data.captureMethod.value
          : this.captureMethod,
      machineType: data.machineType.present
          ? data.machineType.value
          : this.machineType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Result(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('playedAt: $playedAt, ')
          ..write('mode: $mode, ')
          ..write('startPoints: $startPoints, ')
          ..write('doubleIn: $doubleIn, ')
          ..write('doubleOut: $doubleOut, ')
          ..write('playerCount: $playerCount, ')
          ..write('placement: $placement, ')
          ..write('rounds: $rounds, ')
          ..write('cricketRoundLimit: $cricketRoundLimit, ')
          ..write('outcome: $outcome, ')
          ..write('captureMethod: $captureMethod, ')
          ..write('machineType: $machineType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    profileId,
    playedAt,
    mode,
    startPoints,
    doubleIn,
    doubleOut,
    playerCount,
    placement,
    rounds,
    cricketRoundLimit,
    outcome,
    captureMethod,
    machineType,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Result &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.playedAt == this.playedAt &&
          other.mode == this.mode &&
          other.startPoints == this.startPoints &&
          other.doubleIn == this.doubleIn &&
          other.doubleOut == this.doubleOut &&
          other.playerCount == this.playerCount &&
          other.placement == this.placement &&
          other.rounds == this.rounds &&
          other.cricketRoundLimit == this.cricketRoundLimit &&
          other.outcome == this.outcome &&
          other.captureMethod == this.captureMethod &&
          other.machineType == this.machineType);
}

class ResultsCompanion extends UpdateCompanion<Result> {
  final Value<String> id;
  final Value<String> profileId;
  final Value<DateTime> playedAt;
  final Value<GameMode> mode;
  final Value<int?> startPoints;
  final Value<bool?> doubleIn;
  final Value<bool?> doubleOut;
  final Value<int?> playerCount;
  final Value<int?> placement;
  final Value<int?> rounds;
  final Value<int?> cricketRoundLimit;
  final Value<GameOutcome> outcome;
  final Value<CaptureMethod> captureMethod;
  final Value<String?> machineType;
  final Value<int> rowid;
  const ResultsCompanion({
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.mode = const Value.absent(),
    this.startPoints = const Value.absent(),
    this.doubleIn = const Value.absent(),
    this.doubleOut = const Value.absent(),
    this.playerCount = const Value.absent(),
    this.placement = const Value.absent(),
    this.rounds = const Value.absent(),
    this.cricketRoundLimit = const Value.absent(),
    this.outcome = const Value.absent(),
    this.captureMethod = const Value.absent(),
    this.machineType = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ResultsCompanion.insert({
    required String id,
    required String profileId,
    required DateTime playedAt,
    required GameMode mode,
    this.startPoints = const Value.absent(),
    this.doubleIn = const Value.absent(),
    this.doubleOut = const Value.absent(),
    this.playerCount = const Value.absent(),
    this.placement = const Value.absent(),
    this.rounds = const Value.absent(),
    this.cricketRoundLimit = const Value.absent(),
    required GameOutcome outcome,
    required CaptureMethod captureMethod,
    this.machineType = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       profileId = Value(profileId),
       playedAt = Value(playedAt),
       mode = Value(mode),
       outcome = Value(outcome),
       captureMethod = Value(captureMethod);
  static Insertable<Result> custom({
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<DateTime>? playedAt,
    Expression<String>? mode,
    Expression<int>? startPoints,
    Expression<bool>? doubleIn,
    Expression<bool>? doubleOut,
    Expression<int>? playerCount,
    Expression<int>? placement,
    Expression<int>? rounds,
    Expression<int>? cricketRoundLimit,
    Expression<String>? outcome,
    Expression<String>? captureMethod,
    Expression<String>? machineType,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (playedAt != null) 'played_at': playedAt,
      if (mode != null) 'mode': mode,
      if (startPoints != null) 'start_points': startPoints,
      if (doubleIn != null) 'double_in': doubleIn,
      if (doubleOut != null) 'double_out': doubleOut,
      if (playerCount != null) 'player_count': playerCount,
      if (placement != null) 'placement': placement,
      if (rounds != null) 'rounds': rounds,
      if (cricketRoundLimit != null) 'cricket_round_limit': cricketRoundLimit,
      if (outcome != null) 'outcome': outcome,
      if (captureMethod != null) 'capture_method': captureMethod,
      if (machineType != null) 'machine_type': machineType,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ResultsCompanion copyWith({
    Value<String>? id,
    Value<String>? profileId,
    Value<DateTime>? playedAt,
    Value<GameMode>? mode,
    Value<int?>? startPoints,
    Value<bool?>? doubleIn,
    Value<bool?>? doubleOut,
    Value<int?>? playerCount,
    Value<int?>? placement,
    Value<int?>? rounds,
    Value<int?>? cricketRoundLimit,
    Value<GameOutcome>? outcome,
    Value<CaptureMethod>? captureMethod,
    Value<String?>? machineType,
    Value<int>? rowid,
  }) {
    return ResultsCompanion(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      playedAt: playedAt ?? this.playedAt,
      mode: mode ?? this.mode,
      startPoints: startPoints ?? this.startPoints,
      doubleIn: doubleIn ?? this.doubleIn,
      doubleOut: doubleOut ?? this.doubleOut,
      playerCount: playerCount ?? this.playerCount,
      placement: placement ?? this.placement,
      rounds: rounds ?? this.rounds,
      cricketRoundLimit: cricketRoundLimit ?? this.cricketRoundLimit,
      outcome: outcome ?? this.outcome,
      captureMethod: captureMethod ?? this.captureMethod,
      machineType: machineType ?? this.machineType,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $ResultsTable.$convertermode.toSql(mode.value),
      );
    }
    if (startPoints.present) {
      map['start_points'] = Variable<int>(startPoints.value);
    }
    if (doubleIn.present) {
      map['double_in'] = Variable<bool>(doubleIn.value);
    }
    if (doubleOut.present) {
      map['double_out'] = Variable<bool>(doubleOut.value);
    }
    if (playerCount.present) {
      map['player_count'] = Variable<int>(playerCount.value);
    }
    if (placement.present) {
      map['placement'] = Variable<int>(placement.value);
    }
    if (rounds.present) {
      map['rounds'] = Variable<int>(rounds.value);
    }
    if (cricketRoundLimit.present) {
      map['cricket_round_limit'] = Variable<int>(cricketRoundLimit.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $ResultsTable.$converteroutcome.toSql(outcome.value),
      );
    }
    if (captureMethod.present) {
      map['capture_method'] = Variable<String>(
        $ResultsTable.$convertercaptureMethod.toSql(captureMethod.value),
      );
    }
    if (machineType.present) {
      map['machine_type'] = Variable<String>(machineType.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ResultsCompanion(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('playedAt: $playedAt, ')
          ..write('mode: $mode, ')
          ..write('startPoints: $startPoints, ')
          ..write('doubleIn: $doubleIn, ')
          ..write('doubleOut: $doubleOut, ')
          ..write('playerCount: $playerCount, ')
          ..write('placement: $placement, ')
          ..write('rounds: $rounds, ')
          ..write('cricketRoundLimit: $cricketRoundLimit, ')
          ..write('outcome: $outcome, ')
          ..write('captureMethod: $captureMethod, ')
          ..write('machineType: $machineType, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MetricsTable extends Metrics
    with TableInfo<$MetricsTable, StoredMetric> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetricsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _resultIdMeta = const VerificationMeta(
    'resultId',
  );
  @override
  late final GeneratedColumn<String> resultId = GeneratedColumn<String>(
    'result_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES results (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MetricDefinition, String>
  definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MetricDefinition>($MetricsTable.$converterdefinition);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<double> value = GeneratedColumn<double>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ValueOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ValueOrigin>($MetricsTable.$converterorigin);
  @override
  List<GeneratedColumn> get $columns => [resultId, definition, value, origin];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'metrics';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredMetric> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('result_id')) {
      context.handle(
        _resultIdMeta,
        resultId.isAcceptableOrUnknown(data['result_id']!, _resultIdMeta),
      );
    } else if (isInserting) {
      context.missing(_resultIdMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {resultId, definition};
  @override
  StoredMetric map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredMetric(
      resultId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_id'],
      )!,
      definition: $MetricsTable.$converterdefinition.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}definition'],
        )!,
      ),
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}value'],
      )!,
      origin: $MetricsTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
    );
  }

  @override
  $MetricsTable createAlias(String alias) {
    return $MetricsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MetricDefinition, String, String>
  $converterdefinition = const EnumNameConverter<MetricDefinition>(
    MetricDefinition.values,
  );
  static JsonTypeConverter2<ValueOrigin, String, String> $converterorigin =
      const EnumNameConverter<ValueOrigin>(ValueOrigin.values);
}

class StoredMetric extends DataClass implements Insertable<StoredMetric> {
  final String resultId;
  final MetricDefinition definition;
  final double value;
  final ValueOrigin origin;
  const StoredMetric({
    required this.resultId,
    required this.definition,
    required this.value,
    required this.origin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['result_id'] = Variable<String>(resultId);
    {
      map['definition'] = Variable<String>(
        $MetricsTable.$converterdefinition.toSql(definition),
      );
    }
    map['value'] = Variable<double>(value);
    {
      map['origin'] = Variable<String>(
        $MetricsTable.$converterorigin.toSql(origin),
      );
    }
    return map;
  }

  MetricsCompanion toCompanion(bool nullToAbsent) {
    return MetricsCompanion(
      resultId: Value(resultId),
      definition: Value(definition),
      value: Value(value),
      origin: Value(origin),
    );
  }

  factory StoredMetric.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredMetric(
      resultId: serializer.fromJson<String>(json['resultId']),
      definition: $MetricsTable.$converterdefinition.fromJson(
        serializer.fromJson<String>(json['definition']),
      ),
      value: serializer.fromJson<double>(json['value']),
      origin: $MetricsTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'resultId': serializer.toJson<String>(resultId),
      'definition': serializer.toJson<String>(
        $MetricsTable.$converterdefinition.toJson(definition),
      ),
      'value': serializer.toJson<double>(value),
      'origin': serializer.toJson<String>(
        $MetricsTable.$converterorigin.toJson(origin),
      ),
    };
  }

  StoredMetric copyWith({
    String? resultId,
    MetricDefinition? definition,
    double? value,
    ValueOrigin? origin,
  }) => StoredMetric(
    resultId: resultId ?? this.resultId,
    definition: definition ?? this.definition,
    value: value ?? this.value,
    origin: origin ?? this.origin,
  );
  StoredMetric copyWithCompanion(MetricsCompanion data) {
    return StoredMetric(
      resultId: data.resultId.present ? data.resultId.value : this.resultId,
      definition: data.definition.present
          ? data.definition.value
          : this.definition,
      value: data.value.present ? data.value.value : this.value,
      origin: data.origin.present ? data.origin.value : this.origin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredMetric(')
          ..write('resultId: $resultId, ')
          ..write('definition: $definition, ')
          ..write('value: $value, ')
          ..write('origin: $origin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(resultId, definition, value, origin);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredMetric &&
          other.resultId == this.resultId &&
          other.definition == this.definition &&
          other.value == this.value &&
          other.origin == this.origin);
}

class MetricsCompanion extends UpdateCompanion<StoredMetric> {
  final Value<String> resultId;
  final Value<MetricDefinition> definition;
  final Value<double> value;
  final Value<ValueOrigin> origin;
  final Value<int> rowid;
  const MetricsCompanion({
    this.resultId = const Value.absent(),
    this.definition = const Value.absent(),
    this.value = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MetricsCompanion.insert({
    required String resultId,
    required MetricDefinition definition,
    required double value,
    required ValueOrigin origin,
    this.rowid = const Value.absent(),
  }) : resultId = Value(resultId),
       definition = Value(definition),
       value = Value(value),
       origin = Value(origin);
  static Insertable<StoredMetric> custom({
    Expression<String>? resultId,
    Expression<String>? definition,
    Expression<double>? value,
    Expression<String>? origin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (resultId != null) 'result_id': resultId,
      if (definition != null) 'definition': definition,
      if (value != null) 'value': value,
      if (origin != null) 'origin': origin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MetricsCompanion copyWith({
    Value<String>? resultId,
    Value<MetricDefinition>? definition,
    Value<double>? value,
    Value<ValueOrigin>? origin,
    Value<int>? rowid,
  }) {
    return MetricsCompanion(
      resultId: resultId ?? this.resultId,
      definition: definition ?? this.definition,
      value: value ?? this.value,
      origin: origin ?? this.origin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (resultId.present) {
      map['result_id'] = Variable<String>(resultId.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(
        $MetricsTable.$converterdefinition.toSql(definition.value),
      );
    }
    if (value.present) {
      map['value'] = Variable<double>(value.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $MetricsTable.$converterorigin.toSql(origin.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetricsCompanion(')
          ..write('resultId: $resultId, ')
          ..write('definition: $definition, ')
          ..write('value: $value, ')
          ..write('origin: $origin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StatisticsPreferencesTable extends StatisticsPreferences
    with TableInfo<$StatisticsPreferencesTable, StatisticsPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatisticsPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotMeta = const VerificationMeta('slot');
  @override
  late final GeneratedColumn<int> slot = GeneratedColumn<int>(
    'slot',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _selectionMeta = const VerificationMeta(
    'selection',
  );
  @override
  late final GeneratedColumn<String> selection = GeneratedColumn<String>(
    'selection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [slot, selection];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'statistics_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatisticsPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot')) {
      context.handle(
        _slotMeta,
        slot.isAcceptableOrUnknown(data['slot']!, _slotMeta),
      );
    }
    if (data.containsKey('selection')) {
      context.handle(
        _selectionMeta,
        selection.isAcceptableOrUnknown(data['selection']!, _selectionMeta),
      );
    } else if (isInserting) {
      context.missing(_selectionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slot};
  @override
  StatisticsPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatisticsPreference(
      slot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot'],
      )!,
      selection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selection'],
      )!,
    );
  }

  @override
  $StatisticsPreferencesTable createAlias(String alias) {
    return $StatisticsPreferencesTable(attachedDatabase, alias);
  }
}

class StatisticsPreference extends DataClass
    implements Insertable<StatisticsPreference> {
  final int slot;
  final String selection;
  const StatisticsPreference({required this.slot, required this.selection});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot'] = Variable<int>(slot);
    map['selection'] = Variable<String>(selection);
    return map;
  }

  StatisticsPreferencesCompanion toCompanion(bool nullToAbsent) {
    return StatisticsPreferencesCompanion(
      slot: Value(slot),
      selection: Value(selection),
    );
  }

  factory StatisticsPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatisticsPreference(
      slot: serializer.fromJson<int>(json['slot']),
      selection: serializer.fromJson<String>(json['selection']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slot': serializer.toJson<int>(slot),
      'selection': serializer.toJson<String>(selection),
    };
  }

  StatisticsPreference copyWith({int? slot, String? selection}) =>
      StatisticsPreference(
        slot: slot ?? this.slot,
        selection: selection ?? this.selection,
      );
  StatisticsPreference copyWithCompanion(StatisticsPreferencesCompanion data) {
    return StatisticsPreference(
      slot: data.slot.present ? data.slot.value : this.slot,
      selection: data.selection.present ? data.selection.value : this.selection,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatisticsPreference(')
          ..write('slot: $slot, ')
          ..write('selection: $selection')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slot, selection);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatisticsPreference &&
          other.slot == this.slot &&
          other.selection == this.selection);
}

class StatisticsPreferencesCompanion
    extends UpdateCompanion<StatisticsPreference> {
  final Value<int> slot;
  final Value<String> selection;
  const StatisticsPreferencesCompanion({
    this.slot = const Value.absent(),
    this.selection = const Value.absent(),
  });
  StatisticsPreferencesCompanion.insert({
    this.slot = const Value.absent(),
    required String selection,
  }) : selection = Value(selection);
  static Insertable<StatisticsPreference> custom({
    Expression<int>? slot,
    Expression<String>? selection,
  }) {
    return RawValuesInsertable({
      if (slot != null) 'slot': slot,
      if (selection != null) 'selection': selection,
    });
  }

  StatisticsPreferencesCompanion copyWith({
    Value<int>? slot,
    Value<String>? selection,
  }) {
    return StatisticsPreferencesCompanion(
      slot: slot ?? this.slot,
      selection: selection ?? this.selection,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slot.present) {
      map['slot'] = Variable<int>(slot.value);
    }
    if (selection.present) {
      map['selection'] = Variable<String>(selection.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatisticsPreferencesCompanion(')
          ..write('slot: $slot, ')
          ..write('selection: $selection')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProgressDatabase extends GeneratedDatabase {
  _$ProgressDatabase(QueryExecutor e) : super(e);
  $ProgressDatabaseManager get managers => $ProgressDatabaseManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $ResultsTable results = $ResultsTable(this);
  late final $MetricsTable metrics = $MetricsTable(this);
  late final $StatisticsPreferencesTable statisticsPreferences =
      $StatisticsPreferencesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profiles,
    results,
    metrics,
    statisticsPreferences,
  ];
}

typedef $$ProfilesTableCreateCompanionBuilder = ProfilesCompanion Function({
  Value<int> slot,
  required String id,
});
typedef $$ProfilesTableUpdateCompanionBuilder = ProfilesCompanion Function({
  Value<int> slot,
  Value<String> id,
});

final class $$ProfilesTableReferences
    extends BaseReferences<_$ProgressDatabase, $ProfilesTable, Profile> {
  $$ProfilesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ResultsTable, List<Result>> _resultsRefsTable(
    _$ProgressDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.results,
    aliasName: 'profiles__id__results__profile_id',
  );

  $$ResultsTableProcessedTableManager get resultsRefs {
    final manager = $$ResultsTableTableManager(
      $_db,
      $_db.results,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_resultsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProfilesTableFilterComposer
    extends Composer<_$ProgressDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> resultsRefs(
    Expression<bool> Function($$ResultsTableFilterComposer f) f,
  ) {
    final $$ResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.results,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResultsTableFilterComposer(
            $db: $db,
            $table: $db.results,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get slot =>
      $composableBuilder(column: $table.slot, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  Expression<T> resultsRefs<T extends Object>(
    Expression<T> Function($$ResultsTableAnnotationComposer a) f,
  ) {
    final $$ResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.results,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.results,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, $$ProfilesTableReferences),
          Profile,
          PrefetchHooks Function({bool resultsRefs})
        > {
  $$ProfilesTableTableManager(_$ProgressDatabase db, $ProfilesTable table)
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
          updateCompanionCallback: ({
            Value<int> slot = const Value.absent(),
            Value<String> id = const Value.absent(),
          }) => ProfilesCompanion(slot: slot, id: id),
          createCompanionCallback: ({
            Value<int> slot = const Value.absent(),
            required String id,
          }) => ProfilesCompanion.insert(slot: slot, id: id),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, Profile>(table),
                  $$ProfilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({resultsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (resultsRefs) db.results],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (resultsRefs)
                    await $_getPrefetchedDataByColumns<
                      Profile,
                      $ProfilesTable,
                      Result,
                      $ResultsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ProfilesTableReferences
                          ._resultsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ProfilesTableReferences(db, table, p0).resultsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'profile_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, $$ProfilesTableReferences),
      Profile,
      PrefetchHooks Function({bool resultsRefs})
    >;
typedef $$ResultsTableCreateCompanionBuilder = ResultsCompanion Function({
  required String id,
  required String profileId,
  required DateTime playedAt,
  required GameMode mode,
  Value<int?> startPoints,
  Value<bool?> doubleIn,
  Value<bool?> doubleOut,
  Value<int?> playerCount,
  Value<int?> placement,
  Value<int?> rounds,
  Value<int?> cricketRoundLimit,
  required GameOutcome outcome,
  required CaptureMethod captureMethod,
  Value<String?> machineType,
  Value<int> rowid,
});
typedef $$ResultsTableUpdateCompanionBuilder = ResultsCompanion Function({
  Value<String> id,
  Value<String> profileId,
  Value<DateTime> playedAt,
  Value<GameMode> mode,
  Value<int?> startPoints,
  Value<bool?> doubleIn,
  Value<bool?> doubleOut,
  Value<int?> playerCount,
  Value<int?> placement,
  Value<int?> rounds,
  Value<int?> cricketRoundLimit,
  Value<GameOutcome> outcome,
  Value<CaptureMethod> captureMethod,
  Value<String?> machineType,
  Value<int> rowid,
});

final class $$ResultsTableReferences
    extends BaseReferences<_$ProgressDatabase, $ResultsTable, Result> {
  $$ResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProfilesTable _profileIdTable(_$ProgressDatabase db) =>
      db.profiles.createAlias('results__profile_id__profiles__id');

  $$ProfilesTableProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $$ProfilesTableTableManager(
      $_db,
      $_db.profiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MetricsTable, List<StoredMetric>>
  _metricsRefsTable(_$ProgressDatabase db) => MultiTypedResultKey.fromTable(
    db.metrics,
    aliasName: 'results__id__metrics__result_id',
  );

  $$MetricsTableProcessedTableManager get metricsRefs {
    final manager = $$MetricsTableTableManager(
      $_db,
      $_db.metrics,
    ).filter((f) => f.resultId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_metricsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ResultsTableFilterComposer
    extends Composer<_$ProgressDatabase, $ResultsTable> {
  $$ResultsTableFilterComposer({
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

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GameMode, GameMode, String> get mode =>
      $composableBuilder(
        column: $table.mode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get startPoints => $composableBuilder(
    column: $table.startPoints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get doubleIn => $composableBuilder(
    column: $table.doubleIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get doubleOut => $composableBuilder(
    column: $table.doubleOut,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get placement => $composableBuilder(
    column: $table.placement,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rounds => $composableBuilder(
    column: $table.rounds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cricketRoundLimit => $composableBuilder(
    column: $table.cricketRoundLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GameOutcome, GameOutcome, String>
  get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CaptureMethod, CaptureMethod, String>
  get captureMethod => $composableBuilder(
    column: $table.captureMethod,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get machineType => $composableBuilder(
    column: $table.machineType,
    builder: (column) => ColumnFilters(column),
  );

  $$ProfilesTableFilterComposer get profileId {
    final $$ProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.profiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProfilesTableFilterComposer(
            $db: $db,
            $table: $db.profiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> metricsRefs(
    Expression<bool> Function($$MetricsTableFilterComposer f) f,
  ) {
    final $$MetricsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.metrics,
      getReferencedColumn: (t) => t.resultId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MetricsTableFilterComposer(
            $db: $db,
            $table: $db.metrics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ResultsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ResultsTable> {
  $$ResultsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startPoints => $composableBuilder(
    column: $table.startPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get doubleIn => $composableBuilder(
    column: $table.doubleIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get doubleOut => $composableBuilder(
    column: $table.doubleOut,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get placement => $composableBuilder(
    column: $table.placement,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rounds => $composableBuilder(
    column: $table.rounds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cricketRoundLimit => $composableBuilder(
    column: $table.cricketRoundLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureMethod => $composableBuilder(
    column: $table.captureMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get machineType => $composableBuilder(
    column: $table.machineType,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProfilesTableOrderingComposer get profileId {
    final $$ProfilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.profiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProfilesTableOrderingComposer(
            $db: $db,
            $table: $db.profiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ResultsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ResultsTable> {
  $$ResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GameMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get startPoints => $composableBuilder(
    column: $table.startPoints,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get doubleIn =>
      $composableBuilder(column: $table.doubleIn, builder: (column) => column);

  GeneratedColumn<bool> get doubleOut =>
      $composableBuilder(column: $table.doubleOut, builder: (column) => column);

  GeneratedColumn<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get placement =>
      $composableBuilder(column: $table.placement, builder: (column) => column);

  GeneratedColumn<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => column);

  GeneratedColumn<int> get cricketRoundLimit => $composableBuilder(
    column: $table.cricketRoundLimit,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GameOutcome, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CaptureMethod, String> get captureMethod =>
      $composableBuilder(
        column: $table.captureMethod,
        builder: (column) => column,
      );

  GeneratedColumn<String> get machineType => $composableBuilder(
    column: $table.machineType,
    builder: (column) => column,
  );

  $$ProfilesTableAnnotationComposer get profileId {
    final $$ProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.profiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.profiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> metricsRefs<T extends Object>(
    Expression<T> Function($$MetricsTableAnnotationComposer a) f,
  ) {
    final $$MetricsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.metrics,
      getReferencedColumn: (t) => t.resultId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MetricsTableAnnotationComposer(
            $db: $db,
            $table: $db.metrics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ResultsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $ResultsTable,
          Result,
          $$ResultsTableFilterComposer,
          $$ResultsTableOrderingComposer,
          $$ResultsTableAnnotationComposer,
          $$ResultsTableCreateCompanionBuilder,
          $$ResultsTableUpdateCompanionBuilder,
          (Result, $$ResultsTableReferences),
          Result,
          PrefetchHooks Function({bool profileId, bool metricsRefs})
        > {
  $$ResultsTableTableManager(_$ProgressDatabase db, $ResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> profileId = const Value.absent(),
                Value<DateTime> playedAt = const Value.absent(),
                Value<GameMode> mode = const Value.absent(),
                Value<int?> startPoints = const Value.absent(),
                Value<bool?> doubleIn = const Value.absent(),
                Value<bool?> doubleOut = const Value.absent(),
                Value<int?> playerCount = const Value.absent(),
                Value<int?> placement = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> cricketRoundLimit = const Value.absent(),
                Value<GameOutcome> outcome = const Value.absent(),
                Value<CaptureMethod> captureMethod = const Value.absent(),
                Value<String?> machineType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResultsCompanion(
                id: id,
                profileId: profileId,
                playedAt: playedAt,
                mode: mode,
                startPoints: startPoints,
                doubleIn: doubleIn,
                doubleOut: doubleOut,
                playerCount: playerCount,
                placement: placement,
                rounds: rounds,
                cricketRoundLimit: cricketRoundLimit,
                outcome: outcome,
                captureMethod: captureMethod,
                machineType: machineType,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String profileId,
                required DateTime playedAt,
                required GameMode mode,
                Value<int?> startPoints = const Value.absent(),
                Value<bool?> doubleIn = const Value.absent(),
                Value<bool?> doubleOut = const Value.absent(),
                Value<int?> playerCount = const Value.absent(),
                Value<int?> placement = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> cricketRoundLimit = const Value.absent(),
                required GameOutcome outcome,
                required CaptureMethod captureMethod,
                Value<String?> machineType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ResultsCompanion.insert(
                id: id,
                profileId: profileId,
                playedAt: playedAt,
                mode: mode,
                startPoints: startPoints,
                doubleIn: doubleIn,
                doubleOut: doubleOut,
                playerCount: playerCount,
                placement: placement,
                rounds: rounds,
                cricketRoundLimit: cricketRoundLimit,
                outcome: outcome,
                captureMethod: captureMethod,
                machineType: machineType,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ResultsTable, Result>(table),
                  $$ResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({profileId = false, metricsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (metricsRefs) db.metrics],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (profileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.profileId,
                        referencedTable: $$ResultsTableReferences
                            ._profileIdTable(db),
                        referencedColumn: $$ResultsTableReferences
                            ._profileIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (metricsRefs)
                    await $_getPrefetchedDataByColumns<
                      Result,
                      $ResultsTable,
                      StoredMetric,
                      $MetricsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ResultsTableReferences
                          ._metricsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ResultsTableReferences(db, table, p0).metricsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'result_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $ResultsTable,
      Result,
      $$ResultsTableFilterComposer,
      $$ResultsTableOrderingComposer,
      $$ResultsTableAnnotationComposer,
      $$ResultsTableCreateCompanionBuilder,
      $$ResultsTableUpdateCompanionBuilder,
      (Result, $$ResultsTableReferences),
      Result,
      PrefetchHooks Function({bool profileId, bool metricsRefs})
    >;
typedef $$MetricsTableCreateCompanionBuilder = MetricsCompanion Function({
  required String resultId,
  required MetricDefinition definition,
  required double value,
  required ValueOrigin origin,
  Value<int> rowid,
});
typedef $$MetricsTableUpdateCompanionBuilder = MetricsCompanion Function({
  Value<String> resultId,
  Value<MetricDefinition> definition,
  Value<double> value,
  Value<ValueOrigin> origin,
  Value<int> rowid,
});

final class $$MetricsTableReferences
    extends BaseReferences<_$ProgressDatabase, $MetricsTable, StoredMetric> {
  $$MetricsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ResultsTable _resultIdTable(_$ProgressDatabase db) =>
      db.results.createAlias('metrics__result_id__results__id');

  $$ResultsTableProcessedTableManager get resultId {
    final $_column = $_itemColumn<String>('result_id')!;

    final manager = $$ResultsTableTableManager(
      $_db,
      $_db.results,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_resultIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MetricsTableFilterComposer
    extends Composer<_$ProgressDatabase, $MetricsTable> {
  $$MetricsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<MetricDefinition, MetricDefinition, String>
  get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ValueOrigin, ValueOrigin, String> get origin =>
      $composableBuilder(
        column: $table.origin,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$ResultsTableFilterComposer get resultId {
    final $$ResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resultId,
      referencedTable: $db.results,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResultsTableFilterComposer(
            $db: $db,
            $table: $db.results,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MetricsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $MetricsTable> {
  $$MetricsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  $$ResultsTableOrderingComposer get resultId {
    final $$ResultsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resultId,
      referencedTable: $db.results,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResultsTableOrderingComposer(
            $db: $db,
            $table: $db.results,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MetricsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $MetricsTable> {
  $$MetricsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<MetricDefinition, String> get definition =>
      $composableBuilder(
        column: $table.definition,
        builder: (column) => column,
      );

  GeneratedColumn<double> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ValueOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  $$ResultsTableAnnotationComposer get resultId {
    final $$ResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resultId,
      referencedTable: $db.results,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.results,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MetricsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $MetricsTable,
          StoredMetric,
          $$MetricsTableFilterComposer,
          $$MetricsTableOrderingComposer,
          $$MetricsTableAnnotationComposer,
          $$MetricsTableCreateCompanionBuilder,
          $$MetricsTableUpdateCompanionBuilder,
          (StoredMetric, $$MetricsTableReferences),
          StoredMetric,
          PrefetchHooks Function({bool resultId})
        > {
  $$MetricsTableTableManager(_$ProgressDatabase db, $MetricsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetricsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetricsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetricsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> resultId = const Value.absent(),
                Value<MetricDefinition> definition = const Value.absent(),
                Value<double> value = const Value.absent(),
                Value<ValueOrigin> origin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MetricsCompanion(
                resultId: resultId,
                definition: definition,
                value: value,
                origin: origin,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String resultId,
                required MetricDefinition definition,
                required double value,
                required ValueOrigin origin,
                Value<int> rowid = const Value.absent(),
              }) => MetricsCompanion.insert(
                resultId: resultId,
                definition: definition,
                value: value,
                origin: origin,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetricsTable, StoredMetric>(table),
                  $$MetricsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({resultId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (resultId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.resultId,
                        referencedTable: $$MetricsTableReferences
                            ._resultIdTable(db),
                        referencedColumn: $$MetricsTableReferences
                            ._resultIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MetricsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $MetricsTable,
      StoredMetric,
      $$MetricsTableFilterComposer,
      $$MetricsTableOrderingComposer,
      $$MetricsTableAnnotationComposer,
      $$MetricsTableCreateCompanionBuilder,
      $$MetricsTableUpdateCompanionBuilder,
      (StoredMetric, $$MetricsTableReferences),
      StoredMetric,
      PrefetchHooks Function({bool resultId})
    >;
typedef $$StatisticsPreferencesTableCreateCompanionBuilder =
    StatisticsPreferencesCompanion Function({
      Value<int> slot,
      required String selection,
    });
typedef $$StatisticsPreferencesTableUpdateCompanionBuilder =
    StatisticsPreferencesCompanion Function({
      Value<int> slot,
      Value<String> selection,
    });

class $$StatisticsPreferencesTableFilterComposer
    extends Composer<_$ProgressDatabase, $StatisticsPreferencesTable> {
  $$StatisticsPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selection => $composableBuilder(
    column: $table.selection,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StatisticsPreferencesTableOrderingComposer
    extends Composer<_$ProgressDatabase, $StatisticsPreferencesTable> {
  $$StatisticsPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get slot => $composableBuilder(
    column: $table.slot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selection => $composableBuilder(
    column: $table.selection,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StatisticsPreferencesTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $StatisticsPreferencesTable> {
  $$StatisticsPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get slot =>
      $composableBuilder(column: $table.slot, builder: (column) => column);

  GeneratedColumn<String> get selection =>
      $composableBuilder(column: $table.selection, builder: (column) => column);
}

class $$StatisticsPreferencesTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $StatisticsPreferencesTable,
          StatisticsPreference,
          $$StatisticsPreferencesTableFilterComposer,
          $$StatisticsPreferencesTableOrderingComposer,
          $$StatisticsPreferencesTableAnnotationComposer,
          $$StatisticsPreferencesTableCreateCompanionBuilder,
          $$StatisticsPreferencesTableUpdateCompanionBuilder,
          (
            StatisticsPreference,
            BaseReferences<
              _$ProgressDatabase,
              $StatisticsPreferencesTable,
              StatisticsPreference
            >,
          ),
          StatisticsPreference,
          PrefetchHooks Function()
        > {
  $$StatisticsPreferencesTableTableManager(
    _$ProgressDatabase db,
    $StatisticsPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatisticsPreferencesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StatisticsPreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StatisticsPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> slot = const Value.absent(),
                Value<String> selection = const Value.absent(),
              }) => StatisticsPreferencesCompanion(
                slot: slot,
                selection: selection,
              ),
          createCompanionCallback:
              ({
                Value<int> slot = const Value.absent(),
                required String selection,
              }) => StatisticsPreferencesCompanion.insert(
                slot: slot,
                selection: selection,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StatisticsPreferencesTable,
                    StatisticsPreference
                  >(table),
                  BaseReferences<
                    _$ProgressDatabase,
                    $StatisticsPreferencesTable,
                    StatisticsPreference
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StatisticsPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $StatisticsPreferencesTable,
      StatisticsPreference,
      $$StatisticsPreferencesTableFilterComposer,
      $$StatisticsPreferencesTableOrderingComposer,
      $$StatisticsPreferencesTableAnnotationComposer,
      $$StatisticsPreferencesTableCreateCompanionBuilder,
      $$StatisticsPreferencesTableUpdateCompanionBuilder,
      (
        StatisticsPreference,
        BaseReferences<
          _$ProgressDatabase,
          $StatisticsPreferencesTable,
          StatisticsPreference
        >,
      ),
      StatisticsPreference,
      PrefetchHooks Function()
    >;

class $ProgressDatabaseManager {
  final _$ProgressDatabase _db;
  $ProgressDatabaseManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$ResultsTableTableManager get results =>
      $$ResultsTableTableManager(_db, _db.results);
  $$MetricsTableTableManager get metrics =>
      $$MetricsTableTableManager(_db, _db.metrics);
  $$StatisticsPreferencesTableTableManager get statisticsPreferences =>
      $$StatisticsPreferencesTableTableManager(_db, _db.statisticsPreferences);
}
