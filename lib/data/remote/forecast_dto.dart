import 'package:json_annotation/json_annotation.dart';

part 'forecast_dto.g.dart';

@JsonSerializable(createToJson: false)
class ForecastResponseDto {
  const ForecastResponseDto({required this.location, required this.forecast});
  final LocationDto location;
  final ForecastDto forecast;
  factory ForecastResponseDto.fromJson(Map<String, dynamic> json) =>
      _$ForecastResponseDtoFromJson(json);
}

@JsonSerializable(createToJson: false)
class LocationDto {
  const LocationDto({required this.zoneId});
  @JsonKey(name: 'tz_id')
  final String zoneId;
  factory LocationDto.fromJson(Map<String, dynamic> json) =>
      _$LocationDtoFromJson(json);
}

@JsonSerializable(createToJson: false)
class ForecastDto {
  const ForecastDto({required this.days});
  @JsonKey(name: 'forecastday')
  final List<ForecastDayDto> days;
  factory ForecastDto.fromJson(Map<String, dynamic> json) =>
      _$ForecastDtoFromJson(json);
}

@JsonSerializable(createToJson: false)
class ForecastDayDto {
  const ForecastDayDto({
    required this.date,
    required this.astro,
    required this.hours,
  });
  final String date;
  final AstroDto astro;
  @JsonKey(name: 'hour')
  final List<ForecastHourDto> hours;
  factory ForecastDayDto.fromJson(Map<String, dynamic> json) =>
      _$ForecastDayDtoFromJson(json);
}

@JsonSerializable(createToJson: false)
class AstroDto {
  const AstroDto({required this.sunset});
  final String sunset;
  factory AstroDto.fromJson(Map<String, dynamic> json) =>
      _$AstroDtoFromJson(json);
}

@JsonSerializable(createToJson: false)
class ForecastHourDto {
  const ForecastHourDto({
    required this.epoch,
    required this.cloud,
    required this.rain,
    required this.condition,
  });
  @JsonKey(name: 'time_epoch')
  final int epoch;
  final int cloud;
  @JsonKey(name: 'chance_of_rain', fromJson: _rainFromJson)
  final int rain;
  final ConditionDto condition;
  factory ForecastHourDto.fromJson(Map<String, dynamic> json) =>
      _$ForecastHourDtoFromJson(json);

  static int _rainFromJson(Object value) =>
      value is num ? value.toInt() : int.parse(value as String);
}

@JsonSerializable(createToJson: false)
class ConditionDto {
  const ConditionDto({required this.text, required this.icon});
  final String text;
  final String icon;
  factory ConditionDto.fromJson(Map<String, dynamic> json) =>
      _$ConditionDtoFromJson(json);
}
