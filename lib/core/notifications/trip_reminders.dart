import '../../data/models/photo_trip.dart';
import '../../data/repositories/trips_repository.dart';
import '../../data/repositories/reminder_preferences.dart';

const tripReminderTask = 'afterglow.trip-reminder';
String tripReminderWorkName(int id) => 'afterglow.trip.$id';

abstract interface class ReminderNotifications {
  Future<bool> requestPermission();
  Future<bool> isAllowed();
  Future<void> show(PhotoTrip trip);
  Future<void> cancel(int tripId);
  Future<void> cancelAll();
}

abstract interface class TripReminderScheduler {
  Future<void> schedule({
    required int tripId,
    required DateTime reminderAtUtc,
    required DateTime departureAtUtc,
  });
  Future<void> cancel(int tripId);
  Future<void> cancelAll();
}

/// Work payloads contain identifiers, never a stale copy of the trip.
class TripReminderWorker {
  TripReminderWorker(
    this.trips,
    this.notifications,
    this.clock,
    this.preferences,
  );

  final TripsRepository trips;
  final ReminderNotifications notifications;
  final DateTime Function() clock;
  final ReminderPreferences preferences;

  Future<void> run(int tripId, int expectedReminderMillis) async {
    if (!await preferences.isEnabled() || !await notifications.isAllowed()) {
      return;
    }
    final trip = await trips.findById(tripId);
    if (trip == null || trip.reminderAtUtc == null) return;
    // A settings change may have occurred while the database was opening.
    if (!await preferences.isEnabled()) return;
    final now = clock().toUtc();
    if (trip.reminderAtUtc!.millisecondsSinceEpoch != expectedReminderMillis ||
        trip.reminderAtUtc!.isAfter(now) ||
        !trip.departureAtUtc.isAfter(now)) {
      return;
    }
    await notifications.show(trip);
  }
}
