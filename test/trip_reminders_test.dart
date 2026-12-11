@Tags(['unit'])
library;

import 'support/reminder_fakes.dart';

import 'package:afterglow/core/notifications/android_trip_reminders.dart';
import 'package:afterglow/core/notifications/trip_reminders.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/reminder_providers.dart';
import 'package:afterglow/features/trips/trip_form_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:workmanager/workmanager.dart';

import 'support/trip_fixture.dart';

class MockWorkmanager extends Mock implements Workmanager {}

void main() {
  setUpAll(tz.initializeTimeZones);

  group('Saving a trip with reminders', () {
    late AppDatabase db;
    late ProviderContainer container;
    late FakeNotifications notifications;
    late FakeScheduler scheduler;
    final provider = tripFormProvider((
      cityCode: 'bishkek',
      date: '2026-12-10',
    ));
    setUp(() async {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      await LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot);
      notifications = FakeNotifications();
      scheduler = FakeScheduler();
      container = ProviderContainer(
        overrides: [
          reminderPreferencesProvider.overrideWithValue(
            FakeReminderPreferences(),
          ),
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => tripTestNow),
          reminderNotificationsProvider.overrideWithValue(notifications),
          tripReminderSchedulerProvider.overrideWithValue(scheduler),
        ],
      );
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
      container.read(provider.notifier).setPlace('Парк');
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test(
      'Off by default: save does not ask permission or schedule work',
      () async {
        final id = await container.read(provider.notifier).save();
        expect(id, isNotNull);
        expect(notifications.requests, 0);
        expect(scheduler.id, isNull);
      },
    );

    test('Chosen lead follows departure and UTC reminder is saved before scheduling', () async {
      final controller = container.read(provider.notifier);
      controller.setReminderMinutes(30);
      controller.setLocalDeparture(DateTime(2026, 12, 10), 16, 30);
      final id = await controller.save();
      final trip = (await TripsRepository(db).findById(id!))!;
      expect(trip.reminderAtUtc, DateTime.utc(2026, 12, 10, 10));
      expect(scheduler.id, id);
      expect(scheduler.reminder, trip.reminderAtUtc);
      expect(notifications.requests, 1);
    });

    for (final failure in [false, true]) {
      test(
        'Permission ${failure ? 'error' : 'denial'} still saves without reminder',
        () async {
          notifications.allowed = false;
          notifications.fail = failure;
          final controller = container.read(provider.notifier);
          controller.setReminderMinutes(15);
          final id = await controller.save();
          expect(id, isNotNull);
          expect(
            (await TripsRepository(db).findById(id!))!.reminderAtUtc,
            isNull,
          );
          expect(scheduler.id, isNull);
          expect(
            container.read(provider).requireValue.reminderWarning,
            contains('без напоминания'),
          );
        },
      );
    }

    test(
      'Scheduling failure reports saved trip and blocks duplicate insertion',
      () async {
        scheduler.fail = true;
        final controller = container.read(provider.notifier);
        controller.setReminderMinutes(5);
        expect(await controller.save(), isNotNull);
        expect(
          container.read(provider).requireValue.reminderWarning,
          contains('не удалось обновить'),
        );
        expect(await controller.save(), isNull);
        expect(await TripsRepository(db).watchAll().first, hasLength(1));
      },
    );
  });

  test('Worker reads current SQLite data and skips stale, disabled, deleted or expired trips', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    final repository = TripsRepository(db);
    final notifications = FakeNotifications();
    final departure = DateTime.utc(2026, 12, 10, 11);
    final reminder = departure.subtract(const Duration(minutes: 15));
    var now = reminder;
    TripDraft draft({
      String place = 'Парк',
      DateTime? at,
      bool enabled = true,
    }) => TripDraft(
      city: City.bishkek,
      zoneId: 'Asia/Bishkek',
      placeName: place,
      departureAtUtc: departure,
      plannedSunsetAtUtc: tripTestEvening.sunsetAtUtc,
      note: '',
      reminderAtUtc: enabled ? (at ?? reminder) : null,
    );
    final worker = TripReminderWorker(
      repository,
      notifications,
      () => now,
      FakeReminderPreferences(),
    );
    try {
      final id = await repository.create(draft());
      await repository.update(id, draft(place: 'Новое место'));
      await worker.run(id, reminder.millisecondsSinceEpoch);
      expect(notifications.shown.single.placeName, 'Новое место');
      notifications.shown.clear();
      notifications.allowed = false;
      await worker.run(id, reminder.millisecondsSinceEpoch);
      notifications.allowed = true;
      now = reminder.subtract(const Duration(seconds: 1));
      await worker.run(id, reminder.millisecondsSinceEpoch);
      now = departure;
      await worker.run(id, reminder.millisecondsSinceEpoch);
      now = reminder;
      await repository.update(
        id,
        draft(at: reminder.subtract(const Duration(minutes: 5))),
      );
      await worker.run(id, reminder.millisecondsSinceEpoch);
      await repository.update(id, draft(enabled: false));
      await worker.run(id, reminder.millisecondsSinceEpoch);
      await repository.delete(id);
      await worker.run(id, reminder.millisecondsSinceEpoch);
      expect(notifications.shown, isEmpty);
    } finally {
      await db.close();
    }
  });

  test(
    'WorkManager receives unique offline job, UTC delay and replace policy',
    () async {
      final workmanager = MockWorkmanager();
      final now = DateTime.utc(2026, 12, 10, 10);
      final reminder = now.add(const Duration(minutes: 15));
      final departure = reminder.add(const Duration(minutes: 15));
      when(() => workmanager.initialize(tripReminderDispatcher))
          .thenAnswer((_) async {});
      when(
        () => workmanager.registerOneOffTask(
          tripReminderWorkName(7),
          tripReminderTask,
          existingWorkPolicy: ExistingWorkPolicy.replace,
          tag: tripReminderTask,
          initialDelay: any(named: 'initialDelay'),
          inputData: any(named: 'inputData'),
        ),
      ).thenAnswer((_) async {});
      final scheduler = AndroidTripReminderScheduler(
        workmanager: workmanager,
        clock: () => now,
      );
      await scheduler.schedule(
        tripId: 7,
        reminderAtUtc: reminder,
        departureAtUtc: departure,
      );
      verify(
        () => workmanager.registerOneOffTask(
          'afterglow.trip.7',
          tripReminderTask,
          existingWorkPolicy: ExistingWorkPolicy.replace,
          tag: tripReminderTask,
          initialDelay: const Duration(minutes: 15),
          inputData: {
            'tripId': 7,
            'reminderAtMillis': reminder.millisecondsSinceEpoch,
          },
        ),
      ).called(1);
      await scheduler.schedule(
        tripId: 7,
        reminderAtUtc: now.subtract(const Duration(minutes: 5)),
        departureAtUtc: departure,
      );
      verify(
        () => workmanager.registerOneOffTask(
          'afterglow.trip.7',
          tripReminderTask,
          existingWorkPolicy: ExistingWorkPolicy.replace,
          tag: tripReminderTask,
          initialDelay: Duration.zero,
          inputData: any(named: 'inputData'),
        ),
      ).called(1);
      await scheduler.schedule(
        tripId: 7,
        reminderAtUtc: reminder,
        departureAtUtc: now,
      );
      verify(() => workmanager.initialize(tripReminderDispatcher)).called(1);
      verifyNoMoreInteractions(workmanager);
    },
  );

  test('Cancellation targets the trip unique name or reminder tag', () async {
    final workmanager = MockWorkmanager();
    when(() => workmanager.cancelByUniqueName('afterglow.trip.7'))
        .thenAnswer((_) async {});
    when(() => workmanager.cancelByTag(tripReminderTask))
        .thenAnswer((_) async {});
    final scheduler = AndroidTripReminderScheduler(workmanager: workmanager);
    await scheduler.cancel(7);
    await scheduler.cancelAll();
    verify(() => workmanager.cancelByUniqueName('afterglow.trip.7')).called(1);
    verify(() => workmanager.cancelByTag(tripReminderTask)).called(1);
    verifyNoMoreInteractions(workmanager);
  });
}
