import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notifications/android_trip_reminders.dart';
import '../core/notifications/trip_reminders.dart';
import 'forecast_providers.dart';

final reminderNotificationsProvider = Provider<ReminderNotifications>(
  (ref) => AndroidReminderNotifications(),
);

final tripReminderSchedulerProvider = Provider<TripReminderScheduler>(
  (ref) => AndroidTripReminderScheduler(clock: ref.watch(clockProvider)),
);
