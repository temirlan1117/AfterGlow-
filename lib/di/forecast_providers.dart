import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../data/remote/weather_api.dart';
import '../data/repositories/forecast_repository.dart';
import '../data/repositories/offline_forecast_repository.dart';
import 'database_providers.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// Android reports the current connection on subscription and on each change.
// This is a display hint only. Refresh still relies on the actual API result.
final isOfflineProvider = StreamProvider.autoDispose<bool>(
  (ref) => Connectivity().onConnectivityChanged
      .map((connections) => connections.contains(ConnectivityResult.none))
      .distinct(),
);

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

final offlineForecastRepositoryProvider = Provider<OfflineForecastRepository>((
  ref,
) {
  return OfflineForecastRepository(
    remote: ref.watch(forecastRepositoryProvider),
    local: ref.watch(localForecastRepositoryProvider),
  );
});
