import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';

final tripTestNow = DateTime.utc(2026, 12, 9, 8);
final tripTestEvening = ForecastEvening(
  city: City.bishkek,
  localDate: '2026-12-10',
  zoneId: 'Asia/Bishkek',
  sunsetAtUtc: DateTime.utc(2026, 12, 10, 11, 40),
  forecastHourUtc: DateTime.utc(2026, 12, 10, 12),
  cloudPct: 20,
  rainPct: 10,
  iconUrl: '',
  condition: 'Ясно',
);
final tripTestSnapshot = ForecastSnapshot(
  evenings: [tripTestEvening],
  fetchedAtUtc: tripTestNow,
);
