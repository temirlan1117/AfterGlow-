import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/city.dart';

class SettingsRepository {
  SettingsRepository(this._preferences);

  final SharedPreferences _preferences;
  static const _themeKey = 'theme_mode';
  static const _cityKey = 'last_city';

  City readCity() =>
      City.fromCode(_preferences.getString(_cityKey)) ?? City.bishkek;

  Future<bool> saveCity(City city) =>
      _preferences.setString(_cityKey, city.name);

  ThemeMode readThemeMode() {
    return _preferences.getString(_themeKey) == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final saved = await _preferences.setString(_themeKey, mode.name);
    if (!saved) {
      throw StateError('Could not save theme preference');
    }
  }
}
