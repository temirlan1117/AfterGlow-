import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ReminderPreferences {
  Future<bool> isEnabled();
  Future<void> setEnabled(bool enabled);
}

/// No isolate-local cache: the UI and WorkManager engine read the same value.
class StoredReminderPreferences implements ReminderPreferences {
  StoredReminderPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  static const key = 'trip_reminders_enabled';

  @override
  Future<bool> isEnabled() async => await _preferences.getBool(key) ?? true;

  @override
  Future<void> setEnabled(bool enabled) => _preferences.setBool(key, enabled);
}
