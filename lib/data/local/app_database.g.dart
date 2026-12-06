// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ForecastEveningsTable extends ForecastEvenings
    with TableInfo<$ForecastEveningsTable, ForecastEveningRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ForecastEveningsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cityCodeMeta = const VerificationMeta(
    'cityCode',
  );
  @override
  late final GeneratedColumn<String> cityCode = GeneratedColumn<String>(
    'city_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta(
    'localDate',
  );
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 10,
      maxTextLength: 10,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> sunsetAtUtc =
      GeneratedColumn<int>(
        'sunset_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ForecastEveningsTable.$convertersunsetAtUtc);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> forecastHourUtc =
      GeneratedColumn<int>(
        'forecast_hour_utc',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $ForecastEveningsTable.$converterforecastHourUtc,
      );
  static const VerificationMeta _cloudPctMeta = const VerificationMeta(
    'cloudPct',
  );
  @override
  late final GeneratedColumn<int> cloudPct = GeneratedColumn<int>(
    'cloud_pct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cloud_pct BETWEEN 0 AND 100)',
  );
  static const VerificationMeta _rainPctMeta = const VerificationMeta(
    'rainPct',
  );
  @override
  late final GeneratedColumn<int> rainPct = GeneratedColumn<int>(
    'rain_pct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (rain_pct BETWEEN 0 AND 100)',
  );
  static const VerificationMeta _iconUrlMeta = const VerificationMeta(
    'iconUrl',
  );
  @override
  late final GeneratedColumn<String> iconUrl = GeneratedColumn<String>(
    'icon_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conditionMeta = const VerificationMeta(
    'condition',
  );
  @override
  late final GeneratedColumn<String> condition = GeneratedColumn<String>(
    'condition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fetchedAtUtc =
      GeneratedColumn<int>(
        'fetched_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ForecastEveningsTable.$converterfetchedAtUtc);
  @override
  List<GeneratedColumn> get $columns => [
    cityCode,
    localDate,
    zoneId,
    sunsetAtUtc,
    forecastHourUtc,
    cloudPct,
    rainPct,
    iconUrl,
    condition,
    fetchedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'forecast_evenings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ForecastEveningRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('city_code')) {
      context.handle(
        _cityCodeMeta,
        cityCode.isAcceptableOrUnknown(data['city_code']!, _cityCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_cityCodeMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(
        _localDateMeta,
        localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta),
      );
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('cloud_pct')) {
      context.handle(
        _cloudPctMeta,
        cloudPct.isAcceptableOrUnknown(data['cloud_pct']!, _cloudPctMeta),
      );
    } else if (isInserting) {
      context.missing(_cloudPctMeta);
    }
    if (data.containsKey('rain_pct')) {
      context.handle(
        _rainPctMeta,
        rainPct.isAcceptableOrUnknown(data['rain_pct']!, _rainPctMeta),
      );
    } else if (isInserting) {
      context.missing(_rainPctMeta);
    }
    if (data.containsKey('icon_url')) {
      context.handle(
        _iconUrlMeta,
        iconUrl.isAcceptableOrUnknown(data['icon_url']!, _iconUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_iconUrlMeta);
    }
    if (data.containsKey('condition')) {
      context.handle(
        _conditionMeta,
        condition.isAcceptableOrUnknown(data['condition']!, _conditionMeta),
      );
    } else if (isInserting) {
      context.missing(_conditionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cityCode, localDate};
  @override
  ForecastEveningRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ForecastEveningRow(
      cityCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_code'],
      )!,
      localDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      )!,
      sunsetAtUtc: $ForecastEveningsTable.$convertersunsetAtUtc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}sunset_at_utc'],
        )!,
      ),
      forecastHourUtc: $ForecastEveningsTable.$converterforecastHourUtc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}forecast_hour_utc'],
        )!,
      ),
      cloudPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cloud_pct'],
      )!,
      rainPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rain_pct'],
      )!,
      iconUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_url'],
      )!,
      condition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}condition'],
      )!,
      fetchedAtUtc: $ForecastEveningsTable.$converterfetchedAtUtc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fetched_at_utc'],
        )!,
      ),
    );
  }

  @override
  $ForecastEveningsTable createAlias(String alias) {
    return $ForecastEveningsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertersunsetAtUtc =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterforecastHourUtc =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterfetchedAtUtc =
      const UtcDateTimeConverter();
}

