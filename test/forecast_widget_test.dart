import 'dart:async';

import 'package:afterglow/app.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

class FakeForecastRepository implements ForecastRepository {
  Future<ForecastSnapshot> Function(City city) response = (city) async =>
      snapshot(city);
  @override
  Future<ForecastSnapshot> fetch(City city) => response(city);
}

ForecastSnapshot snapshot(City city) => ForecastSnapshot(
  fetchedAtUtc: DateTime.utc(2026, 12, 3, 10),
  evenings: [
    ForecastEvening(
      city: city,
      localDate: '2026-12-04',
      zoneId: 'Asia/Bishkek',
      sunsetAtUtc: DateTime.utc(2026, 12, 4, 11, 40),
      forecastHourUtc: DateTime.utc(2026, 12, 4, 12),
      cloudPct: 25,
      rainPct: 10,
      iconUrl: '',
      condition: 'Переменная облачность',
    ),
  ],
);

Future<void> startApp(
  WidgetTester tester,
  FakeForecastRepository repository,
) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences),
        ),
        forecastRepositoryProvider.overrideWithValue(repository),
      ],
      child: const AfterGlowApp(),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(tz.initializeTimeZones);

  testWidgets('Loading, failure and retry lead to evening details and back', (
    tester,
  ) async {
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
    expect(find.textContaining('Показатели за 18:00'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('4 декабря · закат 17:40'), findsOneWidget);
  });

  testWidgets('Failed refresh keeps existing forecast and received time', (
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
    expect(find.text('Показан ранее загруженный прогноз.'), findsOneWidget);
    expect(find.textContaining('Получено:'), findsOneWidget);
  });

  testWidgets('Empty response shows guidance without weather cards', (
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

  testWidgets('Late request for previous city cannot overwrite selected city', (
    tester,
  ) async {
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
    expect(find.textContaining('для города Ош'), findsOneWidget);
  });
}
