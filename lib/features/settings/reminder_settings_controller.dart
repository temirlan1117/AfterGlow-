import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications/trip_reminder_coordinator.dart';
import '../../di/reminder_providers.dart';

class ReminderSettingsState {
  const ReminderSettingsState(
    this.enabled, {
    this.isSaving = false,
    this.message,
  });
  final bool enabled;
  final bool isSaving;
  final String? message;
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsController, ReminderSettingsState>(
      ReminderSettingsController.new,
      retry: (count, error) => null,
    );

class ReminderSettingsController extends AsyncNotifier<ReminderSettingsState> {
  @override
  Future<ReminderSettingsState> build() async => ReminderSettingsState(
    await ref.watch(reminderPreferencesProvider).isEnabled(),
  );

  Future<void> setEnabled(bool enabled) async {
    final previous = state.asData?.value;
    if (previous == null || previous.isSaving) return;
    state = AsyncData(ReminderSettingsState(previous.enabled, isSaving: true));
    final coordinator = ref.read(tripReminderCoordinatorProvider);
    final preferences = ref.read(reminderPreferencesProvider);
    String? message;
    try {
      await coordinator.setEnabled(enabled);
    } catch (error) {
      message = error is ReminderPermissionDenied
          ? 'Разрешите уведомления в настройках Android, затем повторите включение.'
          : 'Не удалось завершить обновление напоминаний. Повторите синхронизацию.';
    }
    try {
      final saved = await preferences.isEnabled();
      if (ref.mounted) {
        state = AsyncData(ReminderSettingsState(saved, message: message));
      }
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
    }
  }
}
