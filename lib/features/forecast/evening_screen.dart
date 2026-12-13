import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/accessible_motion.dart';
import '../../core/widgets/status_panel.dart';
import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import 'forecast_controller.dart';
import 'forecast_widgets.dart';

class EveningScreen extends ConsumerWidget {
  const EveningScreen({super.key, required this.cityCode, required this.date});
  final String cityCode;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = City.fromCode(cityCode);
    if (city == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Вечер')),
        body: StatusPanel(
          message: 'Город не найден. Вернитесь к прогнозу.',
          actions: [
            TextButton(
              onPressed: () => context.go('/forecast'),
              child: const Text('К прогнозу'),
            ),
          ],
        ),
      );
    }
    final state = ref.watch(forecastControllerProvider(city));
    ForecastEvening? evening;
    for (final item in state.snapshot?.evenings ?? <ForecastEvening>[]) {
      if (item.localDate == date) evening = item;
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(city.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (evening != null) ...[
            Semantics(
              header: true,
              child: Text(
                dateLabel(evening.localDate, withWeekday: true),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: ExcludeSemantics(
                child: WeatherIcon(evening: evening, size: 96),
              ),
            ),
            Text(
              'Закат в ${clockLabel(evening.localSunset)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              evening.condition,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            _WeatherMetrics(key: ValueKey((city, date)), evening: evening),
          ],
          ForecastStatus(
            state: state,
            onRetry: () =>
                ref.read(forecastControllerProvider(city).notifier).refresh(),
          ),
          if (evening != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text(
                'Запланировать выезд',
                textAlign: TextAlign.center,
              ),
              onPressed: () => context.push(
                Uri(
                  path: '/trips/new',
                  queryParameters: {'city': city.name, 'date': date},
                ).toString(),
              ),
            ),
          ] else if (!state.isLoading &&
              (state.snapshot != null || state.error == null)) ...[
            const SizedBox(height: 24),
            Semantics(
              liveRegion: true,
              child: const Text(
                'Этот вечер больше недоступен. Вернитесь к списку и выберите другой день.',
              ),
            ),
            TextButton(
              onPressed: () => context.go('/forecast'),
              child: const Text('К прогнозу'),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeatherMetrics extends StatefulWidget {
  const _WeatherMetrics({super.key, required this.evening});

  final ForecastEvening evening;

  @override
  State<_WeatherMetrics> createState() => _WeatherMetricsState();
}

class _WeatherMetricsState extends State<_WeatherMetrics> {
  bool _showHour = false;

  @override
  Widget build(BuildContext context) {
    final evening = widget.evening;
    final duration = motionDuration(context);
    final card = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _WeatherMetric(
                    icon: Icons.cloud_outlined,
                    label: 'Облачность — ${evening.cloudPct}%',
                  ),
                ),
                Semantics(
                  expanded: _showHour,
                  child: IconButton(
                    tooltip: _showHour
                        ? 'Скрыть час прогноза'
                        : 'Показать час прогноза',
                    icon: Icon(_showHour ? Icons.info : Icons.info_outline),
                    onPressed: () => setState(() => _showHour = !_showHour),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _WeatherMetric(
              icon: Icons.water_drop_outlined,
              label: 'Вероятность дождя — ${evening.rainPct}%',
            ),
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOut,
              alignment: Alignment.topLeft,
              child: _showHour
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12, right: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Прогноз на ${clockLabel(evening.localForecastHour)} — ближайший к закату час.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
    if (duration == Duration.zero) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOut,
      child: card,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class _WeatherMetric extends StatelessWidget {
  const _WeatherMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
      ],
    );
  }
}
