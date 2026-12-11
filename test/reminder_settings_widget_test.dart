import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/reminder_providers.dart';
import 'package:afterglow/features/settings/settings_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/reminder_fakes.dart';
import 'support/widget_harness.dart';

void main() {
  late AppDatabase db;
  late FakeReminderPreferences preferences;
  late FakeScheduler scheduler;
  late FakeNotifications notifications;
  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    preferences = FakeReminderPreferences();
    scheduler = FakeScheduler();
    notifications = FakeNotifications();
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    // Open native SQLite outside the widget test's fake async zone.
    await tester.runAsync(() => db.customSelect('SELECT 1').get());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          reminderPreferencesProvider.overrideWithValue(preferences),
          tripReminderSchedulerProvider.overrideWithValue(scheduler),
          reminderNotificationsProvider.overrideWithValue(notifications),
        ],
        child: const MaterialApp(home: Scaffold(body: ReminderSettingsTile())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testAppWidgets(
    'Global toggle persists disable, restores on reopen and enables again',
    (tester) async {
      await start(tester);
      await tester.tap(find.byKey(const Key('global-reminders')));
      await tester.pumpAndSettle();
      expect(preferences.enabled, isFalse);
      expect(find.textContaining('Приостановлены'), findsOneWidget);
      expect(scheduler.cancelAllCount, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await start(tester);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('global-reminders')))
            .value,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('global-reminders')));
      await tester.pumpAndSettle();
      expect(preferences.enabled, isTrue);
      expect(notifications.requests, 1);
    },
  );

  testAppWidgets(
    'Cancellation failure leaves switch off and offers working retry',
    (tester) async {
      scheduler.failCancel = true;
      await start(tester);
      await tester.tap(find.byKey(const Key('global-reminders')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('global-reminders')))
            .value,
        isFalse,
      );
      expect(find.textContaining('Не удалось завершить'), findsOneWidget);
      scheduler.failCancel = false;
      await tester.tap(find.text('Повторить синхронизацию'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось завершить'), findsNothing);
      expect(preferences.enabled, isFalse);
      expect(scheduler.cancelAllCount, 1);
    },
  );
}
