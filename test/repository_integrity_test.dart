@Tags(['unit'])
library;

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/offline_forecast_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements ForecastRepository {}

void main() {
  late AppDatabase db;
  late LocalForecastRepository forecasts;
  late TripsRepository trips;
  final fetched = DateTime.utc(2026, 12, 10, 8);
  ForecastEvening evening(City city, int day) => ForecastEvening(
    city: city,
    localDate: '2026-12-$day',
    zoneId: 'Asia/Bishkek',
    sunsetAtUtc: DateTime.utc(2026, 12, day, 11),
    forecastHourUtc: DateTime.utc(2026, 12, day, 11),
    cloudPct: 25,
    rainPct: 10,
    iconUrl: '',
    condition: 'Ясно',
  );
  ForecastSnapshot snapshot(List<ForecastEvening> values, {DateTime? at}) =>
      ForecastSnapshot(evenings: values, fetchedAtUtc: at ?? fetched);
  TripDraft trip({
    String place = 'Парк',
    String note = 'Штатив',
    int hour = 10,
  }) => TripDraft(
    city: City.bishkek,
    zoneId: 'Asia/Bishkek',
    placeName: place,
    note: note,
    departureAtUtc: DateTime.utc(2026, 12, 11, hour),
    plannedSunsetAtUtc: DateTime.utc(2026, 12, 11, 11),
    reminderAtUtc: DateTime.utc(
      2026,
      12,
      11,
      hour,
    ).subtract(const Duration(minutes: 15)),
  );
  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    forecasts = LocalForecastRepository(db);
    trips = TripsRepository(db);
  });
  tearDown(() => db.close());

  test('Partially refreshed cache reports oldest timestamp until every row is updated', () async {
    final remote = MockRemote();
    final offline = OfflineForecastRepository(remote: remote, local: forecasts);
    await forecasts.upsert(
      City.bishkek,
      snapshot([evening(City.bishkek, 11), evening(City.bishkek, 12)]),
    );
    final later = fetched.add(const Duration(hours: 1));
    await forecasts.upsert(
      City.bishkek,
      snapshot([evening(City.bishkek, 11)], at: later),
    );
    expect(
      (await offline.watchCity(City.bishkek).first)!.fetchedAtUtc,
      fetched,
    );
    await forecasts.upsert(
      City.bishkek,
      snapshot([evening(City.bishkek, 12)], at: later),
    );
    expect((await offline.watchCity(City.bishkek).first)!.fetchedAtUtc, later);
    verifyNever(() => remote.fetch(City.bishkek));
  });

  test(
    'Rejected city replacement cannot delete cached days or modify saved trips',
    () async {
      await forecasts.upsert(
        City.bishkek,
        snapshot([evening(City.bishkek, 11)]),
      );
      await forecasts.upsert(City.osh, snapshot([evening(City.osh, 12)]));
      final id = await trips.create(trip());
      await expectLater(
        forecasts.replaceCity(City.bishkek, snapshot([evening(City.osh, 13)])),
        throwsArgumentError,
      );
      expect(
        (await forecasts.watchCity(City.bishkek).first)
            .single
            .evening
            .localDate,
        '2026-12-11',
      );
      expect(
        (await forecasts.watchCity(City.osh).first).single.evening.localDate,
        '2026-12-12',
      );
      await forecasts.replaceCity(City.bishkek, snapshot([]));
      final saved = (await trips.findById(id))!;
      expect(saved.note, 'Штатив');
      expect(saved.departureAtUtc, trip().departureAtUtc);
      expect(saved.reminderAtUtc, trip().reminderAtUtc);
    },
  );

  test(
    'Invalid trip update preserves all previously committed fields',
    () async {
      final id = await trips.create(trip());
      await expectLater(
        trips.update(id, trip(place: 'x' * 201, note: 'Не сохранить', hour: 9)),
        throwsArgumentError,
      );
      final saved = (await trips.findById(id))!;
      expect(saved.placeName, 'Парк');
      expect(saved.note, 'Штатив');
      expect(saved.departureAtUtc, trip().departureAtUtc);
      expect(saved.reminderAtUtc, trip().reminderAtUtc);
    },
  );

  test(
    'Equal departure times have stable ID order in both snapshots and streams',
    () async {
      final first = await trips.create(trip());
      final second = await trips.create(trip(place: 'Гора'));
      final early = await trips.create(trip(place: 'Озеро', hour: 9));
      expect((await trips.findAll()).map((value) => value.id), [
        early,
        first,
        second,
      ]);
      expect((await trips.watchAll().first).map((value) => value.id), [
        early,
        first,
        second,
      ]);
      await trips.update(second, trip(place: 'Гора', hour: 8));
      expect((await trips.findAll()).map((value) => value.id), [
        second,
        early,
        first,
      ]);
    },
  );
}
