import '../../data/models/photo_trip.dart';

DateTime defaultDeparture(DateTime sunset) =>
    sunset.toUtc().subtract(const Duration(minutes: 30));

Map<String, String> validateTrip(
  TripDraft draft,
  DateTime now, {
  DateTime? originalDeparture,
}) {
  final errors = <String, String>{};
  if (draft.placeName.trim().isEmpty) {
    errors['place'] = 'Укажите место съёмки';
  } else if (draft.placeName.trim().length > 200) {
    errors['place'] = 'Не больше 200 символов';
  }
  if (draft.note.length > 2000) errors['note'] = 'Не больше 2000 символов';
  // Notes and place names remain editable for completed trips. A changed
  // departure must still pass all temporal checks.
  if (originalDeparture != null &&
      draft.departureAtUtc.isAtSameMomentAs(originalDeparture)) {
    return errors;
  }
  if (!draft.plannedSunsetAtUtc.isAfter(now)) {
    errors['departure'] = 'Этот закат уже прошёл. Выберите другой вечер.';
  } else if (!draft.departureAtUtc.isAfter(now)) {
    errors['departure'] = 'Время выезда должно быть в будущем';
  } else if (!draft.departureAtUtc.isBefore(draft.plannedSunsetAtUtc)) {
    errors['departure'] = 'Выберите время выезда до заката';
  }
  return errors;
}
