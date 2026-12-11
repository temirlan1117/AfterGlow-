import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models/forecast_evening.dart';
import '../../core/widgets/accessible_motion.dart';
import 'forecast_controller.dart';

String clockLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
String dateLabel(String date) {
  final value = DateTime.parse(date);
  const months = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];
  return '${value.day} ${months[value.month - 1]}';
}

class WeatherIcon extends StatelessWidget {
  const WeatherIcon({super.key, required this.evening});
  final ForecastEvening evening;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.cloud_outlined,
      size: 40,
      color: Theme.of(context).colorScheme.primary,
    );
    return Semantics(
      label: evening.condition,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: 48,
          height: 48,
          child: evening.iconUrl.isEmpty
              ? fallback
              : CachedNetworkImage(
                  imageUrl: evening.iconUrl,
                  fadeInDuration: motionDuration(context),
                  fadeOutDuration: motionDuration(context),
                  width: 48,
                  height: 48,
                  placeholder: (context, url) => fallback,
                  errorWidget: (context, url, error) => fallback,
                ),
        ),
      ),
    );
  }
}

class ForecastStatus extends StatelessWidget {
  const ForecastStatus({super.key, required this.state, required this.onRetry});
  final ForecastState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final fetchedAt = state.snapshot?.fetchedAtUtc;
    return AnimatedSize(
      duration: motionDuration(context),
      alignment: Alignment.topLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.isLoading)
            const LinearProgressIndicator(semanticsLabel: 'Загрузка прогноза'),
          if (fetchedAt != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Получено: ${dateLabel(fetchedAt.toIso8601String().substring(0, 10))}, ${clockLabel(fetchedAt)} UTC · WeatherAPI.com',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (fetchedAt != null && !state.isLoading)
            const Text(
              'Прогноз сохранён на устройстве. Обновите его перед выездом.',
            ),
          if (state.error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(liveRegion: true, child: Text(state.error!)),
                    if (fetchedAt != null)
                      const Text('Показан ранее загруженный прогноз.'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: state.isLoading ? null : onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
