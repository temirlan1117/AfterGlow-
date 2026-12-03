import 'package:dio/dio.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/city.dart';
import '../models/forecast_evening.dart';
import '../remote/forecast_dto.dart';
import '../remote/weather_api.dart';

class ForecastFailure implements Exception {
  const ForecastFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class ForecastRepository {
  Future<ForecastSnapshot> fetch(City city);
}

class ApiForecastRepository implements ForecastRepository {
  ApiForecastRepository(this._api, {required this.apiKey, required this.now});

  final WeatherApi _api;
  final String apiKey;
  final DateTime Function() now;

  @override
  Future<ForecastSnapshot> fetch(City city) async {
    if (apiKey.trim().isEmpty) {
      throw const ForecastFailure('Доступ к сервису погоды ещё не настроен.');
    }
    try {
      final response = await _api.forecast(key: apiKey, query: city.query);
      final location = tz.getLocation(response.location.zoneId);
      final fetchedAt = now().toUtc();
      final evenings = <ForecastEvening>[];
      for (final day in response.forecast.days) {
        final sunset = parseSunset(day.date, day.astro.sunset, location);
        // Expired evenings never appear as new planning options.
        if (!sunset.isAfter(fetchedAt)) continue;
        final hour = nearestHour(day.hours, sunset);
        if (hour.cloud < 0 ||
            hour.cloud > 100 ||
            hour.rain < 0 ||
            hour.rain > 100) {
          throw const FormatException('Invalid weather percentage');
        }
        final rawIcon = hour.condition.icon;
        final icon = Uri.tryParse(
          rawIcon.startsWith('//') ? 'https:$rawIcon' : rawIcon,
        );
        evenings.add(
          ForecastEvening(
            city: city,
            localDate: day.date,
            zoneId: location.name,
            sunsetAtUtc: sunset,
            forecastHourUtc: DateTime.fromMillisecondsSinceEpoch(
              hour.epoch * 1000,
              isUtc: true,
            ),
            cloudPct: hour.cloud,
            rainPct: hour.rain,
            iconUrl:
                icon != null &&
                    icon.hasAuthority &&
                    (icon.scheme == 'http' || icon.scheme == 'https')
                ? icon.replace(scheme: 'https').toString()
                : '',
            condition: hour.condition.text,
          ),
        );
      }
      evenings.sort((a, b) => a.sunsetAtUtc.compareTo(b.sunsetAtUtc));
      return ForecastSnapshot(evenings: evenings, fetchedAtUtc: fetchedAt);
    } on DioException catch (error) {
      final data = error.response?.data;
      final apiError = data is Map ? data['error'] : null;
      final code = apiError is Map ? apiError['code'] : null;
      final message = switch (code) {
        1002 || 2006 || 2008 => 'Сервис погоды отклонил ключ доступа.',
        2007 || 2011 => 'Лимит запросов погоды исчерпан. Попробуйте позже.',
        2009 || 2010 => 'Доступ к прогнозу ограничен сервисом погоды.',
        1006 => 'Не удалось найти выбранный город.',
        _ => 'Не удалось загрузить прогноз. Проверьте интернет и повторите попытку.',
      };
      // Never expose a Dio exception containing the API key in its request URL.
      throw ForecastFailure(message);
    } catch (_) {
      throw const ForecastFailure(
        'Сервис вернул некорректный прогноз. Попробуйте ещё раз.',
      );
    }
  }
}

DateTime parseSunset(String date, String time, tz.Location location) {
  final day = DateTime.parse(date);
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
    caseSensitive: false,
  ).firstMatch(time.trim());
  if (match == null) throw const FormatException('Invalid sunset');
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  if (hour < 1 || hour > 12 || minute > 59) {
    throw const FormatException('Invalid sunset');
  }
  final hour24 = hour % 12 + (match[3]!.toUpperCase() == 'PM' ? 12 : 0);
  return tz.TZDateTime(
    location,
    day.year,
    day.month,
    day.day,
    hour24,
    minute,
  ).toUtc();
}

ForecastHourDto nearestHour(List<ForecastHourDto> hours, DateTime sunset) {
  if (hours.isEmpty) throw const FormatException('Missing hourly forecast');
  return hours.reduce((a, b) {
    final aDistance = (a.epoch * 1000 - sunset.millisecondsSinceEpoch).abs();
    final bDistance = (b.epoch * 1000 - sunset.millisecondsSinceEpoch).abs();
    // Ties use the earlier hour, independently of response ordering.
    return bDistance < aDistance ||
            (bDistance == aDistance && b.epoch < a.epoch)
        ? b
        : a;
  });
}
