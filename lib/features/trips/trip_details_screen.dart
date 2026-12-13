import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/widgets/status_panel.dart';
import '../../data/models/photo_trip.dart';
import '../settings/reminder_settings_controller.dart';
import 'trips_controller.dart';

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
        appBar: AppBar(title: const Text('Мой выезд')),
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
            final theme = Theme.of(context);
            final errorColor = theme.colorScheme.error;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _TripSummary(trip: trip),
                if (trip.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Row(
                      children: [
                        Icon(
                          Icons.notes_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Заметка',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(trip.note.trim(), style: theme.textTheme.bodyLarge),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: cancellation.isLoading
                      ? null
                      : () => context.push('/trips/$id/edit'),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text(
                    'Изменить выезд',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: errorColor,
                    side: BorderSide(
                      color: cancellation.isLoading
                          ? theme.colorScheme.outlineVariant
                          : errorColor,
                    ),
                  ),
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
                                  style: FilledButton.styleFrom(
                                    backgroundColor: errorColor,
                                    foregroundColor: theme.colorScheme.onError,
                                  ),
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
                  label: const Text(
                    'Отменить выезд',
                    textAlign: TextAlign.center,
                  ),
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

class _TripSummary extends ConsumerWidget {
  const _TripSummary({required this.trip});

  final PhotoTrip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final zone = tz.getLocation(trip.zoneId);
    final departure = tz.TZDateTime.from(trip.departureAtUtc, zone);
    final sunset = tz.TZDateTime.from(trip.plannedSunsetAtUtc, zone);
    final time = DateFormat.Hm('ru');
    final sunsetLabel = DateUtils.isSameDay(departure, sunset)
        ? time.format(sunset)
        : DateFormat('d MMMM, HH:mm', 'ru').format(sunset);
    final reminder = trip.reminderAtUtc;
    final paused =
        reminder != null &&
        ref.watch(reminderSettingsProvider).value?.enabled == false;
    final interval = sunset.difference(departure);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(trip.placeName, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${trip.city.label} · ${DateFormat('d MMMM, EEEE', 'ru').format(departure)}',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ScheduleRow(
                  Icons.directions_car_outlined,
                  'Выезд',
                  time.format(departure),
                ),
                const SizedBox(height: 16),
                _ScheduleRow(Icons.wb_twilight_outlined, 'Закат', sunsetLabel),
                const SizedBox(height: 16),
                _ScheduleRow(
                  reminder == null || paused
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_outlined,
                  'Напоминание',
                  reminder == null
                      ? 'Выключено'
                      : paused
                      ? 'Приостановлено'
                      : 'За ${trip.departureAtUtc.difference(reminder).inMinutes} минут',
                ),
                if (interval.inMinutes > 0) ...[
                  const Divider(height: 32),
                  Text(
                    'От выезда до заката — ${_durationLabel(interval)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

String _durationLabel(Duration interval) {
  final hours = interval.inHours;
  final minutes = interval.inMinutes.remainder(60);
  return [if (hours > 0) '$hours ч', if (minutes > 0) '$minutes мин'].join(' ');
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                Text(value, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
