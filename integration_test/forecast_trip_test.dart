import 'package:afterglow/app.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/remote/forecast_dto.dart';
import 'package:afterglow/data/remote/weather_api.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import '../test/support/forecast_fixture.dart';
import '../test/support/reminder_fakes.dart';

// Keep the real DTO mapping, repositories, drift streams and navigation.
class _FixtureApi implements WeatherApi {
  @override
  Future<ForecastResponseDto> forecast({
    required String key,
    required String query,
    int days = 3,
    String language = 'ru',
  }) async => ForecastResponseDto.fromJson(forecastFixture(icon: ''));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  testWidgets('Plan a trip from the forecast and open the saved trip', (
    tester,
  ) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    DateTime now() => DateTime.utc(2026, 12, 3, 12);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(prefs),
          ),
          forecastRepositoryProvider.overrideWithValue(
            ApiForecastRepository(_FixtureApi(), apiKey: 'fixture', now: now),
          ),
          clockProvider.overrideWithValue(now),
          isOfflineProvider.overrideWith((ref) => Stream.value(false)),
        ],
        child: const AfterGlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> reveal(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        180,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    final evening = find.byKey(const ValueKey('bishkek-2026-12-04'));
    await reveal(evening);
    await tester.tap(evening);
    await tester.pumpAndSettle();
    expect(find.text('Закат в 17:40'), findsOneWidget);
    expect(find.text('Облачность — 25%'), findsOneWidget);
    await tester.tap(find.byTooltip('Показать час прогноза'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Прогноз на 18:00'), findsOneWidget);

    final plan = find.text('Запланировать выезд');
    await reveal(plan);
    await tester.tap(plan);
    await tester.pumpAndSettle();
    expect(find.text('Новый выезд'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('trip-place')), 'Ала-Арча');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('trip-save'));
    await reveal(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Новый выезд'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Мои выезды'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ала-Арча'));
    await tester.pumpAndSettle();
    expect(find.text('Мой выезд'), findsOneWidget);
    expect(find.text('17:10'), findsOneWidget);
    final saved = (await TripsRepository(db).findAll()).single;
    expect(saved.city, City.bishkek);
    expect(saved.placeName, 'Ала-Арча');
    expect(saved.departureAtUtc, DateTime.utc(2026, 12, 4, 11, 10));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
