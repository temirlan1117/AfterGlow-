@Tags(['unit'])
library;

import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/remote/forecast_dto.dart';
import 'package:afterglow/data/remote/weather_api.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import 'support/forecast_fixture.dart';

class MockWeatherApi extends Mock implements WeatherApi {}

void main() {
  setUpAll(data.initializeTimeZones);
  late MockWeatherApi api;
  late ApiForecastRepository repository;

  setUp(() {
    api = MockWeatherApi();
    repository = ApiForecastRepository(
      api,
      apiKey: 'test-key',
      now: () => DateTime.utc(2026, 12, 3, 12),
    );
    when(
      () => api.forecast(
        key: any(named: 'key'),
        query: any(named: 'query'),
      ),
    ).thenAnswer((_) async => ForecastResponseDto.fromJson(forecastFixture()));
  });

  test(
    'Typed response maps nearest hour, UTC sunset and HTTPS icons',
    () async {
      final result = await repository.fetch(City.bishkek);
      final evening = result.evenings.first;
      expect(evening.localDate, '2026-12-04');
      expect(evening.sunsetAtUtc, DateTime.utc(2026, 12, 4, 11, 40));
      expect(evening.localSunset.hour, 17);
      expect(evening.localForecastHour.hour, 18);
      expect(evening.cloudPct, 25);
      expect(evening.rainPct, 10);
      expect(evening.iconUrl, startsWith('https://'));
      expect(result.evenings.length, 2);
    },
  );

  test('No future sunsets produces an empty result', () async {
    final lateRepository = ApiForecastRepository(
      api,
      apiKey: 'test-key',
      now: () => DateTime.utc(2026, 12, 6),
    );
    expect((await lateRepository.fetch(City.osh)).evenings, isEmpty);
  });

  test('12 AM and 12 PM parse in city zone independently of device zone', () {
    final zone = tz.getLocation('Asia/Bishkek');
    expect(
      parseSunset('2026-12-04', '12:05 AM', zone),
      DateTime.utc(2026, 12, 3, 18, 5),
    );
    expect(
      parseSunset('2026-12-04', '12:05 PM', zone),
      DateTime.utc(2026, 12, 4, 6, 5),
    );
  });

  test('Equal distance chooses earlier hour even if response is reversed', () {
    final day = ForecastResponseDto.fromJson(forecastFixture())
        .forecast
        .days[1];
    final selected = nearestHour(
      day.hours.reversed.toList(),
      DateTime.utc(2026, 12, 4, 11, 30),
    );
    expect(selected.cloud, 90);
  });

  test('Missing key never sends a request', () async {
    final unconfigured = ApiForecastRepository(
      api,
      apiKey: '',
      now: DateTime.now,
    );
    await expectLater(
      unconfigured.fetch(City.bishkek),
      throwsA(isA<ForecastFailure>()),
    );
    verifyNever(
      () => api.forecast(
        key: any(named: 'key'),
        query: any(named: 'query'),
      ),
    );
  });

  test('Network errors are safe and do not expose request key', () async {
    when(
      () => api.forecast(
        key: any(named: 'key'),
        query: any(named: 'query'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/forecast.json?key=secret'),
        type: DioExceptionType.connectionTimeout,
      ),
    );
    await expectLater(
      repository.fetch(City.bishkek),
      throwsA(
        isA<ForecastFailure>().having(
          (e) => e.message,
          'message',
          isNot(contains('secret')),
        ),
      ),
    );
  });

  test('Malformed successful response becomes a readable failure', () async {
    final fixture = forecastFixture();
    ((fixture['forecast'] as Map)['forecastday'] as List)[1]['hour'] = [];
    when(
      () => api.forecast(
        key: any(named: 'key'),
        query: any(named: 'query'),
      ),
    ).thenAnswer((_) async => ForecastResponseDto.fromJson(fixture));
    await expectLater(
      repository.fetch(City.bishkek),
      throwsA(isA<ForecastFailure>()),
    );
  });

  test('API error categories give actionable messages without leaking response details', () async {
    final request = RequestOptions(path: '/forecast.json?key=private-key');
    for (final entry in {
      2006: 'ключ доступа',
      2007: 'Лимит запросов',
      2009: 'Доступ к прогнозу',
      1006: 'выбранный город',
      9999: 'Проверьте интернет',
    }.entries) {
      when(
        () => api.forecast(
          key: any(named: 'key'),
          query: any(named: 'query'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: request,
            statusCode: 403,
            data: {
              'error': {
                'code': entry.key,
                'message': 'private-key: internal details',
              },
            },
          ),
        ),
      );
      await expectLater(
        repository.fetch(City.bishkek),
        throwsA(
          isA<ForecastFailure>()
              .having(
                (e) => e.message,
                'actionable message',
                contains(entry.value),
              )
              .having(
                (e) => e.toString(),
                'safe exception',
                isNot(contains('private-key')),
              ),
        ),
      );
    }
  });

  test('Invalid hourly percentages reject the whole forecast instead of clamping values', () async {
    for (final entry in [
      ('cloud', -1),
      ('cloud', 101),
      ('chance_of_rain', -1),
      ('chance_of_rain', 101),
    ]) {
      final fixture = forecastFixture();
      final day =
          ((fixture['forecast'] as Map)['forecastday'] as List)[1] as Map;
      (day['hour'] as List)[1][entry.$1] = entry.$2;
      when(
        () => api.forecast(
          key: any(named: 'key'),
          query: any(named: 'query'),
        ),
      ).thenAnswer((_) async => ForecastResponseDto.fromJson(fixture));
      await expectLater(
        repository.fetch(City.bishkek),
        throwsA(
          isA<ForecastFailure>().having(
            (e) => e.message,
            'invalid forecast message',
            contains('некорректный прогноз'),
          ),
        ),
      );
    }
  });

  test(
    'Generated Retrofit client sends endpoint and required query parameters',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.weatherapi.com/v1'));
      addTearDown(dio.close);
      RequestOptions? request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            request = options;
            handler.resolve(
              Response(
                requestOptions: options,
                data: forecastFixture(),
                statusCode: 200,
              ),
            );
          },
        ),
      );
      await WeatherApi(dio).forecast(key: 'test', query: City.karakol.query);
      expect(request!.uri.path, '/v1/forecast.json');
      expect(request!.queryParameters, {
        'key': 'test',
        'q': City.karakol.query,
        'days': 3,
        'lang': 'ru',
      });
    },
  );
}
