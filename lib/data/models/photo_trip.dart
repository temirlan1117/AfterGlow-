import 'city.dart';

/// Values shared by creation and editing. Null reminder means disabled.
class TripDraft {
  const TripDraft({
    required this.city,
    required this.zoneId,
    required this.placeName,
    required this.departureAtUtc,
    required this.plannedSunsetAtUtc,
    this.note = '',
    this.reminderAtUtc,
  });

  final City city;
  final String zoneId;
  final String placeName;
  final DateTime departureAtUtc;
  final DateTime plannedSunsetAtUtc;
  final String note;
  final DateTime? reminderAtUtc;
}

class PhotoTrip extends TripDraft {
  const PhotoTrip({
    required this.id,
    required super.city,
    required super.zoneId,
    required super.placeName,
    required super.departureAtUtc,
    required super.plannedSunsetAtUtc,
    super.note,
    super.reminderAtUtc,
  });

  final int id;
}
