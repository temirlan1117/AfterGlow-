import '../../data/repositories/reminder_preferences.dart';
import '../../data/repositories/trips_repository.dart';
import 'trip_reminders.dart';

class ReminderPermissionDenied implements Exception {}

enum ReminderSyncResult {
  scheduled,
  inactive,
  globallyDisabled,
  permissionDenied,
}

/// Serialize platform changes so an in-flight save cannot undo global disable.
/// Each operation reads persisted state after earlier operations have completed.
class TripReminderCoordinator {
  TripReminderCoordinator(
    this.trips,
    this.scheduler,
    this.notifications,
    this.preferences,
    this.clock,
  );

  final TripsRepository trips;
  final TripReminderScheduler scheduler;
  final ReminderNotifications notifications;
  final ReminderPreferences preferences;
  final DateTime Function() clock;
  Future<void> _pending = Future.value();

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return operation;
  }

  Future<void> _cancel(int id) async {
    // Both cleanup operations are attempted even if one plugin fails.
    await Future.wait([scheduler.cancel(id), notifications.cancel(id)]);
  }

  Future<void> cancel(int id) => _enqueue(() => _cancel(id));

  Future<ReminderSyncResult> syncTrip(int id) => _enqueue(() async {
    await _cancel(id);
    return _scheduleCurrent(id);
  });

  Future<ReminderSyncResult> _scheduleCurrent(int id) async {
    final trip = await trips.findById(id);
    if (trip == null ||
        trip.reminderAtUtc == null ||
        !trip.departureAtUtc.isAfter(clock())) {
      return ReminderSyncResult.inactive;
    }
    if (!await preferences.isEnabled()) {
      return ReminderSyncResult.globallyDisabled;
    }
    if (!await notifications.isAllowed()) {
      return ReminderSyncResult.permissionDenied;
    }
    await scheduler.schedule(
      tripId: trip.id,
      reminderAtUtc: trip.reminderAtUtc!,
      departureAtUtc: trip.departureAtUtc,
    );
    return ReminderSyncResult.scheduled;
  }

  Future<void> setEnabled(bool enabled) => _enqueue(() async {
    if (enabled && !await notifications.requestPermission()) {
      throw ReminderPermissionDenied();
    }
    // Persist first: workers must respect disable even if cancellation fails.
    await preferences.setEnabled(enabled);
    final saved = await trips.findAll();
    await Future.wait([
      scheduler.cancelAll(),
      notifications.cancelAll(),
      // Also remove jobs created before reminder tasks acquired a common tag.
      for (final trip in saved) scheduler.cancel(trip.id),
    ]);
    if (enabled) {
      // Try every record; one platform error should not skip all later trips.
      await Future.wait([for (final trip in saved) _scheduleCurrent(trip.id)]);
    }
  });
}
