import 'support/reminder_fakes.dart';

import 'package:afterglow/app.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:drift/native.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/widget_harness.dart';

late AppDatabase testDatabase;

Future<void> pumpApp(WidgetTester tester) async {
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...reminderTestOverrides,
        appDatabaseProvider.overrideWithValue(testDatabase),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences),
        ),
      ],
      child: const AfterGlowApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> selectTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Brightness appBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(NavigationBar))).brightness;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    testDatabase = AppDatabase.withExecutor(NativeDatabase.memory());
  });
  tearDown(() => testDatabase.close());

  testAppWidgets('Tabs preserve nested settings route and back pops it', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Поймайте вечерний свет'), findsOneWidget);
    await selectTab(tester, 'Настройки');
    await tester.tap(find.text('Оформление'));
    await tester.pumpAndSettle();
    expect(find.text('Тема приложения'), findsOneWidget);

    await selectTab(tester, 'Мои выезды');
    expect(find.text('Место для ваших планов'), findsOneWidget);
    await selectTab(tester, 'Прогноз');
    expect(find.text('Поймайте вечерний свет'), findsOneWidget);
    await selectTab(tester, 'Настройки');
    expect(find.text('Тема приложения'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Тема приложения'), findsNothing);
    expect(find.text('Оформление'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testAppWidgets('Theme changes immediately and is restored with a fresh app', (
    tester,
  ) async {
    await pumpApp(tester);
    await selectTab(tester, 'Настройки');
    await tester.tap(find.text('Оформление'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тёмная'));
    await tester.pumpAndSettle();
    expect(appBrightness(tester), Brightness.dark);
    expect(find.text('Тема приложения'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpApp(tester);
    expect(appBrightness(tester), Brightness.dark);

    await selectTab(tester, 'Настройки');
    await tester.tap(find.text('Оформление'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Светлая'));
    await tester.pumpAndSettle();
    expect(appBrightness(tester), Brightness.light);
  });

  testAppWidgets('Legacy system choice defaults to a fixed light theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
    final platform = tester.binding.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    platform.platformBrightnessTestValue = Brightness.light;
    await pumpApp(tester);
    expect(appBrightness(tester), Brightness.light);
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(appBrightness(tester), Brightness.light);
    await selectTab(tester, 'Настройки');
    await tester.tap(find.text('Оформление'));
    await tester.pumpAndSettle();
    expect(find.text('Как в системе'), findsNothing);
    expect(find.text('Светлая'), findsOneWidget);
    expect(find.text('Тёмная'), findsOneWidget);
  });
}
