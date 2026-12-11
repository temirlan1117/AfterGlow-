import 'package:afterglow/core/notifications/trip_reminders.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/reminder_preferences.dart';
import 'package:afterglow/di/reminder_providers.dart';

class FakeReminderPreferences implements ReminderPreferences {
  bool enabled = true;
  bool failWrite = false;
  @override
  Future<bool> isEnabled() async => enabled;
  @override
  Future<void> setEnabled(bool value) async {
    if (failWrite) throw StateError('Preferences unavailable');
    enabled = value;
  }
}

class FakeNotifications implements ReminderNotifications {
  bool allowed = true;
  bool fail = false;
  bool failCancel = false;
  int requests = 0;
  int cancelAllCount = 0;
  final shown = <PhotoTrip>[];
  final cancelled = <int>[];
  @override
  Future<bool> requestPermission() async {
    requests++;
    if (fail) throw StateError('Permission channel failed');
    return allowed;
  }

  @override
  Future<bool> isAllowed() async => allowed;
  @override
  Future<void> show(PhotoTrip trip) async => shown.add(trip);
  @override
  Future<void> cancel(int tripId) async {
    if (failCancel) throw StateError('Notification cancellation failed');
    cancelled.add(tripId);
    shown.removeWhere((trip) => trip.id == tripId);
  }

  @override
  Future<void> cancelAll() async {
    if (failCancel) throw StateError('Notification cancellation failed');
    cancelAllCount++;
    shown.clear();
  }
}

class FakeScheduler implements TripReminderScheduler {
  bool fail = false;
  bool failCancel = false;
  int? id;
  DateTime? reminder;
  final pending = <int, DateTime>{};
  final cancelled = <int>[];
  int cancelAllCount = 0;
  @override
  Future<void> schedule({
    required int tripId,
    required DateTime reminderAtUtc,
    required DateTime departureAtUtc,
  }) async {
    if (fail) throw StateError('WorkManager unavailable');
    id = tripId;
    reminder = reminderAtUtc;
    pending[tripId] = reminderAtUtc;
  }

  @override
  Future<void> cancel(int tripId) async {
    if (failCancel) throw StateError('WorkManager cancellation failed');
    cancelled.add(tripId);
    pending.remove(tripId);
  }

  @override
  Future<void> cancelAll() async {
    if (failCancel) throw StateError('WorkManager cancellation failed');
    cancelAllCount++;
    pending.clear();
  }
}

// Override platform boundaries; tests still use the real coordinator and SQLite.
final reminderTestOverrides = [
  reminderPreferencesProvider.overrideWith((ref) => FakeReminderPreferences()),
  reminderNotificationsProvider.overrideWith((ref) => FakeNotifications()),
  tripReminderSchedulerProvider.overrideWith((ref) => FakeScheduler()),
];
