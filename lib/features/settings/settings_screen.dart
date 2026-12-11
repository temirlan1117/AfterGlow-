import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'theme_controller.dart';
import 'reminder_settings_controller.dart';

String themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'Как в системе',
  ThemeMode.light => 'Светлая',
  ThemeMode.dark => 'Тёмная',
};

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      themeControllerProvider.select((value) => value.mode),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Оформление'),
            subtitle: Text(themeModeLabel(mode)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/settings/appearance'),
          ),
          const ReminderSettingsTile(),
        ],
      ),
    );
  }
}

class ReminderSettingsTile extends ConsumerWidget {
  const ReminderSettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(reminderSettingsProvider)
      .when(
        loading: () => const LinearProgressIndicator(
          semanticsLabel: 'Загрузка настроек напоминаний',
        ),
        error: (error, stack) => ListTile(
          title: const Text('Не удалось прочитать настройки напоминаний'),
          trailing: TextButton(
            onPressed: () => ref.invalidate(reminderSettingsProvider),
            child: const Text('Повторить'),
          ),
        ),
        data: (settings) => Column(
          children: [
            SwitchListTile(
              key: const Key('global-reminders'),
              title: const Text('Напоминания о выездах'),
              subtitle: Text(
                settings.enabled
                    ? 'Включены для выездов с выбранным напоминанием.'
                    : 'Приостановлены. Время напоминаний сохранено в выездах.',
              ),
              value: settings.enabled,
              onChanged: settings.isSaving
                  ? null
                  : ref.read(reminderSettingsProvider.notifier).setEnabled,
            ),
            if (settings.isSaving)
              const LinearProgressIndicator(
                semanticsLabel: 'Обновление напоминаний',
              ),
            if (settings.message != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Semantics(
                  liveRegion: true,
                  child: Text(settings.message!),
                ),
              ),
            TextButton(
              onPressed: settings.isSaving
                  ? null
                  : () => ref
                        .read(reminderSettingsProvider.notifier)
                        .setEnabled(settings.enabled),
              child: const Text('Повторить синхронизацию'),
            ),
          ],
        ),
      );
}

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Оформление')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Тема приложения',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Выберите оформление или используйте настройки устройства.',
          ),
          const SizedBox(height: 24),
          for (final mode in ThemeMode.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(themeModeLabel(mode)),
              leading: Icon(switch (mode) {
                ThemeMode.system => Icons.brightness_auto_outlined,
                ThemeMode.light => Icons.light_mode_outlined,
                ThemeMode.dark => Icons.dark_mode_outlined,
              }),
              trailing: settings.mode == mode ? const Icon(Icons.check) : null,
              selected: settings.mode == mode,
              enabled: !settings.isSaving,
              onTap: () =>
                  ref.read(themeControllerProvider.notifier).setThemeMode(mode),
            ),
          if (settings.isSaving)
            const LinearProgressIndicator(semanticsLabel: 'Сохранение темы'),
          if (settings.error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                settings.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
