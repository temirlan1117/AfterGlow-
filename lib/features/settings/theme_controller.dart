import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/settings_providers.dart';

class ThemeSettings {
  const ThemeSettings({required this.mode, this.isSaving = false, this.error});

  final ThemeMode mode;
  final bool isSaving;
  final String? error;
}

final themeControllerProvider =
    NotifierProvider<ThemeController, ThemeSettings>(ThemeController.new);

class ThemeController extends Notifier<ThemeSettings> {
  @override
  ThemeSettings build() {
    final repository = ref.watch(settingsRepositoryProvider);
    return ThemeSettings(mode: repository.readThemeMode());
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.isSaving || state.mode == mode) return;
    final previousMode = state.mode;
    state = ThemeSettings(mode: mode, isSaving: true);
    try {
      await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
      if (ref.mounted) state = ThemeSettings(mode: mode);
    } catch (_) {
      if (!ref.mounted) return;
      state = ThemeSettings(
        mode: previousMode,
        error: 'Не удалось сохранить тему. Попробуйте ещё раз.',
      );
    }
  }
}
