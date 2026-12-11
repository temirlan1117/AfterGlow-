import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import 'forecast_controller.dart';
import 'forecast_widgets.dart';
import '../../core/widgets/status_panel.dart';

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
        padding: const EdgeInsets.all(24),
        children: [
          ForecastStatus(
            state: state,
            onRetry: () =>
                ref.read(forecastControllerProvider(city).notifier).refresh(),
          ),
          if (evening != null) ...[
            Semantics(
              header: true,
              child: Text(
                dateLabel(evening.localDate),
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 24),
            ExcludeSemantics(child: WeatherIcon(evening: evening)),
            const SizedBox(height: 16),
            Text(
              'Закат в ${clockLabel(evening.localSunset)}',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(evening.condition),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Облачность: ${evening.cloudPct} %',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Вероятность дождя: ${evening.rainPct} %',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Показатели за ${clockLabel(evening.localForecastHour)} — ближайший прогнозный час к закату.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Время указано для города ${city.label} (${evening.zoneId}).'),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Создать выезд'),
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
