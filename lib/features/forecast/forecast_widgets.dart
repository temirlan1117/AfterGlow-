import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/forecast_evening.dart';
import '../../core/widgets/accessible_motion.dart';
import '../../di/forecast_providers.dart';
import 'forecast_controller.dart';

String clockLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String dateLabel(String date, {bool withWeekday = false}) => DateFormat(
  withWeekday ? 'd MMMM, EEEE' : 'd MMMM',
  'ru',
).format(DateTime.parse(date));

String _updatedLabel(ForecastSnapshot snapshot, DateTime now) {
  final zone = tz.getLocation(snapshot.evenings.first.zoneId);
  final updated = tz.TZDateTime.from(snapshot.fetchedAtUtc, zone);
  final today = tz.TZDateTime.from(now, zone);
  final date = DateUtils.isSameDay(updated, today)
      ? ''
      : ' ${DateFormat('d MMMM', 'ru').format(updated)}';
  return 'Обновлено$date в ${clockLabel(updated)}';
}

class WeatherIcon extends StatelessWidget {
  const WeatherIcon({super.key, required this.evening, this.size = 48});
  final ForecastEvening evening;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.cloud_outlined,
      size: size * 5 / 6,
      color: Theme.of(context).colorScheme.primary,
    );
    return Semantics(
      label: evening.condition,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: evening.iconUrl.isEmpty
              ? fallback
              : CachedNetworkImage(
                  imageUrl: evening.iconUrl,
                  fadeInDuration: motionDuration(context),
                  fadeOutDuration: motionDuration(context),
                  width: size,
                  height: size,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => fallback,
                  errorWidget: (context, url, error) => fallback,
                ),
        ),
      ),
    );
  }
}

class ForecastStatus extends ConsumerWidget {
  const ForecastStatus({
    super.key,
    required this.state,
    required this.onRetry,
    this.showSource = false,
  });
  final ForecastState state;
  final VoidCallback onRetry;
  final bool showSource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = state.snapshot;
    final hasForecast = snapshot != null && snapshot.evenings.isNotEmpty;
    final offline = hasForecast && ref.watch(isOfflineProvider).value == true;
    final theme = Theme.of(context);
    return AnimatedSize(
      duration: motionDuration(context),
      alignment: Alignment.topLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.isLoading)
            const LinearProgressIndicator(semanticsLabel: 'Загрузка прогноза'),
          if (hasForecast)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _updatedLabel(snapshot, ref.watch(clockProvider)()) +
                    (showSource ? ' · WeatherAPI.com' : ''),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (offline)
            Semantics(
              liveRegion: true,
              child: const Text('Нет сети. Показан сохранённый прогноз.'),
            ),
          if (state.error != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(liveRegion: true, child: Text(state.error!)),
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
