@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ForecastEvening evening({
  City city = City.bishkek,
  int day = 7,
  int cloud = 20,
}) => ForecastEvening(
  city: city,
  localDate: '2026-12-${day.toString().padLeft(2, '0')}',
  zoneId: 'Asia/Bishkek',
  sunsetAtUtc: DateTime.utc(2026, 12, day, 11, 40),
  forecastHourUtc: DateTime.utc(2026, 12, day, 12),
  cloudPct: cloud,
  rainPct: 10,
  iconUrl: 'https://cdn.weatherapi.com/weather/64x64/day/116.png',
  condition: 'Переменная облачность',
);

ForecastSnapshot snapshot(List<ForecastEvening> evenings) => ForecastSnapshot(
  evenings: evenings,
  fetchedAtUtc: DateTime.utc(2026, 12, 6, 9, 30, 0, 123),
);

TripDraft draft({
  String place = 'Ала-Арча',
  String note = '',
  DateTime? reminder,
  int hour = 11,
}) => TripDraft(
  city: City.bishkek,
  zoneId: 'Asia/Bishkek',
  placeName: place,
  departureAtUtc: DateTime.utc(2026, 12, 7, hour, 10),
  plannedSunsetAtUtc: DateTime.utc(2026, 12, 7, 11, 40),
  note: note,
  reminderAtUtc: reminder,
);

