import 'dart:convert';
import 'dart:async';

import 'package:afterglow/app.dart';
import 'package:afterglow/core/router/app_router.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:afterglow/features/trips/trip_form_controller.dart';
import 'package:afterglow/features/forecast/forecast_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/reminder_fakes.dart';
import 'support/trip_fixture.dart';
import 'support/widget_harness.dart';

class OfflineLifecycleApi implements ForecastRepository {
  int calls = 0;
  @override
  Future<ForecastSnapshot> fetch(City city) async {
    calls++;
    throw const ForecastFailure('Нет сети');
  }
}

void main() {
  late AppDatabase db;
  setUpAll(tz.initializeTimeZones);
  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => db.close());

  Future<void> start(
    WidgetTester tester, {
    ForecastRepository? api,
    DateTime Function()? clock,
  }) async {
    await tester.runAsync(
      () => LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...reminderTestOverrides,
          appDatabaseProvider.overrideWithValue(db),
          isOfflineProvider.overrideWith((ref) => Stream.value(false)),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(prefs),
          ),
          clockProvider.overrideWithValue(clock ?? () => tripTestNow),
          if (api != null) forecastRepositoryProvider.overrideWithValue(api),
        ],
        child: const AfterGlowApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(AfterGlowApp)));

  for (final editing in [false, true]) {
    testAppWidgets(
      '${editing ? 'Edit' : 'New'} form restores route and all fields after framework restart',
      (tester) async {
        await start(tester);
        int? id;
        if (editing) {
          id = await tester.runAsync(
            () => TripsRepository(db).create(
              TripDraft(
                city: City.bishkek,
                zoneId: 'Asia/Bishkek',
                placeName: 'Старое место',
                departureAtUtc: tripTestEvening.sunsetAtUtc.subtract(
                  const Duration(minutes: 30),
                ),
                plannedSunsetAtUtc: tripTestEvening.sunsetAtUtc,
                note: '',
              ),
            ),
          );
        }
        final route = editing
            ? '/trips/$id/edit'
            : '/trips/new?city=bishkek&date=2026-12-10';
        final previousRoute = editing
            ? '/trips/$id'
            : '/forecast/bishkek/2026-12-10';
        container(tester).read(appRouterProvider).go(previousRoute);
        await tester.pumpAndSettle();
        unawaited(container(tester).read(appRouterProvider).push<void>(route));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('trip-place')),
          '  Ала-Арча  ',
        );
        await tester.enterText(
          find.byKey(const Key('trip-note')),
          'Камера и штатив',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        final provider = editing
            ? editTripFormProvider(id!)
            : tripFormProvider((cityCode: 'bishkek', date: '2026-12-10'));
        final controller = container(tester).read(provider.notifier);
        controller.setLocalDeparture(DateTime(2026, 12, 10), 16, 25);
        controller.setReminderMinutes(30);
        await tester.pumpAndSettle();
        // Orientation changes keep the existing controller and values.
        tester.view.physicalSize = const Size(1200, 800);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        expect(
          container(tester).read(provider).requireValue.place,
          '  Ала-Арча  ',
        );
        await tester.restartAndRestore();
        await tester.pumpAndSettle();
        expect(
          find.text(editing ? 'Редактирование выезда' : 'Новый выезд'),
          findsOneWidget,
        );
        final restored = container(tester).read(provider).requireValue;
        expect(restored.place, '  Ала-Арча  ');
        expect(restored.note, 'Камера и штатив');
        expect(restored.departureAtUtc, DateTime.utc(2026, 12, 10, 10, 25));
        expect(restored.reminderAtUtc, DateTime.utc(2026, 12, 10, 9, 55));
        expect(restored.isSaving, isFalse);
        expect(restored.savedId, isNull);
        await tester.scrollUntilVisible(
          find.byKey(const Key('trip-place')),
          -200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(
          tester
              .widget<TextFormField>(find.byKey(const Key('trip-place')))
              .initialValue,
          restored.place,
        );
        final rows = await tester.runAsync(() => TripsRepository(db).findAll());
        expect(rows, hasLength(editing ? 1 : 0));
        if (editing) expect(rows!.single.placeName, 'Старое место');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          container(tester)
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          previousRoute,
        );
      },
    );
  }

  testAppWidgets(
    'App resumes refresh only after backgrounding and keeps offline cache',
    (tester) async {
      final api = OfflineLifecycleApi();
      await start(
        tester,
        api: api,
        clock: () => tripTestNow.add(const Duration(hours: 1)),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(api.calls, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(api.calls, 1);
      final state = container(tester)
          .read(forecastControllerProvider(City.bishkek));
      expect(state.snapshot!.evenings, hasLength(1));
      expect(state.error, 'Нет сети');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(api.calls, 1);
    },
  );

  test('Restoration validates current time, ignores malformed data and clears after saving', () async {
    await LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot);
    var now = tripTestNow;
    final scope = ProviderContainer(
      overrides: [
        ...reminderTestOverrides,
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    final provider = tripFormProvider((
      cityCode: 'bishkek',
      date: '2026-12-10',
    ));
    scope.listen(provider, (_, _) {});
    try {
      await scope.read(provider.future);
      final controller = scope.read(provider.notifier);
      controller.setPlace('Парк');
      final encoded = controller.restorationData!;
      controller.restoreFields('{bad json');
      controller.restoreFields(jsonEncode({'version': 100}));
      expect(scope.read(provider).requireValue.place, 'Парк');
      now = tripTestEvening.sunsetAtUtc.subtract(const Duration(minutes: 10));
      controller.restoreFields(encoded);
      expect(scope.read(provider).requireValue.errors['departure'], isNotNull);
      expect(await controller.save(), isNull);
      expect(await TripsRepository(db).findAll(), isEmpty);
      now = tripTestNow;
      controller.restoreFields(encoded);
      expect(await controller.save(), isNotNull);
      expect(controller.restorationData, isNull);
    } finally {
      scope.dispose();
    }
  });
}
