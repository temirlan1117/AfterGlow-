import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/city.dart';
import '../../data/models/photo_trip.dart';
import '../../di/database_providers.dart';
import '../../di/forecast_providers.dart';
import '../../di/reminder_providers.dart';
import '../../core/notifications/trip_reminder_coordinator.dart';
import 'trip_validation.dart';

typedef TripFormRequest = ({String cityCode, String date});

class TripFormException implements Exception {
  const TripFormException(this.message);
  final String message;
}

class TripFormData {
  const TripFormData({
    required this.city,
    required this.zoneId,
    required this.plannedSunsetAtUtc,
    required this.departureAtUtc,
    this.place = '',
    this.note = '',
    this.errors = const {},
    this.isSaving = false,
    this.saveError,
    this.savedId,
    this.originalDepartureAtUtc,
    this.reminderAtUtc,
    this.reminderWarning,
  });

  final City city;
  final String zoneId;
  final DateTime plannedSunsetAtUtc;
  final DateTime? originalDepartureAtUtc;
  final DateTime? reminderAtUtc;
  final String? reminderWarning;
  int get reminderMinutes => reminderAtUtc == null
      ? 15
      : departureAtUtc.difference(reminderAtUtc!).inMinutes;
  DateTime get localSunset =>
      tz.TZDateTime.from(plannedSunsetAtUtc, tz.getLocation(zoneId));
  final DateTime departureAtUtc;
  final String place;
  final String note;
  final Map<String, String> errors;
  final bool isSaving;
  final String? saveError;
  final int? savedId;

  DateTime get localDeparture =>
      tz.TZDateTime.from(departureAtUtc, tz.getLocation(zoneId));

  TripDraft get draft => TripDraft(
    city: city,
    zoneId: zoneId,
    placeName: place.trim(),
    departureAtUtc: departureAtUtc,
    plannedSunsetAtUtc: plannedSunsetAtUtc,
    note: note,
    reminderAtUtc: reminderAtUtc,
  );

  TripFormData copyWith({
    String? place,
    String? note,
    DateTime? departureAtUtc,
    Map<String, String>? errors,
    bool? isSaving,
    String? saveError,
    int? savedId,
    DateTime? reminderAtUtc,
    bool clearReminder = false,
    String? reminderWarning,
  }) => TripFormData(
    city: city,
    zoneId: zoneId,
    plannedSunsetAtUtc: plannedSunsetAtUtc,
    originalDepartureAtUtc: originalDepartureAtUtc,
    reminderAtUtc: clearReminder ? null : reminderAtUtc ?? this.reminderAtUtc,
    reminderWarning: reminderWarning,
    departureAtUtc: departureAtUtc ?? this.departureAtUtc,
    place: place ?? this.place,
    note: note ?? this.note,
    errors: errors ?? this.errors,
    isSaving: isSaving ?? this.isSaving,
    saveError: saveError,
    savedId: savedId ?? this.savedId,
  );
}

final tripFormProvider = AsyncNotifierProvider.autoDispose
    .family<TripFormController, TripFormData, TripFormRequest>(
      TripFormController.new,
      retry: (retryCount, error) => null,
    );

class TripFormController extends AsyncNotifier<TripFormData> {
  TripFormController(this.request) : tripId = null;
  TripFormController.edit(this.tripId) : request = (cityCode: '', date: '');
  final TripFormRequest request;
  final int? tripId;