void main() {
  group('In-memory repositories', () {
    late AppDatabase database;
    late LocalForecastRepository forecasts;
    late TripsRepository trips;

    setUp(() {
      database = AppDatabase.withExecutor(NativeDatabase.memory());
      forecasts = LocalForecastRepository(database);
      trips = TripsRepository(database);
    });
    tearDown(() => database.close());

    test('Forecast stream emits sorted committed batches and upserts without duplicates', () async {
      final list = StreamIterator(forecasts.watchCity(City.bishkek));
      addTearDown(list.cancel);
      expect(await list.moveNext(), isTrue);
      expect(list.current, isEmpty);

      await forecasts.upsert(
        City.bishkek,
        snapshot([evening(day: 8), evening()]),
      );
      expect(await list.moveNext(), isTrue);
      expect(list.current.map((row) => row.evening.localDate), [
        '2026-12-07',
        '2026-12-08',
      ]);

      await forecasts.upsert(City.bishkek, snapshot([evening(cloud: 70)]));
      expect(await list.moveNext(), isTrue);
      expect(list.current.length, 2);
      expect(list.current.first.evening.cloudPct, 70);
      expect(list.current.first.fetchedAtUtc, snapshot([]).fetchedAtUtc);
      expect(list.current.first.evening.sunsetAtUtc.isUtc, isTrue);
    });

    test(
      'Forecast key includes city; detail stream updates independently',
      () async {
        final detail = StreamIterator(
          forecasts.watchEvening(City.osh, '2026-12-07'),
        );
        addTearDown(detail.cancel);
        await detail.moveNext();
        expect(detail.current, isNull);
        await forecasts.upsert(City.bishkek, snapshot([evening()]));
        await forecasts.upsert(
          City.osh,
          snapshot([evening(city: City.osh, cloud: 45)]),
        );
        // Another city's write may invalidate this table's stream too.
        do {
          expect(await detail.moveNext(), isTrue);
        } while (detail.current == null);
        expect(detail.current!.evening.cloudPct, 45);
        expect(
          (await forecasts.findEvening(
            City.bishkek,
            '2026-12-07',
          ))!.evening.cloudPct,
          20,
        );
        expect(await forecasts.findEvening(City.karakol, '2026-12-07'), isNull);
      },
    );

    test('Invalid row rolls back the whole forecast batch', () async {
      await forecasts.upsert(City.bishkek, snapshot([evening()]));
      await expectLater(
        forecasts.upsert(
          City.bishkek,
          snapshot([evening(cloud: 70), evening(day: 8, cloud: 101)]),
        ),
        throwsA(anything),
      );
      expect(
        (await forecasts.findEvening(
          City.bishkek,
          '2026-12-07',
        ))!.evening.cloudPct,
        20,
      );
      expect(await forecasts.findEvening(City.bishkek, '2026-12-08'), isNull);
    });

    test(
      'Empty batch preserves cache and mixed-city batch is rejected',
      () async {
        await forecasts.upsert(City.bishkek, snapshot([evening()]));
        await forecasts.upsert(City.bishkek, snapshot([]));
        await expectLater(
          forecasts.upsert(City.bishkek, snapshot([evening(city: City.osh)])),
          throwsArgumentError,
        );
        expect(
          await forecasts.findEvening(City.bishkek, '2026-12-07'),
          isNotNull,
        );
        expect(await forecasts.findEvening(City.osh, '2026-12-07'), isNull);
      },
    );

    test(
      'Trip observers follow create, edit, reminder clearing and deletion',
      () async {
        final list = StreamIterator(trips.watchAll());
        addTearDown(list.cancel);
        await list.moveNext();
        expect(list.current, isEmpty);
        final id = await trips.create(
          draft(
            place: '  Ала-Арча  ',
            reminder: DateTime.utc(2026, 12, 7, 10, 50),
          ),
        );
        await list.moveNext();
        expect(list.current.single.placeName, 'Ала-Арча');
        expect(list.current.single.reminderAtUtc!.isUtc, isTrue);

        final detail = StreamIterator(trips.watchById(id));
        addTearDown(detail.cancel);
        await detail.moveNext();
        expect(detail.current!.id, id);
        expect(
          await trips.update(id, draft(note: 'Взять штатив', hour: 10)),
          isTrue,
        );
        await detail.moveNext();
        expect(detail.current!.note, 'Взять штатив');
        expect(detail.current!.departureAtUtc.hour, 10);
        expect(detail.current!.reminderAtUtc, isNull);
        await list.moveNext();
        expect(list.current.single.note, 'Взять штатив');

        expect(await trips.delete(id), isTrue);
        await detail.moveNext();
        expect(detail.current, isNull);
        await list.moveNext();
        expect(list.current, isEmpty);
        expect(await trips.findById(id), isNull);
        expect(await trips.update(id, draft()), isFalse);
        expect(await trips.delete(id), isFalse);
      },
    );

    test(
      'Trips are independent of forecasts and sorted by departure',
      () async {
        final late = await trips.create(draft(hour: 11));
        final early = await trips.create(draft(hour: 9));
        expect((await trips.watchAll().first).map((trip) => trip.id), [
          early,
          late,
        ]);
        expect((await forecasts.watchCity(City.bishkek).first), isEmpty);
        expect(() => trips.create(draft(place: '   ')), throwsArgumentError);
      },
    );

    test(
      'Providers share an overridden database without platform initialization',
      () async {
        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(database)],
        );
        addTearDown(container.dispose);
        final repository = container.read(tripsRepositoryProvider);
        final id = await repository.create(draft());
        expect((await trips.findById(id))!.placeName, 'Ала-Арча');
        await container
            .read(localForecastRepositoryProvider)
            .upsert(City.bishkek, snapshot([evening()]));
        expect(
          await forecasts.findEvening(City.bishkek, '2026-12-07'),
          isNotNull,
        );
      },
    );
  });

  test(
    'Forecast and trip persist after closing and reopening a real SQLite file',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'afterglow_database_test_',
      );
      final file = File('${directory.path}/afterglow.sqlite');
      var disk = AppDatabase.withExecutor(NativeDatabase(file));
      try {
        await LocalForecastRepository(disk)
            .upsert(City.bishkek, snapshot([evening()]));
        final id = await TripsRepository(disk).create(draft(note: 'Офлайн'));
        await disk.close();
        disk = AppDatabase.withExecutor(NativeDatabase(file));
        expect((await TripsRepository(disk).findById(id))!.note, 'Офлайн');
        final restored = await LocalForecastRepository(disk)
            .findEvening(City.bishkek, '2026-12-07');
        expect(restored!.fetchedAtUtc, snapshot([]).fetchedAtUtc);
        expect(restored.evening.sunsetAtUtc.isUtc, isTrue);
        expect(disk.schemaVersion, 1);
      } finally {
        await disk.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
