import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../models/city.dart';
import '../models/forecast_evening.dart';

class CachedForecastEvening {
  const CachedForecastEvening({
    required this.evening,
    required this.fetchedAtUtc,
  });
  final ForecastEvening evening;
  final DateTime fetchedAtUtc;
}

class LocalForecastRepository {
  LocalForecastRepository(this._database);
  final AppDatabase _database;

  Stream<List<CachedForecastEvening>> watchCity(City city) {
    final query = _database.select(_database.forecastEvenings)
      ..where((table) => table.cityCode.equals(city.name))
      ..orderBy([(table) => OrderingTerm.asc(table.sunsetAtUtc)]);
    return query.watch().map(
      (rows) => rows.map(_fromRow).toList(growable: false),
    );
  }

  Stream<CachedForecastEvening?> watchEvening(City city, String localDate) =>
      _eveningQuery(
        city,
        localDate,
      ).watchSingleOrNull().map((row) => row == null ? null : _fromRow(row));

  Future<CachedForecastEvening?> findEvening(
    City city,
    String localDate,
  ) async {
    final row = await _eveningQuery(city, localDate).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  SimpleSelectStatement<$ForecastEveningsTable, ForecastEveningRow>
  _eveningQuery(City city, String localDate) =>
      _database.select(_database.forecastEvenings)..where(
        (table) =>
            table.cityCode.equals(city.name) &
            table.localDate.equals(localDate),
      );

  /// Local write primitive for the next stage's API-to-database refresh.
  /// Observers receive the committed batch, never a partially written forecast.
  /// Empty input preserves existing rows; expiration/refresh policy is separate.
  Future<void> upsert(City city, ForecastSnapshot snapshot) async {
    if (snapshot.evenings.any((evening) => evening.city != city)) {
      throw ArgumentError('Every evening must belong to the selected city');
    }
    await _database.transaction(() async {
      await _database.batch((batch) {
        batch.insertAllOnConflictUpdate(_database.forecastEvenings, [
          for (final evening in snapshot.evenings)
            ForecastEveningsCompanion.insert(
              cityCode: evening.city.name,
              localDate: evening.localDate,
              zoneId: evening.zoneId,
              sunsetAtUtc: evening.sunsetAtUtc,
              forecastHourUtc: evening.forecastHourUtc,
              cloudPct: evening.cloudPct,
              rainPct: evening.rainPct,
              iconUrl: evening.iconUrl,
              condition: evening.condition,
              fetchedAtUtc: snapshot.fetchedAtUtc,
            ),
        ]);
      });
    });
  }

  /// Reconcile one successful API response atomically. Failed requests never
  /// reach this method. Other cities and photo trips are unaffected.
  Future<void> replaceCity(City city, ForecastSnapshot snapshot) async {
    await _database.transaction(() async {
      await upsert(city, snapshot);
      final dates = snapshot.evenings
          .map((evening) => evening.localDate)
          .toList();
      await (_database.delete(_database.forecastEvenings)..where((table) {
            final sameCity = table.cityCode.equals(city.name);
            return dates.isEmpty
                ? sameCity
                : sameCity & table.localDate.isNotIn(dates);
          }))
          .go();
    });
  }

  CachedForecastEvening _fromRow(ForecastEveningRow row) =>
      CachedForecastEvening(
        fetchedAtUtc: row.fetchedAtUtc,
        evening: ForecastEvening(
          city: City.values.byName(row.cityCode),
          localDate: row.localDate,
          zoneId: row.zoneId,
          sunsetAtUtc: row.sunsetAtUtc,
          forecastHourUtc: row.forecastHourUtc,
          cloudPct: row.cloudPct,
          rainPct: row.rainPct,
          iconUrl: row.iconUrl,
          condition: row.condition,
        ),
      );
}
