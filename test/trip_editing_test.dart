@Tags(['unit'])
library;

import 'support/reminder_fakes.dart';

import 'dart:io';

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/features/trips/trip_form_controller.dart';
import 'package:afterglow/features/trips/trips_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as tz;

class FailingTrips extends Mock implements TripsRepository {}

TripDraft oldTrip() => TripDraft(
  city: City.osh,
  zoneId: 'Asia/Bishkek',
  placeName: 'Гора',
  note: 'Старая заметка',
  departureAtUtc: DateTime.utc(2026, 12, 1, 10),
  plannedSunsetAtUtc: DateTime.utc(2026, 12, 1, 11),
  reminderAtUtc: DateTime.utc(2026, 12, 1, 9, 30),
);

void main() {
  setUpAll(tz.initializeTimeZones);
  test('Reopened disk database supports editing, streams and cancellation without forecast', () async {
    final directory = await Directory.systemTemp.createTemp(
      'afterglow_trip_edit_',
    );
    final file = File('${directory.path}/trips.sqlite');
    var db = AppDatabase.withExecutor(NativeDatabase(file));
    ProviderContainer? container;
    try {
      final id = await TripsRepository(db).create(oldTrip());
      await db.close();
      db = AppDatabase.withExecutor(NativeDatabase(file));
      container = ProviderContainer(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 9)),
        ],
      );
      container.listen(tripsProvider, (_, _) {});
      expect((await container.read(tripsProvider.future)).single.id, id);
      final provider = editTripFormProvider(id);
      container.listen(provider, (_, _) {});
      final initial = await container.read(provider.future);
      expect(initial.place, 'Гора');
      final controller = container.read(provider.notifier);
      controller.setNote('Заметка без сети');
      controller.setPlace('Новое место');
      expect(await controller.save(), id);
      final updated = (await TripsRepository(db).findById(id))!;
      expect(updated.note, 'Заметка без сети');
      expect(updated.reminderAtUtc, oldTrip().reminderAtUtc);
      expect(updated.departureAtUtc, oldTrip().departureAtUtc);
      expect((await TripsRepository(db).watchAll().first).length, 1);
      container.dispose();
      container = null;
      await db.close();
      db = AppDatabase.withExecutor(NativeDatabase(file));
      expect(
        (await TripsRepository(db).findById(id))!.placeName,
        'Новое место',
      );
      container = ProviderContainer(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      container.listen(cancelTripProvider(id), (_, _) {});
      expect(
        await container.read(cancelTripProvider(id).notifier).cancel(),
        isTrue,
      );
      expect(await TripsRepository(db).findById(id), isNull);
    } finally {
      container?.dispose();
      await db.close();
      await directory.delete(recursive: true);
    }
  });

  test('Editing a deleted trip cannot recreate it', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    final id = await TripsRepository(db).create(oldTrip());
    final container = ProviderContainer(
      overrides: [
        ...reminderTestOverrides,
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    final provider = editTripFormProvider(id);
    container.listen(provider, (_, _) {});
    try {
      await container.read(provider.future);
      await TripsRepository(db).delete(id);
      final controller = container.read(provider.notifier);
      controller.setNote('Не восстановить');
      expect(await controller.save(), isNull);
      expect(
        container.read(provider).requireValue.saveError,
        contains('уже отменён'),
      );
      expect(await TripsRepository(db).watchAll().first, isEmpty);
      container.invalidate(provider);
      await expectLater(
        container.read(provider.future),
        throwsA(isA<TripFormException>()),
      );
    } finally {
      container.dispose();
      await db.close();
    }
  });

  test(
    'Historical note editing does not allow changing departure into the past',
    () async {
      final db = AppDatabase.withExecutor(NativeDatabase.memory());
      final id = await TripsRepository(db).create(oldTrip());
      final container = ProviderContainer(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 9)),
        ],
      );
      final provider = editTripFormProvider(id);
      container.listen(provider, (_, _) {});
      try {
        await container.read(provider.future);
        final controller = container.read(provider.notifier);
        controller.setLocalDeparture(DateTime(2026, 12, 1), 15, 30);
        expect(await controller.save(), isNull);
        expect(
          container.read(provider).requireValue.errors['departure'],
          isNotNull,
        );
        expect(
          (await TripsRepository(db).findById(id))!.departureAtUtc,
          oldTrip().departureAtUtc,
        );
      } finally {
        container.dispose();
        await db.close();
      }
    },
  );

  test('Cancellation failure can be retried', () async {
    final repository = FailingTrips();
    when(() => repository.delete(1)).thenThrow(StateError('Disk failure'));
    final container = ProviderContainer(
      overrides: [
        ...reminderTestOverrides,
        tripsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    container.listen(cancelTripProvider(1), (_, _) {});
    try {
      final controller = container.read(cancelTripProvider(1).notifier);
      expect(await controller.cancel(), isFalse);
      expect(container.read(cancelTripProvider(1)).hasError, isTrue);
      when(() => repository.delete(1)).thenAnswer((_) async => true);
      expect(await controller.cancel(), isTrue);
      expect(container.read(cancelTripProvider(1)).hasError, isFalse);
    } finally {
      container.dispose();
    }
  });
}
