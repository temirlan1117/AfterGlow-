@Tags(['unit'])
library;

import 'dart:async';

import 'package:afterglow/core/notifications/trip_reminder_coordinator.dart';
import 'package:afterglow/core/notifications/trip_reminders.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/reminder_providers.dart';
import 'package:afterglow/features/settings/reminder_settings_controller.dart';
import 'package:afterglow/features/trips/trip_form_controller.dart';
import 'package:afterglow/features/trips/trips_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/reminder_fakes.dart';

class BlockingScheduler extends FakeScheduler {
  final started = Completer<void>();
  final release = Completer<void>();
  @override
  Future<void> schedule({
    required int tripId,
    required DateTime reminderAtUtc,
    required DateTime departureAtUtc,
  }) async {
    started.complete();
    await release.future;
    await super.schedule(
      tripId: tripId,
      reminderAtUtc: reminderAtUtc,
      departureAtUtc: departureAtUtc,
    );
  }
}

void main() {
  setUpAll(tz.initializeTimeZones);
  final now = DateTime.utc(2026, 12, 11, 9);
  final departure = now.add(const Duration(hours: 1));
  TripDraft draft({DateTime? at, bool enabled = true, DateTime? leaving}) =>
      TripDraft(
        city: City.bishkek,
        zoneId: 'Asia/Bishkek',
        placeName: 'Парк',
        note: '',
        departureAtUtc: leaving ?? departure,
        plannedSunsetAtUtc: departure.add(const Duration(hours: 1)),
        reminderAtUtc: enabled
            ? at ?? departure.subtract(const Duration(minutes: 15))
            : null,
      );
  late AppDatabase db;
  late TripsRepository trips;
  late FakeScheduler scheduler;
  late FakeNotifications notifications;
  late FakeReminderPreferences preferences;
  late TripReminderCoordinator coordinator;
  late ProviderContainer container;
  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    trips = TripsRepository(db);
    scheduler = FakeScheduler();
    notifications = FakeNotifications();
    preferences = FakeReminderPreferences();
    coordinator = TripReminderCoordinator(
      trips,
      scheduler,
      notifications,
      preferences,
      () => now,
    );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        reminderNotificationsProvider.overrideWithValue(notifications),
        tripReminderSchedulerProvider.overrideWithValue(scheduler),
        reminderPreferencesProvider.overrideWithValue(preferences),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('Editing departure replaces one task and removes the displayed notification', () async {
    final id = await trips.create(draft());
    await coordinator.syncTrip(id);
    await notifications.show((await trips.findById(id))!);
    final form = editTripFormProvider(id);
    container.listen(form, (_, _) {});
    await container.read(form.future);
    final controller = container.read(form.notifier);
    controller.setLocalDeparture(DateTime(2026, 12, 11), 16, 30);
    expect(await controller.save(), id);
    final saved = (await trips.findById(id))!;
    expect(saved.departureAtUtc, DateTime.utc(2026, 12, 11, 10, 30));
    expect(saved.reminderAtUtc, DateTime.utc(2026, 12, 11, 10, 15));
    expect(scheduler.pending, {id: saved.reminderAtUtc});
    expect(notifications.shown, isEmpty);
    expect(scheduler.cancelled, contains(id));
  });

  test(
    'Disabling a trip reminder cancels task and displayed notification',
    () async {
      final id = await trips.create(draft());
      await coordinator.syncTrip(id);
      await notifications.show((await trips.findById(id))!);
      final form = editTripFormProvider(id);
      container.listen(form, (_, _) {});
      await container.read(form.future);
      container.read(form.notifier).setReminderMinutes(null);
      expect(await container.read(form.notifier).save(), id);
      expect((await trips.findById(id))!.reminderAtUtc, isNull);
      expect(scheduler.pending, isEmpty);
      expect(notifications.shown, isEmpty);
    },
  );

  test(
    'Deleting a trip cancels work and notification; repeat deletion is safe',
    () async {
      final id = await trips.create(draft());
      await coordinator.syncTrip(id);
      await notifications.show((await trips.findById(id))!);
      container.listen(cancelTripProvider(id), (_, _) {});
      final controller = container.read(cancelTripProvider(id).notifier);
      expect(await controller.cancel(), isTrue);
      expect(await trips.findById(id), isNull);
      expect(scheduler.pending, isEmpty);
      expect(notifications.shown, isEmpty);
      expect(await controller.cancel(), isTrue);
    },
  );

  test('Failed platform cancellation does not undo deletion and attempts both plugins', () async {
    final id = await trips.create(draft());
    await coordinator.syncTrip(id);
    scheduler.failCancel = true;
    container.listen(cancelTripProvider(id), (_, _) {});
    expect(
      await container.read(cancelTripProvider(id).notifier).cancel(),
      isTrue,
    );
    expect(await trips.findById(id), isNull);
    expect(
      container.read(cancelTripProvider(id)).requireValue,
      contains('Выезд отменён'),
    );
    expect(notifications.cancelled, contains(id));
    await TripReminderWorker(
      trips,
      notifications,
      () => departure.subtract(const Duration(minutes: 10)),
      preferences,
    ).run(id, draft().reminderAtUtc!.millisecondsSinceEpoch);
    expect(notifications.shown, isEmpty);
  });

  test(
    'Global disable persists first; enable restores only future enabled trips',
    () async {
      final active = await trips.create(draft());
      final silent = await trips.create(draft(enabled: false));
      final expired = await trips.create(
        draft(leaving: now.subtract(const Duration(minutes: 1))),
      );
      await coordinator.syncTrip(active);
      await notifications.show((await trips.findById(active))!);
      await coordinator.setEnabled(false);
      expect(preferences.enabled, isFalse);
      expect(scheduler.pending, isEmpty);
      expect(notifications.shown, isEmpty);
      expect(scheduler.cancelled, containsAll([active, silent, expired]));
      expect(
        (await trips.findById(active))!.reminderAtUtc,
        draft().reminderAtUtc,
      );
      await coordinator.setEnabled(true);
      expect(preferences.enabled, isTrue);
      expect(scheduler.pending.keys, [active]);
      expect(notifications.requests, 1);
    },
  );

  test(
    'Permission denial cannot enable reminders or erase selected trip times',
    () async {
      final id = await trips.create(draft());
      preferences.enabled = false;
      notifications.allowed = false;
      await expectLater(
        coordinator.setEnabled(true),
        throwsA(isA<ReminderPermissionDenied>()),
      );
      expect(preferences.enabled, isFalse);
      expect(scheduler.pending, isEmpty);
      expect((await trips.findById(id))!.reminderAtUtc, draft().reminderAtUtc);
    },
  );

  test('Saving while globally disabled preserves reminder without asking permission', () async {
    final id = await trips.create(draft());
    preferences.enabled = false;
    final form = editTripFormProvider(id);
    container.listen(form, (_, _) {});
    await container.read(form.future);
    container.read(form.notifier).setNote('Офлайн');
    expect(await container.read(form.notifier).save(), id);
    expect(notifications.requests, 0);
    expect(scheduler.pending, isEmpty);
    expect((await trips.findById(id))!.reminderAtUtc, draft().reminderAtUtc);
    expect(
      container.read(form).requireValue.reminderWarning,
      contains('приостановлены'),
    );
  });

  test(
    'Worker rechecks global preference even when permission remains granted',
    () async {
      final id = await trips.create(draft());
      final worker = TripReminderWorker(
        trips,
        notifications,
        () => departure.subtract(const Duration(minutes: 10)),
        preferences,
      );
      preferences.enabled = false;
      await worker.run(id, draft().reminderAtUtc!.millisecondsSinceEpoch);
      expect(notifications.shown, isEmpty);
      preferences.enabled = true;
      await worker.run(id, draft().reminderAtUtc!.millisecondsSinceEpoch);
      expect(notifications.shown.single.id, id);
    },
  );

  test('Disable wins against an in-flight schedule and queue survives plugin failure', () async {
    final id = await trips.create(draft());
    final blocking = BlockingScheduler();
    final service = TripReminderCoordinator(
      trips,
      blocking,
      notifications,
      preferences,
      () => now,
    );
    final saving = service.syncTrip(id);
    await blocking.started.future;
    final disabling = service.setEnabled(false);
    blocking.release.complete();
    await saving;
    await disabling;
    expect(blocking.pending, isEmpty);
    expect(preferences.enabled, isFalse);
    scheduler.failCancel = true;
    await expectLater(coordinator.cancel(id), throwsStateError);
    scheduler.failCancel = false;
    await coordinator.cancel(id);
    expect(scheduler.cancelled, contains(id));
  });

  test('Settings show persisted disable after cancellation failure and retry cleanup', () async {
    final id = await trips.create(draft());
    await coordinator.syncTrip(id);
    container.listen(reminderSettingsProvider, (_, _) {});
    await container.read(reminderSettingsProvider.future);
    scheduler.failCancel = true;
    final controller = container.read(reminderSettingsProvider.notifier);
    await controller.setEnabled(false);
    var state = container.read(reminderSettingsProvider).requireValue;
    expect(state.enabled, isFalse);
    expect(state.message, contains('Повторите'));
    expect(notifications.cancelAllCount, 1);
    scheduler.failCancel = false;
    await controller.setEnabled(false);
    state = container.read(reminderSettingsProvider).requireValue;
    expect(state.enabled, isFalse);
    expect(state.message, isNull);
    expect(scheduler.pending, isEmpty);
  });

  test(
    'Settings write failure retains enabled value and existing work',
    () async {
      final id = await trips.create(draft());
      await coordinator.syncTrip(id);
      container.listen(reminderSettingsProvider, (_, _) {});
      await container.read(reminderSettingsProvider.future);
      preferences.failWrite = true;
      await container.read(reminderSettingsProvider.notifier).setEnabled(false);
      expect(
        container.read(reminderSettingsProvider).requireValue.enabled,
        isTrue,
      );
      expect(scheduler.pending.keys, [id]);
    },
  );
}
