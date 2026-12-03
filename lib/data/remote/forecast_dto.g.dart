// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'forecast_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ForecastResponseDto _$ForecastResponseDtoFromJson(Map<String, dynamic> json) =>
    ForecastResponseDto(
      location: LocationDto.fromJson(json['location'] as Map<String, dynamic>),
      forecast: ForecastDto.fromJson(json['forecast'] as Map<String, dynamic>),
    );

LocationDto _$LocationDtoFromJson(Map<String, dynamic> json) =>
    LocationDto(zoneId: json['tz_id'] as String);

ForecastDto _$ForecastDtoFromJson(Map<String, dynamic> json) => ForecastDto(
  days: (json['forecastday'] as List<dynamic>)
      .map((e) => ForecastDayDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

ForecastDayDto _$ForecastDayDtoFromJson(Map<String, dynamic> json) =>
    ForecastDayDto(
      date: json['date'] as String,
      astro: AstroDto.fromJson(json['astro'] as Map<String, dynamic>),
      hours: (json['hour'] as List<dynamic>)
          .map((e) => ForecastHourDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

AstroDto _$AstroDtoFromJson(Map<String, dynamic> json) =>
    AstroDto(sunset: json['sunset'] as String);

ForecastHourDto _$ForecastHourDtoFromJson(Map<String, dynamic> json) =>
    ForecastHourDto(
      epoch: (json['time_epoch'] as num).toInt(),
      cloud: (json['cloud'] as num).toInt(),
      rain: ForecastHourDto._rainFromJson(json['chance_of_rain'] as Object),
      condition: ConditionDto.fromJson(
        json['condition'] as Map<String, dynamic>,
      ),
    );

ConditionDto _$ConditionDtoFromJson(Map<String, dynamic> json) =>
    ConditionDto(text: json['text'] as String, icon: json['icon'] as String);
