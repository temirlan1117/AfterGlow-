@Tags(['unit'])
library;

import 'dart:async';

import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/reminder_preferences.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:afterglow/di/reminder_providers.dart';
import 'package:afterglow/features/settings/theme_controller.dart';
import 'package:afterglow/features/settings/reminder_settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSettings extends Mock implements SettingsRepository {}

class MockReminderSettings extends Mock implements ReminderPreferences {}

void main() {
  setUpAll(() => registerFallbackValue(ThemeMode.system));
  late MockSettings settings;
  late ProviderContainer container;
  setUp(() {
    settings = MockSettings();
    when(() => settings.readThemeMode()).thenReturn(ThemeMode.light);
    container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
    );
  });
  tearDown(() => container.dispose());

  test('Selecting current theme performs no write', () async {
    final controller = container.read(themeControllerProvider.notifier);
    await controller.setThemeMode(ThemeMode.light);
    verifyNever(() => settings.saveThemeMode(any()));
    expect(container.read(themeControllerProvider).isSaving, isFalse);
  });

  test(
    'Pending theme write is optimistic and prevents overlapping changes',
    () async {
      final pending = Completer<void>();
      when(() => settings.saveThemeMode(ThemeMode.dark))
          .thenAnswer((_) => pending.future);
      final controller = container.read(themeControllerProvider.notifier);
      final first = controller.setThemeMode(ThemeMode.dark);
      expect(container.read(themeControllerProvider).mode, ThemeMode.dark);
      expect(container.read(themeControllerProvider).isSaving, isTrue);
      await controller.setThemeMode(ThemeMode.system);
      verifyNever(() => settings.saveThemeMode(ThemeMode.system));
      pending.complete();
      await first;
      expect(container.read(themeControllerProvider).mode, ThemeMode.dark);
      expect(container.read(themeControllerProvider).isSaving, isFalse);
    },
  );

  test(
    'Failed theme change rolls back and successful retry clears the error',
    () async {
      when(() => settings.saveThemeMode(ThemeMode.dark))
          .thenThrow(StateError('Disk failure'));
      final controller = container.read(themeControllerProvider.notifier);
      await controller.setThemeMode(ThemeMode.dark);
      final failed = container.read(themeControllerProvider);
      expect(failed.mode, ThemeMode.light);
      expect(failed.isSaving, isFalse);
      expect(failed.error, contains('Не удалось сохранить'));
      when(() => settings.saveThemeMode(ThemeMode.dark))
          .thenAnswer((_) async {});
      await controller.setThemeMode(ThemeMode.dark);
      expect(container.read(themeControllerProvider).mode, ThemeMode.dark);
      expect(container.read(themeControllerProvider).error, isNull);
      verify(() => settings.saveThemeMode(ThemeMode.dark)).called(2);
    },
  );

  for (final fail in [false, true]) {
    test(
      'Disposed theme controller ignores a late ${fail ? 'failure' : 'success'}',
      () async {
        final pending = Completer<void>();
        when(() => settings.saveThemeMode(ThemeMode.dark))
            .thenAnswer((_) => pending.future);
        final operation = container
            .read(themeControllerProvider.notifier)
            .setThemeMode(ThemeMode.dark);
        container.dispose();
        if (fail) {
          pending.completeError(StateError('Late failure'));
        } else {
          pending.complete();
        }
        await expectLater(operation, completes);
        // The teardown owns a fresh container; the disposed one is not reused.
        container = ProviderContainer();
      },
    );
  }

  test(
    'Reminder settings expose read failure and recover after explicit reload',
    () async {
      final preferences = MockReminderSettings();
      when(preferences.isEnabled)
          .thenThrow(StateError('Cannot read preferences'));
      final scope = ProviderContainer(
        overrides: [reminderPreferencesProvider.overrideWithValue(preferences)],
      );
      scope.listen(reminderSettingsProvider, (_, _) {});
      try {
        await expectLater(
          scope.read(reminderSettingsProvider.future),
          throwsStateError,
        );
        expect(scope.read(reminderSettingsProvider).hasError, isTrue);
        when(preferences.isEnabled).thenAnswer((_) async => false);
        scope.invalidate(reminderSettingsProvider);
        expect(
          (await scope.read(reminderSettingsProvider.future)).enabled,
          isFalse,
        );
        expect(scope.read(reminderSettingsProvider).hasError, isFalse);
      } finally {
        scope.dispose();
      }
    },
  );
}
