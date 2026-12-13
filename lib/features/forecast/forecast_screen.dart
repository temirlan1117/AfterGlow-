import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import '../../core/widgets/action_card.dart';
import 'forecast_controller.dart';
import 'forecast_widgets.dart';

class ForecastScreen extends ConsumerWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final city = ref.watch(selectedCityProvider);
    final state = ref.watch(forecastControllerProvider(city));
    final evenings = state.snapshot?.evenings ?? <ForecastEvening>[];
    Future<void> refresh() =>
        ref.read(forecastControllerProvider(city).notifier).refresh();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Прогноз'),
        actions: [
          IconButton(
            onPressed: state.isLoading ? null : refresh,
            tooltip: 'Обновить прогноз',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          itemCount: evenings.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Поймайте вечерний свет',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<City>(
                    isExpanded: true,
                    key: ValueKey(city),
                    initialValue: city,
                    decoration: const InputDecoration(
                      labelText: 'Город',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final item in City.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      final saved = await ref
                          .read(selectedCityProvider.notifier)
                          .select(value);
                      if (saved ||
                          !context.mounted ||
                          ref.read(selectedCityProvider) != value) {
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Не удалось запомнить город для следующего запуска.',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Ближайшие вечера · прогноз до трёх дней'),
                  const SizedBox(height: 12),
                  ForecastStatus(
                    state: state,
                    onRetry: refresh,
                    showSource: false,
                  ),
                  if (!state.isLoading &&
                      evenings.isEmpty &&
                      (state.snapshot != null || state.error == null))
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'В доступном прогнозе больше нет предстоящих закатов. Обновите прогноз позже или выберите другой город.',
                      ),
                    ),
                ],
              );
            }
            final evening = evenings[index - 1];
            return ActionCard(
              key: ValueKey('${city.name}-${evening.localDate}'),
              leading: WeatherIcon(evening: evening),
              title:
                  '${dateLabel(evening.localDate)} · закат ${clockLabel(evening.localSunset)}',
              subtitle:
                  'Облачность: ${evening.cloudPct} %\nВероятность дождя: ${evening.rainPct} %',
              semanticLabel:
                  'Открыть вечер. ${city.label}, ${dateLabel(evening.localDate)}. Закат в ${clockLabel(evening.localSunset)}. ${evening.condition}. Облачность ${evening.cloudPct} процентов. Вероятность дождя ${evening.rainPct} процентов.',
              onTap: () =>
                  context.go('/forecast/${city.name}/${evening.localDate}'),
            );
          },
        ),
      ),
    );
  }
}
