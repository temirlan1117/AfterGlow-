@Tags(['unit'])
library;

import 'support/reminder_fakes.dart';

import 'dart:async';

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/features/trips/trip_form_controller.dart';
import 'package:afterglow/features/trips/trip_validation.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/trip_fixture.dart';

class MockTrips extends Mock implements TripsRepository {}

TripDraft draft({
  String place = 'Парк',
  String note = '',
  DateTime? departure,
}) => TripDraft(
  city: City.bishkek,
  zoneId: 'Asia/Bishkek',
  placeName: place,
  note: note,
  departureAtUtc: departure ?? defaultDeparture(tripTestEvening.sunsetAtUtc),
  plannedSunsetAtUtc: tripTestEvening.sunsetAtUtc,
);

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
    registerFallbackValue(draft());
  });

  test('Default departure is thirty minutes before sunset across midnight', () {
    expect(
      defaultDeparture(DateTime.utc(2026, 12, 10, 0, 10)),
      DateTime.utc(2026, 12, 9, 23, 40),
    );
  });
  test('Place, note and departure boundaries are validated', () {
    expect(validateTrip(draft(place: '   '), tripTestNow)['place'], isNotNull);
    expect(
      validateTrip(draft(place: 'x' * 201), tripTestNow)['place'],
      isNotNull,
    );
    expect(
      validateTrip(draft(note: 'x' * 2001), tripTestNow)['note'],
      isNotNull,
    );
    expect(
      validateTrip(draft(departure: tripTestNow), tripTestNow)['departure'],
      isNotNull,
    );
    expect(
      validateTrip(
        draft(departure: tripTestEvening.sunsetAtUtc),
        tripTestNow,
      )['departure'],
      isNotNull,
    );
    expect(validateTrip(draft(), tripTestNow), isEmpty);
  });

  group('Form controller with SQLite', () {
    late AppDatabase db;
    late ProviderContainer container;
    var now = tripTestNow;
    final provider = tripFormProvider((
      cityCode: 'bishkek',
      date: '2026-12-10',
    ));
    setUp(() async {
      now = tripTestNow;
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      await LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot);
      container = ProviderContainer(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('Local time change stores UTC; valid offline save trims place and keeps note', () async {
      final controller = container.read(provider.notifier);
      expect(container.read(provider).requireValue.localDeparture.hour, 17);
      expect(container.read(provider).requireValue.localDeparture.minute, 10);
      controller.setPlace('  Ала-Арча  ');
      controller.setNote('Взять штатив');
      controller.setLocalDeparture(DateTime(2026, 12, 10), 16, 25);
      final id = await controller.save();
      final saved = (await TripsRepository(db).findById(id!))!;
      expect(saved.placeName, 'Ала-Арча');
      expect(saved.note, 'Взять штатив');
      expect(saved.departureAtUtc, DateTime.utc(2026, 12, 10, 10, 25));
      expect(saved.reminderAtUtc, isNull);
      expect(await controller.save(), isNull);
      expect((await TripsRepository(db).watchAll().first).length, 1);
    });
    test('Invalid form creates no row and revalidates against current time on save', () async {
      final controller = container.read(provider.notifier);
      expect(await controller.save(), isNull);
      expect(container.read(provider).requireValue.errors['place'], isNotNull);
      controller.setPlace('Парк');
      now = tripTestEvening.sunsetAtUtc;
      expect(await controller.save(), isNull);
      expect(
        container.read(provider).requireValue.errors['departure'],
        contains('закат уже прошёл'),
      );
      expect(await TripsRepository(db).watchAll().first, isEmpty);
    });
    test('Missing or expired cached evening cannot initialize form', () async {
      final missing = tripFormProvider((cityCode: 'osh', date: '2026-12-10'));
      container.listen(missing, (_, _) {});
      await expectLater(
        container.read(missing.future),
        throwsA(isA<TripFormException>()),
      );
      now = tripTestEvening.sunsetAtUtc;
      container.invalidate(provider);
      await expectLater(
        container.read(provider.future),
        throwsA(isA<TripFormException>()),
      );
    });
  });

  test('Pending save blocks duplicate submissions; failed save retains fields for retry', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    final trips = MockTrips();
    await LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot);
    final container = ProviderContainer(
      overrides: [
        ...reminderTestOverrides,
        appDatabaseProvider.overrideWithValue(db),
        tripsRepositoryProvider.overrideWithValue(trips),
        clockProvider.overrideWithValue(() => tripTestNow),
      ],
    );
    final provider = tripFormProvider((
      cityCode: 'bishkek',
      date: '2026-12-10',
    ));
    container.listen(provider, (_, _) {});
    try {
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      controller.setPlace('Парк');
      controller.setNote('Камера');
      final pending = Completer<int>();
      when(() => trips.create(any())).thenAnswer((_) => pending.future);
      final first = controller.save();
      expect(container.read(provider).requireValue.isSaving, isTrue);
      expect(await controller.save(), isNull);
      controller.setPlace('Не должно измениться');
      pending.completeError(StateError('Disk write failed'));
      expect(await first, isNull);
      expect(container.read(provider).requireValue.place, 'Парк');
      expect(container.read(provider).requireValue.note, 'Камера');
      expect(container.read(provider).requireValue.saveError, isNotNull);
      when(() => trips.create(any())).thenAnswer((_) async => 42);
      expect(await controller.save(), 42);
      verify(() => trips.create(any())).called(2);
    } finally {
      container.dispose();
      await db.close();
    }
  });
}
