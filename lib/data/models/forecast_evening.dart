import 'package:timezone/timezone.dart' as tz;

import 'city.dart';

class ForecastEvening {
  const ForecastEvening({
    required this.city,
    required this.localDate,
    required this.zoneId,
    required this.sunsetAtUtc,
    required this.forecastHourUtc,
    required this.cloudPct,
    required this.rainPct,
    required this.iconUrl,
    required this.condition,
  });

  final City city;
  final String localDate;
  final String zoneId;
  final DateTime sunsetAtUtc;
  final DateTime forecastHourUtc;
  final int cloudPct;
  final int rainPct;
  final String iconUrl;
  final String condition;

  DateTime get localSunset =>
      tz.TZDateTime.from(sunsetAtUtc, tz.getLocation(zoneId));
  DateTime get localForecastHour =>
      tz.TZDateTime.from(forecastHourUtc, tz.getLocation(zoneId));
}

class ForecastSnapshot {
  ForecastSnapshot({
    required List<ForecastEvening> evenings,
    required this.fetchedAtUtc,
  }) : evenings = List.unmodifiable(evenings);

  final List<ForecastEvening> evenings;
  final DateTime fetchedAtUtc;
}
