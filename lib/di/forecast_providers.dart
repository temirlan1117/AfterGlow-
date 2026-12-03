import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../data/remote/weather_api.dart';
import '../data/repositories/forecast_repository.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final weatherApiProvider = Provider<WeatherApi>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.weatherApiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return WeatherApi(dio);
});

final forecastRepositoryProvider = Provider<ForecastRepository>((ref) {
  return ApiForecastRepository(
    ref.watch(weatherApiProvider),
    apiKey: AppConfig.weatherApiKey,
    now: ref.watch(clockProvider),
  );
});
