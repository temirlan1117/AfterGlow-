import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'trips_controller.dart';
import 'trip_details_screen.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final trips = ref.watch(tripsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Мои выезды')),
      body: trips.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Не удалось загрузить выезды.'),
              OutlinedButton(
                onPressed: () => ref.invalidate(tripsProvider),
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
        data: (items) => items.isNotEmpty
            ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final trip = items[index];
                  return Card(
                    child: ListTile(
                      title: Text(trip.placeName),
                      subtitle: Text(
                        '${trip.city.label}\n${tripTimeLabel(trip.departureAtUtc, trip.zoneId)}',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/trips/${trip.id}'),
                    ),
                  );
                },
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 72,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Место для ваших планов',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Выездов пока нет. Выберите вечер в прогнозе и создайте план фотопрогулки.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.go('/forecast'),
                    child: const Text('Выбрать вечер'),
                  ),
                ],
              ),
      ),
    );
  }
}
