import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  SettingsRepository(this._preferences);

  final SharedPreferences _preferences;
  static const _themeKey = 'theme_mode';

  ThemeMode readThemeMode() {
    return switch (_preferences.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final saved = await _preferences.setString(_themeKey, mode.name);
    if (!saved) {
      throw StateError('Could not save theme preference');
    }
  }
}
