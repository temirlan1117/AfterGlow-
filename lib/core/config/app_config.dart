/// Build-time configuration supplied through --dart-define-from-file.
abstract final class AppConfig {
  static const weatherApiBaseUrl = 'https://api.weatherapi.com/v1';
  static const weatherApiKey = String.fromEnvironment('WEATHER_API_KEY');

  static bool get hasWeatherApiKey => weatherApiKey.trim().isNotEmpty;
}
