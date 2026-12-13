import 'support/reminder_fakes.dart';

import 'dart:async';

import 'package:afterglow/app.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:drift/native.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/widget_harness.dart';

late AppDatabase testDatabase;

class FakeForecastRepository implements ForecastRepository {
  int calls = 0;
  Future<ForecastSnapshot> Function(City city) response = (city) async =>
      snapshot(city);
  @override
  Future<ForecastSnapshot> fetch(City city) {
    calls++;
    return response(city);
  }
}

ForecastSnapshot snapshot(City city, {int cloud = 25}) => ForecastSnapshot(
  fetchedAtUtc: DateTime.utc(2026, 12, 3, 10),
  evenings: [
    ForecastEvening(
      city: city,
      localDate: '2026-12-04',
      zoneId: 'Asia/Bishkek',
      sunsetAtUtc: DateTime.utc(2026, 12, 4, 11, 40),
      forecastHourUtc: DateTime.utc(2026, 12, 4, 12),
      cloudPct: cloud,
      rainPct: 10,
      iconUrl: '',
      condition: 'Переменная облачность',
    ),
  ],
);

Future<void> startApp(
  WidgetTester tester,
  FakeForecastRepository repository, {
  Stream<bool>? offline,
  bool resetPreferences = true,
}) async {
  if (resetPreferences) SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...reminderTestOverrides,
        isOfflineProvider.overrideWith((ref) => offline ?? Stream.value(false)),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences),
        ),
        forecastRepositoryProvider.overrideWithValue(repository),
        appDatabaseProvider.overrideWithValue(testDatabase),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 3)),
      ],
      child: const AfterGlowApp(),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(tz.initializeTimeZones);
  setUp(() => testDatabase = AppDatabase.withExecutor(NativeDatabase.memory()));
  tearDown(() => testDatabase.close());

  testAppWidgets('Restart opens the last selected city from cache', (
    tester,
  ) async {
    final repository = FakeForecastRepository();
    await startApp(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<City>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Каракол').last);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    final offline = FakeForecastRepository()
      ..response = (_) async => throw const ForecastFailure('Нет сети');
    await startApp(tester, offline, resetPreferences: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('karakol-2026-12-04')), findsOneWidget);
    expect(offline.calls, 0);
  });

  testAppWidgets('Cached list and detail open without calling unavailable API', (
    tester,
  ) async {
    final local = LocalForecastRepository(testDatabase);
    await tester.runAsync(
      () => local.replaceCity(City.bishkek, snapshot(City.bishkek)),
    );
    final repository = FakeForecastRepository()
      ..response = (_) async => throw const ForecastFailure('Нет подключения');
    final network = StreamController<bool>();
    addTearDown(network.close);
    await startApp(tester, repository, offline: network.stream);
    network.add(true);
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
    expect(find.text('4 декабря · закат 17:40'), findsOneWidget);
    await tester.tap(find.text('4 декабря · закат 17:40'));
    await tester.pumpAndSettle();
    expect(find.text('Закат в 17:40'), findsOneWidget);
    expect(find.text('Облачность — 25%'), findsOneWidget);
    expect(find.text('Нет сети. Показан сохранённый прогноз.'), findsOneWidget);
    network.add(false);
    await tester.pumpAndSettle();
    expect(find.textContaining('Показан сохранённый прогноз'), findsNothing);

    // A database write, without refreshing the controller, updates the screen.
    await tester.runAsync(
      () => local.replaceCity(City.bishkek, snapshot(City.bishkek, cloud: 61)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Облачность — 61%'), findsOneWidget);
    expect(repository.calls, 0);
  });

  testAppWidgets(
    'Loading, failure and retry lead to evening details and back',
    (tester) async {
      final repository = FakeForecastRepository();
      final pending = Completer<ForecastSnapshot>();
      repository.response = (_) => pending.future;
      await startApp(tester, repository);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      pending.completeError(const ForecastFailure('Нет подключения'));
      await tester.pumpAndSettle();
      expect(find.text('Нет подключения'), findsOneWidget);
      repository.response = (city) async => snapshot(city);
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4 декабря · закат 17:40'));
      await tester.pumpAndSettle();
      expect(find.text('Закат в 17:40'), findsOneWidget);
      expect(find.text('4 декабря, пятница'), findsOneWidget);
      expect(find.text('Вероятность дождя — 10%'), findsOneWidget);
      expect(find.text('Обновлено в 16:00'), findsOneWidget);
      expect(find.textContaining('Прогноз на 18:00'), findsNothing);
      await tester.tap(find.byTooltip('Показать час прогноза'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Прогноз на 18:00'), findsOneWidget);
      await tester.tap(find.byTooltip('Скрыть час прогноза'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Прогноз на 18:00'), findsNothing);
      expect(find.textContaining('Asia/Bishkek'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('4 декабря · закат 17:40'), findsOneWidget);
    },
  );

  testAppWidgets('Failed refresh keeps existing forecast and received time', (
    tester,
  ) async {
    final repository = FakeForecastRepository();
    await startApp(tester, repository);
    await tester.pumpAndSettle();
    repository.response = (_) async =>
        throw const ForecastFailure('Нет подключения');
    await tester.tap(find.byTooltip('Обновить прогноз'));
    await tester.pumpAndSettle();
    expect(find.text('4 декабря · закат 17:40'), findsOneWidget);
    expect(find.text('Нет подключения'), findsOneWidget);
    expect(find.textContaining('Обновлено в 16:00'), findsOneWidget);
  });

  testAppWidgets('Empty response shows guidance without weather cards', (
    tester,
  ) async {
    final repository = FakeForecastRepository();
    repository.response = (_) async =>
        ForecastSnapshot(evenings: [], fetchedAtUtc: DateTime.utc(2026, 12, 3));
    await startApp(tester, repository);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('больше нет предстоящих закатов'),
      findsOneWidget,
    );
    expect(find.text('4 декабря · закат 17:40'), findsNothing);
  });

  testAppWidgets(
    'Late request for previous city cannot overwrite selected city',
    (tester) async {
      final repository = FakeForecastRepository();
      final bishkek = Completer<ForecastSnapshot>();
      repository.response = (city) =>
          city == City.bishkek ? bishkek.future : Future.value(snapshot(city));
      await startApp(tester, repository);
      await tester.tap(find.byType(DropdownButtonFormField<City>));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Ош').last);
      await tester.pumpAndSettle();
      bishkek.complete(snapshot(City.bishkek));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4 декабря · закат 17:40'));
      await tester.pumpAndSettle();
      expect(find.text('Ош'), findsOneWidget);
      expect(find.text('Бишкек'), findsNothing);
      expect(find.text('Закат в 17:40'), findsOneWidget);
    },
  );
}
