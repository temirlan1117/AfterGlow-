import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../../data/local/app_database.dart';
import '../../data/models/photo_trip.dart';
import '../../data/repositories/trips_repository.dart';
import '../../data/repositories/reminder_preferences.dart';
import 'trip_reminders.dart';

bool get _isAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class AndroidReminderNotifications implements ReminderNotifications {
  AndroidReminderNotifications({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _initialize() async {
    try {
      await (_initialization ??= _initializePlugin());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _initializePlugin() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_trip_notification'),
      ),
    );
    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        'trip_reminders',
        'Напоминания о выездах',
        description: 'Подготовка к съёмке заката',
        importance: Importance.high,
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    await _initialize();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> isAllowed() async {
    if (!_isAndroid) return false;
    await _initialize();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<void> cancel(int tripId) async {
    if (!_isAndroid) return;
    await _initialize();
    await _plugin.cancel(id: tripId);
  }

  @override
  Future<void> cancelAll() async {
    if (!_isAndroid) return;
    await _initialize();
    await _plugin.cancelAll();
  }

  @override
  Future<void> show(PhotoTrip trip) async {
    await _initialize();
    final local = tz.TZDateTime.from(
      trip.departureAtUtc,
      tz.getLocation(trip.zoneId),
    );
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    await _plugin.show(
      id: trip.id,
      title: 'Скоро выезд на закат',
      body: '${trip.placeName} · ${trip.city.label}. Выезд в $time.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'trip_reminders',
          'Напоминания о выездах',
          channelDescription: 'Подготовка к съёмке заката',
          icon: 'ic_trip_notification',
          importance: Importance.high,
          priority: Priority.high,
          onlyAlertOnce: true,
        ),
      ),
    );
  }
}

class AndroidTripReminderScheduler implements TripReminderScheduler {
  AndroidTripReminderScheduler({
    Workmanager? workmanager,
    DateTime Function()? clock,
  }) : _workmanager = workmanager ?? Workmanager(),
       _clock = clock ?? DateTime.now;

  final Workmanager _workmanager;
  final DateTime Function() _clock;
  Future<void>? _initialization;

  @override
  Future<void> cancel(int tripId) async {
    if (_isAndroid) {
      await _workmanager.cancelByUniqueName(tripReminderWorkName(tripId));
    }
  }

  @override
  Future<void> cancelAll() async {
    if (_isAndroid) await _workmanager.cancelByTag(tripReminderTask);
  }

  @override
  Future<void> schedule({
    required int tripId,
    required DateTime reminderAtUtc,
    required DateTime departureAtUtc,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Android reminders only');
    final now = _clock().toUtc();
    if (!departureAtUtc.isAfter(now)) return;
    try {
      await (_initialization ??= _workmanager.initialize(
        tripReminderDispatcher,
      ));
    } catch (_) {
      _initialization = null;
      rethrow;
    }
    final delay = reminderAtUtc.difference(_clock().toUtc());
    await _workmanager.registerOneOffTask(
      tripReminderWorkName(tripId),
      tripReminderTask,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      tag: tripReminderTask,
      initialDelay: delay.isNegative ? Duration.zero : delay,
      inputData: {
        'tripId': tripId,
        'reminderAtMillis': reminderAtUtc.millisecondsSinceEpoch,
      },
    );
  }
}

@pragma('vm:entry-point')
void tripReminderDispatcher() {
  Workmanager().executeTask((task, input) async {
    if (task != tripReminderTask) return true;
    final id = input?['tripId'];
    final expected = input?['reminderAtMillis'];
    if (id is! int || id <= 0 || expected is! int) return true;
    tz_data.initializeTimeZones();
    final database = AppDatabase();
    try {
      await TripReminderWorker(
        TripsRepository(database),
        AndroidReminderNotifications(),
        DateTime.now,
        StoredReminderPreferences(),
      ).run(id, expected);
      return true;
    } catch (_) {
      // Retry transient database/plugin failures. Every retry rechecks the
      // record and the departure deadline before showing anything.
      return false;
    } finally {
      await database.close();
    }
  });
}
