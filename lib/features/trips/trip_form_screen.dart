import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../forecast/forecast_widgets.dart';
import 'trip_form_controller.dart';

class TripFormScreen extends ConsumerWidget {
  const TripFormScreen({
    super.key,
    this.cityCode = '',
    this.date = '',
    this.tripId,
  });
  final int? tripId;
  final String cityCode;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = tripId == null
        ? tripFormProvider((cityCode: cityCode, date: date))
        : editTripFormProvider(tripId!);
    final state = ref.watch(provider);
    final saving = state.asData?.value.isSaving ?? false;
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tripId == null ? 'Новый выезд' : 'Редактирование выезда'),
          automaticallyImplyLeading: !saving,
        ),
        body: state.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is TripFormException
                        ? error.message
                        : 'Не удалось открыть форму. Попробуйте ещё раз.',
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('Повторить'),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.go(tripId == null ? '/forecast' : '/trips'),
                    child: Text(tripId == null ? 'К прогнозу' : 'К выездам'),
                  ),
                ],
              ),
            ),
          ),
          data: (data) {
            final controller = ref.read(provider.notifier);
            final local = data.localDeparture;
            final sunset = data.localSunset;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  '${data.city.label} · ${dateLabel(sunset.toIso8601String().substring(0, 10))}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('Закат в ${clockLabel(sunset)} · ${data.zoneId}'),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('trip-place'),
                  initialValue: data.place,
                  enabled: !saving,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Место съёмки',
                    hintText: 'Например, парк Ала-Арча',
                    errorText: data.errors['place'],
                  ),
                  onChanged: controller.setPlace,
                ),
                const SizedBox(height: 24),
                Text(
                  'Время выезда',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  tripId == null
                      ? 'По умолчанию — за 30 минут до заката. Время указано для выбранного города.'
                      : 'Время указано для выбранного города. Для прошедшего выезда можно изменить место и заметку, сохранив прежнее время.',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year}',
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              final now = controller.localNow;
                              final today = DateTime(
                                now.year,
                                now.month,
                                now.day,
                              );
                              final last = DateTime(
                                sunset.year,
                                sunset.month,
                                sunset.day,
                              );
                              if (today.isAfter(last)) return;
                              final initial = DateTime(
                                local.year,
                                local.month,
                                local.day,
                              );
                              final chosen = await showDatePicker(
                                context: context,
                                initialDate: initial.isBefore(today)
                                    ? today
                                    : initial,
                                firstDate: today,
                                lastDate: last,
                              );
                              if (chosen != null && context.mounted) {
                                controller.setLocalDeparture(
                                  chosen,
                                  local.hour,
                                  local.minute,
                                );
                              }
                            },
                    ),
                    OutlinedButton.icon(
                      key: const Key('trip-time'),
                      icon: const Icon(Icons.schedule),
                      label: Text(clockLabel(local)),
                      onPressed: saving
                          ? null
                          : () async {
                              final chosen = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: local.hour,
                                  minute: local.minute,
                                ),
                              );
                              if (chosen != null && context.mounted) {
                                controller.setLocalDeparture(
                                  local,
                                  chosen.hour,
                                  chosen.minute,
                                );
                              }
                            },
                    ),
                  ],
                ),
                if (data.errors['departure'] != null)
                  Text(
                    data.errors['departure']!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('trip-note'),
                  initialValue: data.note,
                  enabled: !saving,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: 'Заметка (необязательно)',
                    errorText: data.errors['note'],
                  ),
                  onChanged: controller.setNote,
                ),
                const SizedBox(height: 24),
                if (data.saveError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(data.saveError!),
                    ),
                  ),
                SwitchListTile(
                  key: const Key('trip-reminder'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Напомнить о выезде'),
                  subtitle: const Text(
                    'При сохранении Android запросит разрешение на уведомления.',
                  ),
                  value: data.reminderAtUtc != null,
                  onChanged:
                      saving ||
                          !data.departureAtUtc.isAfter(controller.localNow)
                      ? null
                      : (enabled) =>
                            controller.setReminderMinutes(enabled ? 15 : null),
                ),
                if (data.reminderAtUtc != null) ...[
                  DropdownButtonFormField<int>(
                    key: ValueKey('trip-reminder-${data.reminderMinutes}'),
                    initialValue: data.reminderMinutes,
                    decoration: const InputDecoration(
                      labelText: 'Когда напомнить',
                    ),
                    items:
                        {
                              ...[5, 15, 30],
                              data.reminderMinutes,
                            }
                            .map(
                              (minutes) => DropdownMenuItem(
                                value: minutes,
                                child: Text('За $minutes минут до выезда'),
                              ),
                            )
                            .toList(),
                    onChanged: saving ? null : controller.setReminderMinutes,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Android может задержать уведомление. Если до выезда осталось меньше выбранного интервала, напоминание будет запрошено сразу. После времени выезда оно не показывается.',
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('trip-save'),
                  onPressed: saving || data.savedId != null
                      ? null
                      : () async {
                          FocusScope.of(context).unfocus();
                          final id = await controller.save();
                          if (id == null || !context.mounted) return;
                          final warning = ref
                              .read(provider)
                              .asData
                              ?.value
                              .reminderWarning;
                          final messenger = ScaffoldMessenger.of(context);
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(
                              tripId == null ? '/trips' : '/trips/$id',
                            );
                          }
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                warning ??
                                    (tripId == null
                                        ? 'Выезд сохранён'
                                        : 'Изменения сохранены'),
                              ),
                            ),
                          );
                        },
                  icon: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(saving ? 'Сохранение…' : 'Сохранить выезд'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
