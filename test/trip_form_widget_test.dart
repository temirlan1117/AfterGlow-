import 'package:afterglow/app.dart';
import 'package:afterglow/core/router/app_router.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/trip_fixture.dart';
import 'support/widget_harness.dart';

void main() {
  late AppDatabase db;
  setUpAll(tz.initializeTimeZones);
  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    await tester.runAsync(
      () => LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(prefs),
          ),
          clockProvider.overrideWithValue(() => tripTestNow),
        ],
        child: const AfterGlowApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testAppWidgets(
    'Forecast to evening to form: validation and offline creation',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('10 декабря · закат 17:40'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Создать выезд'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Создать выезд'));
      await tester.pumpAndSettle();
      expect(find.text('Новый выезд'), findsOneWidget);
      expect(find.text('17:10'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('trip-save')));
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('trip-place')));
      expect(find.text('Укажите место съёмки'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('trip-place')),
        '  Ала-Арча  ',
      );
      await tester.enterText(
        find.byKey(const Key('trip-note')),
        'Взять штатив',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.ensureVisible(find.byKey(const Key('trip-save')));
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();
      expect(find.text('Выезд сохранён'), findsOneWidget);
      expect(find.text('Новый выезд'), findsNothing);
      final saved = await tester.runAsync(
        () => TripsRepository(db).watchAll().first,
      );
      expect(saved!.single.placeName, 'Ала-Арча');
      expect(saved.single.note, 'Взять штатив');
      expect(saved.single.departureAtUtc, DateTime.utc(2026, 12, 10, 11, 10));
    },
  );

  testAppWidgets(
    'Direct creation route with missing cache shows error and retry',
    (tester) async {
      await start(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AfterGlowApp)),
      );
      container
          .read(appRouterProvider)
          .go('/trips/new?city=osh&date=2026-12-10');
      await tester.pumpAndSettle();
      expect(find.textContaining('Вечер не найден'), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
      expect(find.byKey(const Key('trip-save')), findsNothing);
    },
  );
}
