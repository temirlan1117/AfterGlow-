import 'package:drift/drift.dart';

import '../local/app_database.dart';
import '../models/city.dart';
import '../models/photo_trip.dart';

class TripsRepository {
  TripsRepository(this._database);
  final AppDatabase _database;

  Stream<List<PhotoTrip>> watchAll() {
    return _all().watch().map(
      (rows) => rows.map(_fromRow).toList(growable: false),
    );
  }

  /// One-shot snapshot for reconciling background tasks without a subscription.
  Future<List<PhotoTrip>> findAll() async =>
      (await _all().get()).map(_fromRow).toList(growable: false);

  SimpleSelectStatement<$PhotoTripsTable, PhotoTripRow> _all() =>
      _database.select(_database.photoTrips)..orderBy([
        (table) => OrderingTerm.asc(table.departureAtUtc),
        (table) => OrderingTerm.asc(table.id),
      ]);

  Stream<PhotoTrip?> watchById(int id) =>
      _byId(id)
          .watchSingleOrNull()
          .map((row) => row == null ? null : _fromRow(row));

  /// Read the current trip before scheduling or showing a reminder.
  Future<PhotoTrip?> findById(int id) async {
    final row = await _byId(id).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  Future<int> create(TripDraft draft) =>
      _database.into(_database.photoTrips).insert(_toCompanion(draft));

  /// Returns false when the trip no longer exists; never recreates a deleted ID.
  Future<bool> update(int id, TripDraft draft) async =>
      await (_database.update(
        _database.photoTrips,
      )..where((table) => table.id.equals(id))).write(_toCompanion(draft)) ==
      1;

  Future<bool> delete(int id) async =>
      await (_database.delete(
        _database.photoTrips,
      )..where((table) => table.id.equals(id))).go() ==
      1;

  SimpleSelectStatement<$PhotoTripsTable, PhotoTripRow> _byId(int id) =>
      _database.select(_database.photoTrips)
        ..where((table) => table.id.equals(id));

  PhotoTripsCompanion _toCompanion(TripDraft draft) {
    final place = draft.placeName.trim();
    if (place.isEmpty || place.length > 200 || draft.zoneId.trim().isEmpty) {
      throw ArgumentError(
        'A place of 1–200 characters and a time zone are required',
      );
    }
    return PhotoTripsCompanion.insert(
      cityCode: draft.city.name,
      zoneId: draft.zoneId,
      placeName: place,
      departureAtUtc: draft.departureAtUtc,
      plannedSunsetAtUtc: draft.plannedSunsetAtUtc,
      note: Value(draft.note),
      // Value(null) deliberately clears a previously enabled reminder.
      reminderAtUtc: Value(draft.reminderAtUtc),
    );
  }

  PhotoTrip _fromRow(PhotoTripRow row) => PhotoTrip(
    id: row.id,
    city: City.values.byName(row.cityCode),
    zoneId: row.zoneId,
    placeName: row.placeName,
    departureAtUtc: row.departureAtUtc,
    plannedSunsetAtUtc: row.plannedSunsetAtUtc,
    note: row.note,
    reminderAtUtc: row.reminderAtUtc,
  );
}