  @override
  Future<TripFormData> build() async {
    if (tripId != null) {
      final trip = await ref.read(tripsRepositoryProvider).findById(tripId!);
      if (trip == null) {
        throw const TripFormException('Выезд не найден или уже отменён.');
      }
      return TripFormData(
        city: trip.city,
        zoneId: trip.zoneId,
        plannedSunsetAtUtc: trip.plannedSunsetAtUtc,
        departureAtUtc: trip.departureAtUtc,
        originalDepartureAtUtc: trip.departureAtUtc,
        place: trip.placeName,
        note: trip.note,
        reminderAtUtc: trip.reminderAtUtc,
      );
    }
    final city = City.fromCode(request.cityCode);
    if (city == null) {
      throw const TripFormException(
        'Город не найден. Выберите вечер в прогнозе.',
      );
    }
    final cached = await ref
        .read(localForecastRepositoryProvider)
        .findEvening(city, request.date);
    if (cached == null) {
      throw const TripFormException(
        'Вечер не найден в сохранённом прогнозе. Выберите другой день.',
      );
    }
    if (!cached.evening.sunsetAtUtc.isAfter(ref.read(clockProvider)())) {
      throw const TripFormException(
        'Этот закат уже прошёл. Выберите другой вечер.',
      );
    }
    return TripFormData(
      city: cached.evening.city,
      zoneId: cached.evening.zoneId,
      plannedSunsetAtUtc: cached.evening.sunsetAtUtc,
      departureAtUtc: defaultDeparture(cached.evening.sunsetAtUtc),
    );
  }

  void setPlace(String value) => _edit(place: value);
  void setNote(String value) => _edit(note: value);

  /// Only editable values are restored. Saving flags and database IDs are not.
  String? get restorationData {
    final data = state.asData?.value;
    if (data == null || data.savedId != null) return null;
    return jsonEncode({
      'version': 1,
      'place': data.place,
      'note': data.note,
      'departure': data.departureAtUtc.toIso8601String(),
      'reminder': data.reminderAtUtc?.toIso8601String(),
    });
  }

  void restoreFields(String encoded) {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return;
    try {
      final fields = jsonDecode(encoded);
      if (fields is! Map<String, dynamic> ||
          fields['version'] != 1 ||
          fields['place'] is! String ||
          fields['note'] is! String ||
          fields['departure'] is! String ||
          (fields['reminder'] != null && fields['reminder'] is! String)) {
        return;
      }
      final departure = DateTime.tryParse(fields['departure'] as String);
      final reminder = fields['reminder'] == null
          ? null
          : DateTime.tryParse(fields['reminder'] as String);
      if (departure == null ||
          !departure.isUtc ||
          (fields['reminder'] != null &&
              (reminder == null ||
                  !reminder.isUtc ||
                  !reminder.isBefore(departure)))) {
        return;
      }
      final restored = data.copyWith(
        place: fields['place'] as String,
        note: fields['note'] as String,
        departureAtUtc: departure,
        reminderAtUtc: reminder,
        clearReminder: reminder == null,
      );
      state = AsyncData(
        restored.copyWith(
          errors: validateTrip(
            restored.draft,
            ref.read(clockProvider)(),
            originalDeparture: restored.originalDepartureAtUtc,
          ),
        ),
      );
    } on FormatException {
      // An obsolete or malformed restoration bucket must not break the form.
    }
  }

  void setReminderMinutes(int? minutes) {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return;
    if (minutes != null && !const [5, 15, 30].contains(minutes)) return;
    state = AsyncData(
      data.copyWith(
        clearReminder: minutes == null,
        reminderAtUtc: minutes == null
            ? null
            : data.departureAtUtc.subtract(Duration(minutes: minutes)),
      ),
    );
  }

  void setLocalDeparture(DateTime date, int hour, int minute) {
    final data = state.asData?.value;
    if (data == null) return;
    final departure = tz.TZDateTime(
      tz.getLocation(data.zoneId),
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    ).toUtc();
    _edit(departure: departure);
  }

  DateTime get localNow {
    final data = state.requireValue;
    return tz.TZDateTime.from(
      ref.read(clockProvider)(),
      tz.getLocation(data.zoneId),
    );
  }

