import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'forecast_dto.dart';

part 'weather_api.g.dart';

@RestApi()
abstract class WeatherApi {
  factory WeatherApi(Dio dio, {String? baseUrl}) = _WeatherApi;

  @GET('/forecast.json')
  Future<ForecastResponseDto> forecast({
    @Query('key') required String key,
    @Query('q') required String query,
    @Query('days') int days = 3,
    @Query('lang') String language = 'ru',
  });
}
