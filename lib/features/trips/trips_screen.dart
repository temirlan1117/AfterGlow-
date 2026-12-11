import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'trips_controller.dart';
import 'trip_details_screen.dart';
import '../../core/widgets/accessible_motion.dart';
import '../../core/widgets/action_card.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final trips = ref.watch(tripsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Мои выезды')),
      body: AccessibleSwitcher(
        child: trips.when(
          loading: () => const Center(
            key: ValueKey('loading'),
            child: CircularProgressIndicator(
              semanticsLabel: 'Загрузка выездов',
            ),
          ),
          error: (error, stack) => Center(
            key: const ValueKey('error'),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text('Не удалось загрузить выезды.'),
                    ),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(tripsProvider),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (items) => items.isNotEmpty
              ? ListView.builder(
                  key: const ValueKey('trips'),
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final trip = items[index];
                    return ActionCard(
                      key: ValueKey(trip.id),
                      title: trip.placeName,
                      subtitle:
                          '${trip.city.label}\n${tripTimeLabel(trip.departureAtUtc, trip.zoneId)}',
                      semanticLabel:
                          'Открыть выезд. ${trip.placeName}. ${trip.city.label}. ${tripTimeLabel(trip.departureAtUtc, trip.zoneId)}.',
                      onTap: () => context.go('/trips/${trip.id}'),
                    );
                  },
                )
              : ListView(
                  key: const ValueKey('empty'),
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
      ),
    );
  }
}
