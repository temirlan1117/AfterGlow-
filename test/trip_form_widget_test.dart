import 'support/reminder_fakes.dart';

import 'package:afterglow/app.dart';
import 'package:afterglow/core/notifications/trip_reminders.dart';
import 'package:afterglow/core/router/app_router.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/reminder_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/trip_fixture.dart';
import 'support/widget_harness.dart';

class MockReminderNotifications extends Mock implements ReminderNotifications {}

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
    ReminderNotifications? notifications,
  }) async {
    await tester.runAsync(
      () => LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderPreferencesProvider.overrideWithValue(
            FakeReminderPreferences(),
          ),
          tripReminderSchedulerProvider.overrideWithValue(FakeScheduler()),
          appDatabaseProvider.overrideWithValue(db),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(prefs),
          ),
          clockProvider.overrideWithValue(() => tripTestNow),
          reminderNotificationsProvider.overrideWithValue(
            notifications ?? FakeNotifications(),
          ),
        ],
        child: const AfterGlowApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testAppWidgets(
    'Reminder permission denial saves trip and shows actionable warning',
    (tester) async {
      final notifications = MockReminderNotifications();
      when(() => notifications.requestPermission())
          .thenAnswer((_) async => false);
      when(() => notifications.cancel(any())).thenAnswer((_) async {});
      await start(tester, notifications: notifications);
      await tester.tap(find.text('10 декабря · закат 17:40'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Создать выезд'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Создать выезд'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('trip-place')), 'Парк');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-reminder')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('trip-reminder')));
      await tester.pumpAndSettle();
      expect(find.text('За 15 минут до выезда'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-save')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Выезд сохранён без напоминания'),
        findsOneWidget,
      );
      final trip = await tester.runAsync(
        () async => (await TripsRepository(db).watchAll().first).single,
      );
      expect(trip!.placeName, 'Парк');
      expect(trip.reminderAtUtc, isNull);
      verify(() => notifications.requestPermission()).called(1);
    },
  );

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
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-save')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-place')),
        -200,
        scrollable: find.byType(Scrollable).last,
      );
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
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-save')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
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
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Мои выезды'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ала-Арча'), findsOneWidget);
    },
  );

  testAppWidgets(
    'List, editing and confirmed cancellation update automatically',
    (tester) async {
      await tester.runAsync(
        () => TripsRepository(db).create(
          TripDraft(
            city: City.bishkek,
            zoneId: 'Asia/Bishkek',
            placeName: 'Старое место',
            note: 'Штатив',
            departureAtUtc: DateTime.utc(2026, 12, 10, 11),
            plannedSunsetAtUtc: tripTestEvening.sunsetAtUtc,
          ),
        ),
      );
      await start(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Мои выезды'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Старое место'));
      await tester.pumpAndSettle();
      expect(find.text('Штатив'), findsOneWidget);
      await tester.tap(find.text('Редактировать'));
      await tester.pumpAndSettle();
      expect(find.text('Редактирование выезда'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('trip-place')),
        'Новое место',
      );
      await tester.enterText(
        find.byKey(const Key('trip-note')),
        'Камера и штатив',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.scrollUntilVisible(
        find.byKey(const Key('trip-save')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();
      expect(find.text('Камера и штатив'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Детали выезда'), findsNothing);
      expect(find.text('Новое место'), findsOneWidget);
      expect(find.text('Старое место'), findsNothing);
      await tester.tap(find.text('Новое место'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отменить выезд'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Оставить'));
      await tester.pumpAndSettle();
      expect(find.text('Новое место'), findsOneWidget);
      await tester.tap(find.text('Отменить выезд'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Отменить выезд'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Выездов пока нет'), findsOneWidget);
      expect(
        await tester.runAsync(() => TripsRepository(db).watchAll().first),
        isEmpty,
      );
    },
  );

  testAppWidgets('Invalid trip ID shows missing state', (tester) async {
    await start(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AfterGlowApp)),
    );
    container.read(appRouterProvider).go('/trips/not-a-number');
    await tester.pumpAndSettle();
    expect(find.text('Выезд не найден или уже отменён.'), findsOneWidget);
  });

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
