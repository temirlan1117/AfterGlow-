@Tags(['unit'])
library;

import 'package:afterglow/data/repositories/reminder_preferences.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockPreferences extends Mock implements SharedPreferences {}

class MockAsyncPreferences extends Mock implements SharedPreferencesAsync {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Missing or obsolete theme values fall back to light mode', () async {
    for (final value in [null, 'obsolete', 'system']) {
      SharedPreferences.setMockInitialValues({
        'theme_mode': ?value,
      });
      final repository = SettingsRepository(
        await SharedPreferences.getInstance(),
      );
      expect(repository.readThemeMode(), ThemeMode.light);
    }
  });

  test('All theme choices survive creation of a fresh repository', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final writer = SettingsRepository(preferences);
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await writer.saveThemeMode(mode);
      final reader = SettingsRepository(preferences);
      expect(reader.readThemeMode(), mode);
      expect(preferences.getString('theme_mode'), mode.name);
    }
  });

  test(
    'Rejected preference writes surface as failure instead of false success',
    () async {
      final preferences = MockPreferences();
      when(() => preferences.setString('theme_mode', 'dark'))
          .thenAnswer((_) async => false);
      await expectLater(
        SettingsRepository(preferences).saveThemeMode(ThemeMode.dark),
        throwsStateError,
      );
    },
  );

  test(
    'UI and background repositories always read the latest reminder setting',
    () async {
      final platform = MockAsyncPreferences();
      bool? stored;
      when(() => platform.getBool(StoredReminderPreferences.key))
          .thenAnswer((_) async => stored);
      when(() => platform.setBool(StoredReminderPreferences.key, any()))
          .thenAnswer((call) async {
            stored = call.positionalArguments[1] as bool;
          });
      final ui = StoredReminderPreferences(preferences: platform);
      final worker = StoredReminderPreferences(preferences: platform);
      expect(await worker.isEnabled(), isTrue);
      await ui.setEnabled(false);
      expect(await worker.isEnabled(), isFalse);
      await ui.setEnabled(true);
      expect(await worker.isEnabled(), isTrue);
      stored = false; // Another engine changes platform storage.
      expect(await ui.isEnabled(), isFalse);
    },
  );

  test(
    'Reminder storage failures propagate without returning an enabled fallback',
    () async {
      final platform = MockAsyncPreferences();
      when(() => platform.getBool(StoredReminderPreferences.key))
          .thenThrow(StateError('Storage unavailable'));
      when(() => platform.setBool(StoredReminderPreferences.key, false))
          .thenThrow(StateError('Read-only storage'));
      final repository = StoredReminderPreferences(preferences: platform);
      await expectLater(repository.isEnabled(), throwsStateError);
      expect(() => repository.setEnabled(false), throwsStateError);
    },
  );
}
