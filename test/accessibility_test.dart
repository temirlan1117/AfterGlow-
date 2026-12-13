import 'dart:math' as math;

import 'package:afterglow/app.dart';
import 'package:afterglow/core/router/app_router.dart';
import 'package:afterglow/core/theme/app_theme.dart';
import 'package:afterglow/core/widgets/accessible_motion.dart';
import 'package:afterglow/core/widgets/action_card.dart';
import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/photo_trip.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/settings_repository.dart';
import 'package:afterglow/data/repositories/trips_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/di/settings_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/reminder_fakes.dart';
import 'support/trip_fixture.dart';
import 'support/widget_harness.dart';

void testWithSemantics(String name, WidgetTesterCallback callback) {
  testWidgets(name, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await callback(tester);
    } finally {
      handle.dispose();
    }
  });
}

void main() {
  setUpAll(tz.initializeTimeZones);

  testWithSemantics(
    'Action card has one labelled semantic action and supports keyboard activation',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ActionCard(
              title: 'Парк',
              subtitle: 'Бишкек, 17:10',
              semanticLabel: 'Открыть выезд. Парк. Бишкек, 17:10.',
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Открыть выезд. Парк. Бишкек, 17:10.'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.byType(ActionCard)),
        matchesSemantics(
          label: 'Открыть выезд. Парк. Бишкек, 17:10.',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 1);
    },
  );

  testWithSemantics('Outgoing animated state cannot be read or tapped', (
    tester,
  ) async {
    var oldTaps = 0;
    Widget view(String label) => MaterialApp(
      home: Scaffold(
        body: AccessibleSwitcher(
          child: TextButton(
            key: ValueKey(label),
            onPressed: () {
              if (label == 'Старый') oldTaps++;
            },
            child: Text(label),
          ),
        ),
      ),
    );
    await tester.pumpWidget(view('Старый'));
    await tester.pumpWidget(view('Новый'));
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.bySemanticsLabel('Старый'), findsNothing);
    expect(find.bySemanticsLabel('Новый'), findsOneWidget);
    await tester.tap(find.text('Новый'));
    expect(oldTaps, 0);
    await tester.pumpAndSettle();
    expect(find.text('Старый'), findsNothing);
  });

  for (final accessibleNavigation in [false, true]) {
    testWidgets(
      'Custom animation respects ${accessibleNavigation ? 'accessible navigation' : 'reduced motion'}',
      (tester) async {
        Widget view(String value) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: !accessibleNavigation,
              accessibleNavigation: accessibleNavigation,
            ),
            child: AccessibleSwitcher(child: Text(value, key: ValueKey(value))),
          ),
        );
        await tester.pumpWidget(view('Первый'));
        await tester.pumpWidget(view('Второй'));
        expect(find.byType(AnimatedSwitcher), findsNothing);
        expect(find.text('Первый'), findsNothing);
        expect(find.text('Второй'), findsOneWidget);
      },
    );
  }

  test(
    'Text and essential colors have at least 4.5 contrast in both themes',
    () {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance();
        final y = b.computeLuminance();
        return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
      }

      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final scheme = theme.colorScheme;
        for (final pair in [
          (scheme.onSurface, scheme.surface),
          (scheme.onSurfaceVariant, scheme.surfaceContainerHighest),
          (scheme.onPrimary, scheme.primary),
          (scheme.primary, scheme.surface),
          (scheme.error, scheme.surface),
        ]) {
          expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
        }
      }
    },
  );

  for (final mode in ['light', 'dark']) {
    testAppWidgets(
      'Main screens fit 320px width with 200% text in $mode theme',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 800);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final db = AppDatabase.withExecutor(NativeDatabase.memory());
        addTearDown(db.close);
        late int id;
        await tester.runAsync(() async {
          await LocalForecastRepository(db)
              .upsert(City.bishkek, tripTestSnapshot);
          id = await TripsRepository(db).create(
            TripDraft(
              city: City.bishkek,
              zoneId: 'Asia/Bishkek',
              placeName: 'Длинное название места для вечерней фотопрогулки',
              departureAtUtc: tripTestEvening.sunsetAtUtc.subtract(
                const Duration(minutes: 30),
              ),
              plannedSunsetAtUtc: tripTestEvening.sunsetAtUtc,
              note: 'Камера и штатив',
              reminderAtUtc: tripTestEvening.sunsetAtUtc.subtract(
                const Duration(minutes: 45),
              ),
            ),
          );
        });
        SharedPreferences.setMockInitialValues({'theme_mode': mode});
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
              clockProvider.overrideWithValue(() => tripTestNow),
            ],
            child: const AfterGlowApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          MediaQuery.textScalerOf(tester.element(find.byType(NavigationBar)))
              .scale(16),
          32,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AfterGlowApp)),
        );
        final router = container.read(appRouterProvider);
        for (final route in [
          '/forecast',
          '/forecast/bishkek/2026-12-10',
          '/trips',
          '/trips/$id',
          '/trips/$id/edit',
          '/settings',
          '/settings/appearance',
        ]) {
          router.go(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: route);
          final lists = find.byType(ListView);
          if (lists.evaluate().isNotEmpty) {
            final scrollable = find
                .descendant(of: lists.last, matching: find.byType(Scrollable))
                .first;
            for (var i = 0; i < 12; i++) {
              final position = tester
                  .state<ScrollableState>(scrollable)
                  .position;
              if (position.extentAfter == 0) break;
              position.jumpTo(
                math.min(position.pixels + 300, position.maxScrollExtent),
              );
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '$route scroll $i',
              );
            }
          }
        }
      },
    );
  }
}
