import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../../data/local/app_database.dart';
import '../../data/models/photo_trip.dart';
import '../../data/repositories/trips_repository.dart';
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
  bool _initialized = false;

  @override
  Future<void> schedule({
    required int tripId,
    required DateTime reminderAtUtc,
    required DateTime departureAtUtc,
  }) async {
    if (!_isAndroid) throw UnsupportedError('Android reminders only');
    final now = _clock().toUtc();
    if (!departureAtUtc.isAfter(now)) return;
    if (!_initialized) {
      await _workmanager.initialize(tripReminderDispatcher);
      _initialized = true;
    }
    final delay = reminderAtUtc.difference(_clock().toUtc());
    await _workmanager.registerOneOffTask(
      tripReminderWorkName(tripId),
      tripReminderTask,
      existingWorkPolicy: ExistingWorkPolicy.replace,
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
