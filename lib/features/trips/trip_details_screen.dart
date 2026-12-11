import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;

import 'trips_controller.dart';
import '../../core/widgets/status_panel.dart';

String tripTimeLabel(DateTime utc, String zoneId) {
  final local = tz.TZDateTime.from(utc, tz.getLocation(zoneId));
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${pad(local.day)}.${pad(local.month)}.${local.year} в ${pad(local.hour)}:${pad(local.minute)}';
}

class TripDetailsScreen extends ConsumerWidget {
  const TripDetailsScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailsProvider(id));
    final cancellation = ref.watch(cancelTripProvider(id));
    return PopScope(
      canPop: !cancellation.isLoading,
      child: Scaffold(
        appBar: AppBar(title: const Text('Детали выезда')),
        body: trip.when(
          loading: () => const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Загрузка деталей выезда',
            ),
          ),
          error: (error, stack) => StatusPanel(
            message: 'Не удалось загрузить выезд.',
            actions: [
              OutlinedButton(
                onPressed: () => ref.invalidate(tripDetailsProvider(id)),
                child: const Text('Повторить'),
              ),
            ],
          ),
          data: (trip) {
            if (trip == null) {
              return StatusPanel(
                message: 'Выезд не найден или уже отменён.',
                actions: [
                  TextButton(
                    onPressed: () => context.go('/trips'),
                    child: const Text('К выездам'),
                  ),
                ],
              );
            }
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    trip.placeName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 16),
                Text(trip.city.label),
                Text(
                  'Выезд: ${tripTimeLabel(trip.departureAtUtc, trip.zoneId)}',
                ),
                Text(
                  'Закат: ${tripTimeLabel(trip.plannedSunsetAtUtc, trip.zoneId)}',
                ),
                Text('Часовой пояс: ${trip.zoneId}'),
                Text(
                  trip.reminderAtUtc == null
                      ? 'Напоминание выключено'
                      : 'Время напоминания: ${tripTimeLabel(trip.reminderAtUtc!, trip.zoneId)} (приблизительно)',
                ),
                const SizedBox(height: 24),
                Text('Заметка', style: Theme.of(context).textTheme.titleMedium),
                Text(trip.note.isEmpty ? 'Без заметки' : trip.note),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: cancellation.isLoading
                      ? null
                      : () => context.push('/trips/$id/edit'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Редактировать'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: cancellation.isLoading
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              scrollable: true,
                              title: const Text('Отменить выезд?'),
                              content: const Text(
                                'План будет удалён с устройства. Это действие нельзя отменить.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Оставить'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: const Text('Отменить выезд'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !context.mounted) return;
                          final success = await ref
                              .read(cancelTripProvider(id).notifier)
                              .cancel();
                          if (success && context.mounted) {
                            final warning = ref
                                .read(cancelTripProvider(id))
                                .asData
                                ?.value;
                            final messenger = ScaffoldMessenger.of(context);
                            context.go('/trips');
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(warning ?? 'Выезд отменён'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Отменить выезд'),
                ),
                if (cancellation.isLoading)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Отмена выезда',
                  ),
                if (cancellation.hasError)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Не удалось отменить выезд. Попробуйте ещё раз.',
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
