import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Store instants as epoch milliseconds and always return UTC, regardless of
/// the device's time zone. City-local dates are stored separately as text.
class UtcDateTimeConverter extends TypeConverter<DateTime, int> {
  const UtcDateTimeConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

@DataClassName('ForecastEveningRow')
class ForecastEvenings extends Table {
  TextColumn get cityCode => text()();
  TextColumn get localDate => text().withLength(min: 10, max: 10)();
  TextColumn get zoneId => text().withLength(min: 1)();
  IntColumn get sunsetAtUtc => integer().map(const UtcDateTimeConverter())();
  IntColumn get forecastHourUtc =>
      integer().map(const UtcDateTimeConverter())();
  IntColumn get cloudPct => integer().customConstraint(
    'NOT NULL CHECK (cloud_pct BETWEEN 0 AND 100)',
  )();
  IntColumn get rainPct => integer().customConstraint(
    'NOT NULL CHECK (rain_pct BETWEEN 0 AND 100)',
  )();
  TextColumn get iconUrl => text()();
  TextColumn get condition => text()();
  IntColumn get fetchedAtUtc => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {cityCode, localDate};
}

@DataClassName('PhotoTripRow')
class PhotoTrips extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cityCode => text()();
  TextColumn get zoneId => text().withLength(min: 1)();
  TextColumn get placeName => text().withLength(min: 1, max: 200)();
  IntColumn get departureAtUtc => integer().map(const UtcDateTimeConverter())();
  IntColumn get plannedSunsetAtUtc =>
      integer().map(const UtcDateTimeConverter())();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get reminderAtUtc =>
      integer().map(const UtcDateTimeConverter()).nullable()();
}

@DriftDatabase(tables: [ForecastEvenings, PhotoTrips])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'afterglow'));

  /// Allows isolated in-memory databases in tests and a separate connection
  /// for a future background worker.
  AppDatabase.withExecutor(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (m) => m.createAll());
}