class ForecastEveningRow extends DataClass
    implements Insertable<ForecastEveningRow> {
  final String cityCode;
  final String localDate;
  final String zoneId;
  final DateTime sunsetAtUtc;
  final DateTime forecastHourUtc;
  final int cloudPct;
  final int rainPct;
  final String iconUrl;
  final String condition;
  final DateTime fetchedAtUtc;
  const ForecastEveningRow({
    required this.cityCode,
    required this.localDate,
    required this.zoneId,
    required this.sunsetAtUtc,
    required this.forecastHourUtc,
    required this.cloudPct,
    required this.rainPct,
    required this.iconUrl,
    required this.condition,
    required this.fetchedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['city_code'] = Variable<String>(cityCode);
    map['local_date'] = Variable<String>(localDate);
    map['zone_id'] = Variable<String>(zoneId);
    {
      map['sunset_at_utc'] = Variable<int>(
        $ForecastEveningsTable.$convertersunsetAtUtc.toSql(sunsetAtUtc),
      );
    }
    {
      map['forecast_hour_utc'] = Variable<int>(
        $ForecastEveningsTable.$converterforecastHourUtc.toSql(forecastHourUtc),
      );
    }
    map['cloud_pct'] = Variable<int>(cloudPct);
    map['rain_pct'] = Variable<int>(rainPct);
    map['icon_url'] = Variable<String>(iconUrl);
    map['condition'] = Variable<String>(condition);
    {
      map['fetched_at_utc'] = Variable<int>(
        $ForecastEveningsTable.$converterfetchedAtUtc.toSql(fetchedAtUtc),
      );
    }
    return map;
  }

  ForecastEveningsCompanion toCompanion(bool nullToAbsent) {
    return ForecastEveningsCompanion(
      cityCode: Value(cityCode),
      localDate: Value(localDate),
      zoneId: Value(zoneId),
      sunsetAtUtc: Value(sunsetAtUtc),
      forecastHourUtc: Value(forecastHourUtc),
      cloudPct: Value(cloudPct),
      rainPct: Value(rainPct),
      iconUrl: Value(iconUrl),
      condition: Value(condition),
      fetchedAtUtc: Value(fetchedAtUtc),
    );
  }

  factory ForecastEveningRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ForecastEveningRow(
      cityCode: serializer.fromJson<String>(json['cityCode']),
      localDate: serializer.fromJson<String>(json['localDate']),
      zoneId: serializer.fromJson<String>(json['zoneId']),
      sunsetAtUtc: serializer.fromJson<DateTime>(json['sunsetAtUtc']),
      forecastHourUtc: serializer.fromJson<DateTime>(json['forecastHourUtc']),
      cloudPct: serializer.fromJson<int>(json['cloudPct']),
      rainPct: serializer.fromJson<int>(json['rainPct']),
      iconUrl: serializer.fromJson<String>(json['iconUrl']),
      condition: serializer.fromJson<String>(json['condition']),
      fetchedAtUtc: serializer.fromJson<DateTime>(json['fetchedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cityCode': serializer.toJson<String>(cityCode),
      'localDate': serializer.toJson<String>(localDate),
      'zoneId': serializer.toJson<String>(zoneId),
      'sunsetAtUtc': serializer.toJson<DateTime>(sunsetAtUtc),
      'forecastHourUtc': serializer.toJson<DateTime>(forecastHourUtc),
      'cloudPct': serializer.toJson<int>(cloudPct),
      'rainPct': serializer.toJson<int>(rainPct),
      'iconUrl': serializer.toJson<String>(iconUrl),
      'condition': serializer.toJson<String>(condition),
      'fetchedAtUtc': serializer.toJson<DateTime>(fetchedAtUtc),
    };
  }

  ForecastEveningRow copyWith({
    String? cityCode,
    String? localDate,
    String? zoneId,
    DateTime? sunsetAtUtc,
    DateTime? forecastHourUtc,
    int? cloudPct,
    int? rainPct,
    String? iconUrl,
    String? condition,
    DateTime? fetchedAtUtc,
  }) => ForecastEveningRow(
    cityCode: cityCode ?? this.cityCode,
    localDate: localDate ?? this.localDate,
    zoneId: zoneId ?? this.zoneId,
    sunsetAtUtc: sunsetAtUtc ?? this.sunsetAtUtc,
    forecastHourUtc: forecastHourUtc ?? this.forecastHourUtc,
    cloudPct: cloudPct ?? this.cloudPct,
    rainPct: rainPct ?? this.rainPct,
    iconUrl: iconUrl ?? this.iconUrl,
    condition: condition ?? this.condition,
    fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
  );
  ForecastEveningRow copyWithCompanion(ForecastEveningsCompanion data) {
    return ForecastEveningRow(
      cityCode: data.cityCode.present ? data.cityCode.value : this.cityCode,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      sunsetAtUtc: data.sunsetAtUtc.present
          ? data.sunsetAtUtc.value
          : this.sunsetAtUtc,
      forecastHourUtc: data.forecastHourUtc.present
          ? data.forecastHourUtc.value
          : this.forecastHourUtc,
      cloudPct: data.cloudPct.present ? data.cloudPct.value : this.cloudPct,
      rainPct: data.rainPct.present ? data.rainPct.value : this.rainPct,
      iconUrl: data.iconUrl.present ? data.iconUrl.value : this.iconUrl,
      condition: data.condition.present ? data.condition.value : this.condition,
      fetchedAtUtc: data.fetchedAtUtc.present
          ? data.fetchedAtUtc.value
          : this.fetchedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ForecastEveningRow(')
          ..write('cityCode: $cityCode, ')
          ..write('localDate: $localDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('sunsetAtUtc: $sunsetAtUtc, ')
          ..write('forecastHourUtc: $forecastHourUtc, ')
          ..write('cloudPct: $cloudPct, ')
          ..write('rainPct: $rainPct, ')
          ..write('iconUrl: $iconUrl, ')
          ..write('condition: $condition, ')
          ..write('fetchedAtUtc: $fetchedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cityCode,
    localDate,
    zoneId,
    sunsetAtUtc,
    forecastHourUtc,
    cloudPct,
    rainPct,
    iconUrl,
    condition,
    fetchedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ForecastEveningRow &&
          other.cityCode == this.cityCode &&
          other.localDate == this.localDate &&
          other.zoneId == this.zoneId &&
          other.sunsetAtUtc == this.sunsetAtUtc &&
          other.forecastHourUtc == this.forecastHourUtc &&
          other.cloudPct == this.cloudPct &&
          other.rainPct == this.rainPct &&
          other.iconUrl == this.iconUrl &&
          other.condition == this.condition &&
          other.fetchedAtUtc == this.fetchedAtUtc);
}

class ForecastEveningsCompanion extends UpdateCompanion<ForecastEveningRow> {
  final Value<String> cityCode;
  final Value<String> localDate;
  final Value<String> zoneId;
  final Value<DateTime> sunsetAtUtc;
  final Value<DateTime> forecastHourUtc;
  final Value<int> cloudPct;
  final Value<int> rainPct;
  final Value<String> iconUrl;
  final Value<String> condition;
  final Value<DateTime> fetchedAtUtc;
  final Value<int> rowid;
  const ForecastEveningsCompanion({
    this.cityCode = const Value.absent(),
    this.localDate = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.sunsetAtUtc = const Value.absent(),
    this.forecastHourUtc = const Value.absent(),
    this.cloudPct = const Value.absent(),
    this.rainPct = const Value.absent(),
    this.iconUrl = const Value.absent(),
    this.condition = const Value.absent(),
    this.fetchedAtUtc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ForecastEveningsCompanion.insert({
    required String cityCode,
    required String localDate,
    required String zoneId,
    required DateTime sunsetAtUtc,
    required DateTime forecastHourUtc,
    required int cloudPct,
    required int rainPct,
    required String iconUrl,
    required String condition,
    required DateTime fetchedAtUtc,
    this.rowid = const Value.absent(),
  }) : cityCode = Value(cityCode),
       localDate = Value(localDate),
       zoneId = Value(zoneId),
       sunsetAtUtc = Value(sunsetAtUtc),
       forecastHourUtc = Value(forecastHourUtc),
       cloudPct = Value(cloudPct),
       rainPct = Value(rainPct),
       iconUrl = Value(iconUrl),
       condition = Value(condition),
       fetchedAtUtc = Value(fetchedAtUtc);
  static Insertable<ForecastEveningRow> custom({
    Expression<String>? cityCode,
    Expression<String>? localDate,
    Expression<String>? zoneId,
    Expression<int>? sunsetAtUtc,
    Expression<int>? forecastHourUtc,
    Expression<int>? cloudPct,
    Expression<int>? rainPct,
    Expression<String>? iconUrl,
    Expression<String>? condition,
    Expression<int>? fetchedAtUtc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cityCode != null) 'city_code': cityCode,
      if (localDate != null) 'local_date': localDate,
      if (zoneId != null) 'zone_id': zoneId,
      if (sunsetAtUtc != null) 'sunset_at_utc': sunsetAtUtc,
      if (forecastHourUtc != null) 'forecast_hour_utc': forecastHourUtc,
      if (cloudPct != null) 'cloud_pct': cloudPct,
      if (rainPct != null) 'rain_pct': rainPct,
      if (iconUrl != null) 'icon_url': iconUrl,
      if (condition != null) 'condition': condition,
      if (fetchedAtUtc != null) 'fetched_at_utc': fetchedAtUtc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ForecastEveningsCompanion copyWith({
    Value<String>? cityCode,
    Value<String>? localDate,
    Value<String>? zoneId,
    Value<DateTime>? sunsetAtUtc,
    Value<DateTime>? forecastHourUtc,
    Value<int>? cloudPct,
    Value<int>? rainPct,
    Value<String>? iconUrl,
    Value<String>? condition,
    Value<DateTime>? fetchedAtUtc,
    Value<int>? rowid,
  }) {
    return ForecastEveningsCompanion(
      cityCode: cityCode ?? this.cityCode,
      localDate: localDate ?? this.localDate,
      zoneId: zoneId ?? this.zoneId,
      sunsetAtUtc: sunsetAtUtc ?? this.sunsetAtUtc,
      forecastHourUtc: forecastHourUtc ?? this.forecastHourUtc,
      cloudPct: cloudPct ?? this.cloudPct,
      rainPct: rainPct ?? this.rainPct,
      iconUrl: iconUrl ?? this.iconUrl,
      condition: condition ?? this.condition,
      fetchedAtUtc: fetchedAtUtc ?? this.fetchedAtUtc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cityCode.present) {
      map['city_code'] = Variable<String>(cityCode.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (sunsetAtUtc.present) {
      map['sunset_at_utc'] = Variable<int>(
        $ForecastEveningsTable.$convertersunsetAtUtc.toSql(sunsetAtUtc.value),
      );
    }
    if (forecastHourUtc.present) {
      map['forecast_hour_utc'] = Variable<int>(
        $ForecastEveningsTable.$converterforecastHourUtc.toSql(
          forecastHourUtc.value,
        ),
      );
    }
    if (cloudPct.present) {
      map['cloud_pct'] = Variable<int>(cloudPct.value);
    }
    if (rainPct.present) {
      map['rain_pct'] = Variable<int>(rainPct.value);
    }
    if (iconUrl.present) {
      map['icon_url'] = Variable<String>(iconUrl.value);
    }
    if (condition.present) {
      map['condition'] = Variable<String>(condition.value);
    }
    if (fetchedAtUtc.present) {
      map['fetched_at_utc'] = Variable<int>(
        $ForecastEveningsTable.$converterfetchedAtUtc.toSql(fetchedAtUtc.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ForecastEveningsCompanion(')
          ..write('cityCode: $cityCode, ')
          ..write('localDate: $localDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('sunsetAtUtc: $sunsetAtUtc, ')
          ..write('forecastHourUtc: $forecastHourUtc, ')
          ..write('cloudPct: $cloudPct, ')
          ..write('rainPct: $rainPct, ')
          ..write('iconUrl: $iconUrl, ')
          ..write('condition: $condition, ')
          ..write('fetchedAtUtc: $fetchedAtUtc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotoTripsTable extends PhotoTrips
    with TableInfo<$PhotoTripsTable, PhotoTripRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotoTripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cityCodeMeta = const VerificationMeta(
    'cityCode',
  );
  @override
  late final GeneratedColumn<String> cityCode = GeneratedColumn<String>(
    'city_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _placeNameMeta = const VerificationMeta(
    'placeName',
  );
  @override
  late final GeneratedColumn<String> placeName = GeneratedColumn<String>(
    'place_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> departureAtUtc =
      GeneratedColumn<int>(
        'departure_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PhotoTripsTable.$converterdepartureAtUtc);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int>
  plannedSunsetAtUtc = GeneratedColumn<int>(
    'planned_sunset_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($PhotoTripsTable.$converterplannedSunsetAtUtc);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> reminderAtUtc =
      GeneratedColumn<int>(
        'reminder_at_utc',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PhotoTripsTable.$converterreminderAtUtcn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cityCode,
    zoneId,
    placeName,
    departureAtUtc,
    plannedSunsetAtUtc,
    note,
    reminderAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photo_trips';
  @override
  VerificationContext validateIntegrity(
    Insertable<PhotoTripRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('city_code')) {
      context.handle(
        _cityCodeMeta,
        cityCode.isAcceptableOrUnknown(data['city_code']!, _cityCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_cityCodeMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('place_name')) {
      context.handle(
        _placeNameMeta,
        placeName.isAcceptableOrUnknown(data['place_name']!, _placeNameMeta),
      );
    } else if (isInserting) {
      context.missing(_placeNameMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhotoTripRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotoTripRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cityCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_code'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      )!,
      placeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place_name'],
      )!,
      departureAtUtc: $PhotoTripsTable.$converterdepartureAtUtc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}departure_at_utc'],
        )!,
      ),
      plannedSunsetAtUtc: $PhotoTripsTable.$converterplannedSunsetAtUtc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}planned_sunset_at_utc'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      reminderAtUtc: $PhotoTripsTable.$converterreminderAtUtcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}reminder_at_utc'],
        ),
      ),
    );
  }

  @override
  $PhotoTripsTable createAlias(String alias) {
    return $PhotoTripsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterdepartureAtUtc =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterplannedSunsetAtUtc =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterreminderAtUtc =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterreminderAtUtcn =
      NullAwareTypeConverter.wrap($converterreminderAtUtc);
}

class PhotoTripRow extends DataClass implements Insertable<PhotoTripRow> {
  final int id;
  final String cityCode;
  final String zoneId;
  final String placeName;
  final DateTime departureAtUtc;
  final DateTime plannedSunsetAtUtc;
  final String note;
  final DateTime? reminderAtUtc;
  const PhotoTripRow({
    required this.id,
    required this.cityCode,
    required this.zoneId,
    required this.placeName,
    required this.departureAtUtc,
    required this.plannedSunsetAtUtc,
    required this.note,
    this.reminderAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['city_code'] = Variable<String>(cityCode);
    map['zone_id'] = Variable<String>(zoneId);
    map['place_name'] = Variable<String>(placeName);
    {
      map['departure_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterdepartureAtUtc.toSql(departureAtUtc),
      );
    }
    {
      map['planned_sunset_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterplannedSunsetAtUtc.toSql(plannedSunsetAtUtc),
      );
    }
    map['note'] = Variable<String>(note);
    if (!nullToAbsent || reminderAtUtc != null) {
      map['reminder_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterreminderAtUtcn.toSql(reminderAtUtc),
      );
    }
    return map;
  }

  PhotoTripsCompanion toCompanion(bool nullToAbsent) {
    return PhotoTripsCompanion(
      id: Value(id),
      cityCode: Value(cityCode),
      zoneId: Value(zoneId),
      placeName: Value(placeName),
      departureAtUtc: Value(departureAtUtc),
      plannedSunsetAtUtc: Value(plannedSunsetAtUtc),
      note: Value(note),
      reminderAtUtc: reminderAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderAtUtc),
    );
  }

  factory PhotoTripRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotoTripRow(
      id: serializer.fromJson<int>(json['id']),
      cityCode: serializer.fromJson<String>(json['cityCode']),
      zoneId: serializer.fromJson<String>(json['zoneId']),
      placeName: serializer.fromJson<String>(json['placeName']),
      departureAtUtc: serializer.fromJson<DateTime>(json['departureAtUtc']),
      plannedSunsetAtUtc: serializer.fromJson<DateTime>(
        json['plannedSunsetAtUtc'],
      ),
      note: serializer.fromJson<String>(json['note']),
      reminderAtUtc: serializer.fromJson<DateTime?>(json['reminderAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cityCode': serializer.toJson<String>(cityCode),
      'zoneId': serializer.toJson<String>(zoneId),
      'placeName': serializer.toJson<String>(placeName),
      'departureAtUtc': serializer.toJson<DateTime>(departureAtUtc),
      'plannedSunsetAtUtc': serializer.toJson<DateTime>(plannedSunsetAtUtc),
      'note': serializer.toJson<String>(note),
      'reminderAtUtc': serializer.toJson<DateTime?>(reminderAtUtc),
    };
  }

  PhotoTripRow copyWith({
    int? id,
    String? cityCode,
    String? zoneId,
    String? placeName,
    DateTime? departureAtUtc,
    DateTime? plannedSunsetAtUtc,
    String? note,
    Value<DateTime?> reminderAtUtc = const Value.absent(),
  }) => PhotoTripRow(
    id: id ?? this.id,
    cityCode: cityCode ?? this.cityCode,
    zoneId: zoneId ?? this.zoneId,
    placeName: placeName ?? this.placeName,
    departureAtUtc: departureAtUtc ?? this.departureAtUtc,
    plannedSunsetAtUtc: plannedSunsetAtUtc ?? this.plannedSunsetAtUtc,
    note: note ?? this.note,
    reminderAtUtc: reminderAtUtc.present
        ? reminderAtUtc.value
        : this.reminderAtUtc,
  );
  PhotoTripRow copyWithCompanion(PhotoTripsCompanion data) {
    return PhotoTripRow(
      id: data.id.present ? data.id.value : this.id,
      cityCode: data.cityCode.present ? data.cityCode.value : this.cityCode,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      placeName: data.placeName.present ? data.placeName.value : this.placeName,
      departureAtUtc: data.departureAtUtc.present
          ? data.departureAtUtc.value
          : this.departureAtUtc,
      plannedSunsetAtUtc: data.plannedSunsetAtUtc.present
          ? data.plannedSunsetAtUtc.value
          : this.plannedSunsetAtUtc,
      note: data.note.present ? data.note.value : this.note,
      reminderAtUtc: data.reminderAtUtc.present
          ? data.reminderAtUtc.value
          : this.reminderAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotoTripRow(')
          ..write('id: $id, ')
          ..write('cityCode: $cityCode, ')
          ..write('zoneId: $zoneId, ')
          ..write('placeName: $placeName, ')
          ..write('departureAtUtc: $departureAtUtc, ')
          ..write('plannedSunsetAtUtc: $plannedSunsetAtUtc, ')
          ..write('note: $note, ')
          ..write('reminderAtUtc: $reminderAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cityCode,
    zoneId,
    placeName,
    departureAtUtc,
    plannedSunsetAtUtc,
    note,
    reminderAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotoTripRow &&
          other.id == this.id &&
          other.cityCode == this.cityCode &&
          other.zoneId == this.zoneId &&
          other.placeName == this.placeName &&
          other.departureAtUtc == this.departureAtUtc &&
          other.plannedSunsetAtUtc == this.plannedSunsetAtUtc &&
          other.note == this.note &&
          other.reminderAtUtc == this.reminderAtUtc);
}

class PhotoTripsCompanion extends UpdateCompanion<PhotoTripRow> {
  final Value<int> id;
  final Value<String> cityCode;
  final Value<String> zoneId;
  final Value<String> placeName;
  final Value<DateTime> departureAtUtc;
  final Value<DateTime> plannedSunsetAtUtc;
  final Value<String> note;
  final Value<DateTime?> reminderAtUtc;
  const PhotoTripsCompanion({
    this.id = const Value.absent(),
    this.cityCode = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.placeName = const Value.absent(),
    this.departureAtUtc = const Value.absent(),
    this.plannedSunsetAtUtc = const Value.absent(),
    this.note = const Value.absent(),
    this.reminderAtUtc = const Value.absent(),
  });
  PhotoTripsCompanion.insert({
    this.id = const Value.absent(),
    required String cityCode,
    required String zoneId,
    required String placeName,
    required DateTime departureAtUtc,
    required DateTime plannedSunsetAtUtc,
    this.note = const Value.absent(),
    this.reminderAtUtc = const Value.absent(),
  }) : cityCode = Value(cityCode),
       zoneId = Value(zoneId),
       placeName = Value(placeName),
       departureAtUtc = Value(departureAtUtc),
       plannedSunsetAtUtc = Value(plannedSunsetAtUtc);
  static Insertable<PhotoTripRow> custom({
    Expression<int>? id,
    Expression<String>? cityCode,
    Expression<String>? zoneId,
    Expression<String>? placeName,
    Expression<int>? departureAtUtc,
    Expression<int>? plannedSunsetAtUtc,
    Expression<String>? note,
    Expression<int>? reminderAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cityCode != null) 'city_code': cityCode,
      if (zoneId != null) 'zone_id': zoneId,
      if (placeName != null) 'place_name': placeName,
      if (departureAtUtc != null) 'departure_at_utc': departureAtUtc,
      if (plannedSunsetAtUtc != null)
        'planned_sunset_at_utc': plannedSunsetAtUtc,
      if (note != null) 'note': note,
      if (reminderAtUtc != null) 'reminder_at_utc': reminderAtUtc,
    });
  }

  PhotoTripsCompanion copyWith({
    Value<int>? id,
    Value<String>? cityCode,
    Value<String>? zoneId,
    Value<String>? placeName,
    Value<DateTime>? departureAtUtc,
    Value<DateTime>? plannedSunsetAtUtc,
    Value<String>? note,
    Value<DateTime?>? reminderAtUtc,
  }) {
    return PhotoTripsCompanion(
      id: id ?? this.id,
      cityCode: cityCode ?? this.cityCode,
      zoneId: zoneId ?? this.zoneId,
      placeName: placeName ?? this.placeName,
      departureAtUtc: departureAtUtc ?? this.departureAtUtc,
      plannedSunsetAtUtc: plannedSunsetAtUtc ?? this.plannedSunsetAtUtc,
      note: note ?? this.note,
      reminderAtUtc: reminderAtUtc ?? this.reminderAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cityCode.present) {
      map['city_code'] = Variable<String>(cityCode.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (placeName.present) {
      map['place_name'] = Variable<String>(placeName.value);
    }
    if (departureAtUtc.present) {
      map['departure_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterdepartureAtUtc.toSql(departureAtUtc.value),
      );
    }
    if (plannedSunsetAtUtc.present) {
      map['planned_sunset_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterplannedSunsetAtUtc.toSql(
          plannedSunsetAtUtc.value,
        ),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (reminderAtUtc.present) {
      map['reminder_at_utc'] = Variable<int>(
        $PhotoTripsTable.$converterreminderAtUtcn.toSql(reminderAtUtc.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotoTripsCompanion(')
          ..write('id: $id, ')
          ..write('cityCode: $cityCode, ')
          ..write('zoneId: $zoneId, ')
          ..write('placeName: $placeName, ')
          ..write('departureAtUtc: $departureAtUtc, ')
          ..write('plannedSunsetAtUtc: $plannedSunsetAtUtc, ')
          ..write('note: $note, ')
          ..write('reminderAtUtc: $reminderAtUtc')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ForecastEveningsTable forecastEvenings = $ForecastEveningsTable(
    this,
  );
  late final $PhotoTripsTable photoTrips = $PhotoTripsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    forecastEvenings,
    photoTrips,
  ];
}

typedef $$ForecastEveningsTableCreateCompanionBuilder =
    ForecastEveningsCompanion Function({
      required String cityCode,
      required String localDate,
      required String zoneId,
      required DateTime sunsetAtUtc,
      required DateTime forecastHourUtc,
      required int cloudPct,
      required int rainPct,
      required String iconUrl,
      required String condition,
      required DateTime fetchedAtUtc,
      Value<int> rowid,
    });
typedef $$ForecastEveningsTableUpdateCompanionBuilder =
    ForecastEveningsCompanion Function({
      Value<String> cityCode,
      Value<String> localDate,
      Value<String> zoneId,
      Value<DateTime> sunsetAtUtc,
      Value<DateTime> forecastHourUtc,
      Value<int> cloudPct,
      Value<int> rainPct,
      Value<String> iconUrl,
      Value<String> condition,
      Value<DateTime> fetchedAtUtc,
      Value<int> rowid,
    });

class $$ForecastEveningsTableFilterComposer
    extends Composer<_$AppDatabase, $ForecastEveningsTable> {
  $$ForecastEveningsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cityCode => $composableBuilder(
    column: $table.cityCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get sunsetAtUtc =>
      $composableBuilder(
        column: $table.sunsetAtUtc,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get forecastHourUtc =>
      $composableBuilder(
        column: $table.forecastHourUtc,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get cloudPct => $composableBuilder(
    column: $table.cloudPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rainPct => $composableBuilder(
    column: $table.rainPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get condition => $composableBuilder(
    column: $table.condition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get fetchedAtUtc =>
      $composableBuilder(
        column: $table.fetchedAtUtc,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$ForecastEveningsTableOrderingComposer
    extends Composer<_$AppDatabase, $ForecastEveningsTable> {
  $$ForecastEveningsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cityCode => $composableBuilder(
    column: $table.cityCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sunsetAtUtc => $composableBuilder(
    column: $table.sunsetAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get forecastHourUtc => $composableBuilder(
    column: $table.forecastHourUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cloudPct => $composableBuilder(
    column: $table.cloudPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rainPct => $composableBuilder(
    column: $table.rainPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get condition => $composableBuilder(
    column: $table.condition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAtUtc => $composableBuilder(
    column: $table.fetchedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ForecastEveningsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ForecastEveningsTable> {
  $$ForecastEveningsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cityCode =>
      $composableBuilder(column: $table.cityCode, builder: (column) => column);

  GeneratedColumn<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get sunsetAtUtc =>
      $composableBuilder(
        column: $table.sunsetAtUtc,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, int> get forecastHourUtc =>
      $composableBuilder(
        column: $table.forecastHourUtc,
        builder: (column) => column,
      );

  GeneratedColumn<int> get cloudPct =>
      $composableBuilder(column: $table.cloudPct, builder: (column) => column);

  GeneratedColumn<int> get rainPct =>
      $composableBuilder(column: $table.rainPct, builder: (column) => column);

  GeneratedColumn<String> get iconUrl =>
      $composableBuilder(column: $table.iconUrl, builder: (column) => column);

  GeneratedColumn<String> get condition =>
      $composableBuilder(column: $table.condition, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get fetchedAtUtc =>
      $composableBuilder(
        column: $table.fetchedAtUtc,
        builder: (column) => column,
      );
}

class $$ForecastEveningsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ForecastEveningsTable,
          ForecastEveningRow,
          $$ForecastEveningsTableFilterComposer,
          $$ForecastEveningsTableOrderingComposer,
          $$ForecastEveningsTableAnnotationComposer,
          $$ForecastEveningsTableCreateCompanionBuilder,
          $$ForecastEveningsTableUpdateCompanionBuilder,
          (
            ForecastEveningRow,
            BaseReferences<
              _$AppDatabase,
              $ForecastEveningsTable,
              ForecastEveningRow
            >,
          ),
          ForecastEveningRow,
          PrefetchHooks Function()
        > {
  $$ForecastEveningsTableTableManager(
    _$AppDatabase db,
    $ForecastEveningsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ForecastEveningsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ForecastEveningsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ForecastEveningsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cityCode = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String> zoneId = const Value.absent(),
                Value<DateTime> sunsetAtUtc = const Value.absent(),
                Value<DateTime> forecastHourUtc = const Value.absent(),
                Value<int> cloudPct = const Value.absent(),
                Value<int> rainPct = const Value.absent(),
                Value<String> iconUrl = const Value.absent(),
                Value<String> condition = const Value.absent(),
                Value<DateTime> fetchedAtUtc = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ForecastEveningsCompanion(
                cityCode: cityCode,
                localDate: localDate,
                zoneId: zoneId,
                sunsetAtUtc: sunsetAtUtc,
                forecastHourUtc: forecastHourUtc,
                cloudPct: cloudPct,
                rainPct: rainPct,
                iconUrl: iconUrl,
                condition: condition,
                fetchedAtUtc: fetchedAtUtc,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cityCode,
                required String localDate,
                required String zoneId,
                required DateTime sunsetAtUtc,
                required DateTime forecastHourUtc,
                required int cloudPct,
                required int rainPct,
                required String iconUrl,
                required String condition,
                required DateTime fetchedAtUtc,
                Value<int> rowid = const Value.absent(),
              }) => ForecastEveningsCompanion.insert(
                cityCode: cityCode,
                localDate: localDate,
                zoneId: zoneId,
                sunsetAtUtc: sunsetAtUtc,
                forecastHourUtc: forecastHourUtc,
                cloudPct: cloudPct,
                rainPct: rainPct,
                iconUrl: iconUrl,
                condition: condition,
                fetchedAtUtc: fetchedAtUtc,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ForecastEveningsTable, ForecastEveningRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ForecastEveningsTable,
                    ForecastEveningRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ForecastEveningsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ForecastEveningsTable,
      ForecastEveningRow,
      $$ForecastEveningsTableFilterComposer,
      $$ForecastEveningsTableOrderingComposer,
      $$ForecastEveningsTableAnnotationComposer,
      $$ForecastEveningsTableCreateCompanionBuilder,
      $$ForecastEveningsTableUpdateCompanionBuilder,
      (
        ForecastEveningRow,
        BaseReferences<
          _$AppDatabase,
          $ForecastEveningsTable,
          ForecastEveningRow
        >,
      ),
      ForecastEveningRow,
      PrefetchHooks Function()
    >;
typedef $$PhotoTripsTableCreateCompanionBuilder = PhotoTripsCompanion Function({
  Value<int> id,
  required String cityCode,
  required String zoneId,
  required String placeName,
  required DateTime departureAtUtc,
  required DateTime plannedSunsetAtUtc,
  Value<String> note,
  Value<DateTime?> reminderAtUtc,
});
typedef $$PhotoTripsTableUpdateCompanionBuilder = PhotoTripsCompanion Function({
  Value<int> id,
  Value<String> cityCode,
  Value<String> zoneId,
  Value<String> placeName,
  Value<DateTime> departureAtUtc,
  Value<DateTime> plannedSunsetAtUtc,
  Value<String> note,
  Value<DateTime?> reminderAtUtc,
});

class $$PhotoTripsTableFilterComposer
    extends Composer<_$AppDatabase, $PhotoTripsTable> {
  $$PhotoTripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cityCode => $composableBuilder(
    column: $table.cityCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get placeName => $composableBuilder(
    column: $table.placeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get departureAtUtc =>
      $composableBuilder(
        column: $table.departureAtUtc,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int>
  get plannedSunsetAtUtc => $composableBuilder(
    column: $table.plannedSunsetAtUtc,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get reminderAtUtc =>
      $composableBuilder(
        column: $table.reminderAtUtc,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$PhotoTripsTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotoTripsTable> {
  $$PhotoTripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cityCode => $composableBuilder(
    column: $table.cityCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get placeName => $composableBuilder(
    column: $table.placeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get departureAtUtc => $composableBuilder(
    column: $table.departureAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get plannedSunsetAtUtc => $composableBuilder(
    column: $table.plannedSunsetAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderAtUtc => $composableBuilder(
    column: $table.reminderAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PhotoTripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotoTripsTable> {
  $$PhotoTripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cityCode =>
      $composableBuilder(column: $table.cityCode, builder: (column) => column);

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<String> get placeName =>
      $composableBuilder(column: $table.placeName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get departureAtUtc =>
      $composableBuilder(
        column: $table.departureAtUtc,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, int> get plannedSunsetAtUtc =>
      $composableBuilder(
        column: $table.plannedSunsetAtUtc,
        builder: (column) => column,
      );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get reminderAtUtc =>
      $composableBuilder(
        column: $table.reminderAtUtc,
        builder: (column) => column,
      );
}

class $$PhotoTripsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PhotoTripsTable,
          PhotoTripRow,
          $$PhotoTripsTableFilterComposer,
          $$PhotoTripsTableOrderingComposer,
          $$PhotoTripsTableAnnotationComposer,
          $$PhotoTripsTableCreateCompanionBuilder,
          $$PhotoTripsTableUpdateCompanionBuilder,
          (
            PhotoTripRow,
            BaseReferences<_$AppDatabase, $PhotoTripsTable, PhotoTripRow>,
          ),
          PhotoTripRow,
          PrefetchHooks Function()
        > {
  $$PhotoTripsTableTableManager(_$AppDatabase db, $PhotoTripsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotoTripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotoTripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotoTripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> cityCode = const Value.absent(),
                Value<String> zoneId = const Value.absent(),
                Value<String> placeName = const Value.absent(),
                Value<DateTime> departureAtUtc = const Value.absent(),
                Value<DateTime> plannedSunsetAtUtc = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime?> reminderAtUtc = const Value.absent(),
              }) => PhotoTripsCompanion(
                id: id,
                cityCode: cityCode,
                zoneId: zoneId,
                placeName: placeName,
                departureAtUtc: departureAtUtc,
                plannedSunsetAtUtc: plannedSunsetAtUtc,
                note: note,
                reminderAtUtc: reminderAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String cityCode,
                required String zoneId,
                required String placeName,
                required DateTime departureAtUtc,
                required DateTime plannedSunsetAtUtc,
                Value<String> note = const Value.absent(),
                Value<DateTime?> reminderAtUtc = const Value.absent(),
              }) => PhotoTripsCompanion.insert(
                id: id,
                cityCode: cityCode,
                zoneId: zoneId,
                placeName: placeName,
                departureAtUtc: departureAtUtc,
                plannedSunsetAtUtc: plannedSunsetAtUtc,
                note: note,
                reminderAtUtc: reminderAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PhotoTripsTable, PhotoTripRow>(table),
                  BaseReferences<_$AppDatabase, $PhotoTripsTable, PhotoTripRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PhotoTripsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PhotoTripsTable,
      PhotoTripRow,
      $$PhotoTripsTableFilterComposer,
      $$PhotoTripsTableOrderingComposer,
      $$PhotoTripsTableAnnotationComposer,
      $$PhotoTripsTableCreateCompanionBuilder,
      $$PhotoTripsTableUpdateCompanionBuilder,
      (
        PhotoTripRow,
        BaseReferences<_$AppDatabase, $PhotoTripsTable, PhotoTripRow>,
      ),
      PhotoTripRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ForecastEveningsTableTableManager get forecastEvenings =>
      $$ForecastEveningsTableTableManager(_db, _db.forecastEvenings);
  $$PhotoTripsTableTableManager get photoTrips =>
      $$PhotoTripsTableTableManager(_db, _db.photoTrips);
}