  void _edit({String? place, String? note, DateTime? departure}) {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return;
    final changed = data.copyWith(
      place: place,
      note: note,
      departureAtUtc: departure,
      reminderAtUtc: departure != null && data.reminderAtUtc != null
          ? departure.subtract(
              data.departureAtUtc.difference(data.reminderAtUtc!),
            )
          : data.reminderAtUtc,
    );
    state = AsyncData(
      changed.copyWith(
        errors: data.errors.isEmpty
            ? {}
            : validateTrip(
                changed.draft,
                ref.read(clockProvider)(),
                originalDeparture: changed.originalDepartureAtUtc,
              ),
      ),
    );
  }

  Future<int?> save() async {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return null;
    final errors = validateTrip(
      data.draft,
      ref.read(clockProvider)(),
      originalDeparture: data.originalDepartureAtUtc,
    );
    if (errors.isNotEmpty) {
      state = AsyncData(data.copyWith(errors: errors));
      return null;
    }
    state = AsyncData(data.copyWith(isSaving: true, errors: {}));
    // Capture dependencies before awaiting a platform permission dialog.
    final repository = ref.read(tripsRepositoryProvider);
    final clock = ref.read(clockProvider);
    final needsReminder =
        data.reminderAtUtc != null && data.departureAtUtc.isAfter(clock());
    final notifications = needsReminder
        ? ref.read(reminderNotificationsProvider)
        : null;
    final coordinator = ref.read(tripReminderCoordinatorProvider);
    var savedData = data;
    String? warning;
    try {
      if (notifications != null) {
        try {
          if (!await coordinator.preferences.isEnabled()) {
            warning = 'Выезд сохранён. Напоминания приостановлены в настройках приложения.';
          } else if (!await notifications.requestPermission()) {
            savedData = data.copyWith(clearReminder: true);
            warning = 'Выезд сохранён без напоминания: разрешите уведомления в настройках Android и включите напоминание при редактировании.';
          }
        } catch (_) {
          savedData = data.copyWith(clearReminder: true);
          warning = 'Выезд сохранён без напоминания: не удалось включить уведомления.';
        }
        // Time may have passed while the Android permission dialog was open.
        final currentErrors = validateTrip(
          savedData.draft,
          clock(),
          originalDeparture: savedData.originalDepartureAtUtc,
        );
        if (currentErrors.isNotEmpty) {
          if (ref.mounted) {
            state = AsyncData(data.copyWith(errors: currentErrors));
          }
          return null;
        }
      }
      final int id;
      if (tripId == null) {
        id = await repository.create(savedData.draft);
      } else {
        id = tripId!;
        if (!await repository.update(id, savedData.draft)) {
          throw const TripFormException(
            'Выезд уже отменён. Изменения не сохранены.',
          );
        }
      }
      try {
        final result = await coordinator.syncTrip(id);
        if (result == ReminderSyncResult.globallyDisabled) {
          warning = 'Выезд сохранён. Напоминания приостановлены в настройках приложения.';
        } else if (result == ReminderSyncResult.permissionDenied) {
          warning =
              'Выезд сохранён, но уведомления запрещены в настройках Android.';
        }
      } catch (_) {
        // The trip is already persisted: do not report a failed save or
        // encourage the user to create a duplicate row.
        warning = 'Выезд сохранён, но не удалось обновить напоминание. Откройте настройки напоминаний и нажмите «Повторить синхронизацию».';
      }
      if (ref.mounted) {
        state = AsyncData(
          savedData.copyWith(savedId: id, errors: {}, reminderWarning: warning),
        );
      }
      return id;
    } catch (error) {
      if (ref.mounted) {
        state = AsyncData(
          data.copyWith(
            saveError: error is TripFormException ? error.message : 'Не удалось сохранить выезд. Введённые данные остались в форме — попробуйте ещё раз.',
          ),
        );
      }
      return null;
    }
  }
}

final editTripFormProvider = AsyncNotifierProvider.autoDispose
    .family<TripFormController, TripFormData, int>(
      TripFormController.edit,
      retry: (retryCount, error) => null,
    );
