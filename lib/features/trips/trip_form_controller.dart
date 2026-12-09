import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import '../../data/models/photo_trip.dart';
import '../../di/database_providers.dart';
import '../../di/forecast_providers.dart';
import 'trip_validation.dart';

typedef TripFormRequest = ({String cityCode, String date});

class TripFormException implements Exception {
  const TripFormException(this.message);
  final String message;
}

class TripFormData {
  const TripFormData({
    required this.evening,
    required this.departureAtUtc,
    this.place = '',
    this.note = '',
    this.errors = const {},
    this.isSaving = false,
    this.saveError,
    this.savedId,
  });

  final ForecastEvening evening;
  final DateTime departureAtUtc;
  final String place;
  final String note;
  final Map<String, String> errors;
  final bool isSaving;
  final String? saveError;
  final int? savedId;

  DateTime get localDeparture =>
      tz.TZDateTime.from(departureAtUtc, tz.getLocation(evening.zoneId));

  TripDraft get draft => TripDraft(
    city: evening.city,
    zoneId: evening.zoneId,
    placeName: place.trim(),
    departureAtUtc: departureAtUtc,
    plannedSunsetAtUtc: evening.sunsetAtUtc,
    note: note,
  );

  TripFormData copyWith({
    String? place,
    String? note,
    DateTime? departureAtUtc,
    Map<String, String>? errors,
    bool? isSaving,
    String? saveError,
    int? savedId,
  }) => TripFormData(
    evening: evening,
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
  TripFormController(this.request);
  final TripFormRequest request;

  @override
  Future<TripFormData> build() async {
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
      evening: cached.evening,
      departureAtUtc: defaultDeparture(cached.evening.sunsetAtUtc),
    );
  }

  void setPlace(String value) => _edit(place: value);
  void setNote(String value) => _edit(note: value);

  void setLocalDeparture(DateTime date, int hour, int minute) {
    final data = state.asData?.value;
    if (data == null) return;
    final departure = tz.TZDateTime(
      tz.getLocation(data.evening.zoneId),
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
      tz.getLocation(data.evening.zoneId),
    );
  }

  void _edit({String? place, String? note, DateTime? departure}) {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return;
    final changed = data.copyWith(
      place: place,
      note: note,
      departureAtUtc: departure,
    );
    state = AsyncData(
      changed.copyWith(
        errors: data.errors.isEmpty
            ? {}
            : validateTrip(changed.draft, ref.read(clockProvider)()),
      ),
    );
  }

  Future<int?> save() async {
    final data = state.asData?.value;
    if (data == null || data.isSaving || data.savedId != null) return null;
    final errors = validateTrip(data.draft, ref.read(clockProvider)());
    if (errors.isNotEmpty) {
      state = AsyncData(data.copyWith(errors: errors));
      return null;
    }
    state = AsyncData(data.copyWith(isSaving: true, errors: {}));
    try {
      final id = await ref.read(tripsRepositoryProvider).create(data.draft);
      if (ref.mounted) {
        state = AsyncData(data.copyWith(savedId: id, errors: {}));
      }
      return id;
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(
          data.copyWith(
            saveError: 'Не удалось сохранить выезд. Данные формы сохранены — попробуйте ещё раз.',
          ),
        );
      }
      return null;
    }
  }
}
