import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notifications/android_trip_reminders.dart';
import '../core/notifications/trip_reminders.dart';
import '../core/notifications/trip_reminder_coordinator.dart';
import '../data/repositories/reminder_preferences.dart';
import 'database_providers.dart';
import 'forecast_providers.dart';

final reminderNotificationsProvider = Provider<ReminderNotifications>(
  (ref) => AndroidReminderNotifications(),
);

final tripReminderSchedulerProvider = Provider<TripReminderScheduler>(
  (ref) => AndroidTripReminderScheduler(clock: ref.watch(clockProvider)),
);

final reminderPreferencesProvider = Provider<ReminderPreferences>(
  (ref) => StoredReminderPreferences(),
);

final tripReminderCoordinatorProvider = Provider<TripReminderCoordinator>(
  (ref) => TripReminderCoordinator(
    ref.watch(tripsRepositoryProvider),
    ref.watch(tripReminderSchedulerProvider),
    ref.watch(reminderNotificationsProvider),
    ref.watch(reminderPreferencesProvider),
    ref.watch(clockProvider),
  ),
);
