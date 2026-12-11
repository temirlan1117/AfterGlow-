@Tags(['unit'])
library;

import 'dart:async';

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/features/forecast/forecast_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/trip_fixture.dart';

class LifecycleApi implements ForecastRepository {
  int calls = 0;
  Future<ForecastSnapshot> Function() response = () async => tripTestSnapshot;
  @override
  Future<ForecastSnapshot> fetch(City city) {
    calls++;
    return response();
  }
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late LifecycleApi api;
  late DateTime now;
  final provider = forecastControllerProvider(City.bishkek);
  setUp(() async {
    now = tripTestNow.add(const Duration(minutes: 10));
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    await LocalForecastRepository(db).upsert(City.bishkek, tripTestSnapshot);
    api = LifecycleApi();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        forecastRepositoryProvider.overrideWithValue(api),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    final ready = Completer<void>();
    container.listen(provider, (_, value) {
      if (!value.isReading && !ready.isCompleted) ready.complete();
    });
    await ready.future.timeout(const Duration(seconds: 3));
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('Resume keeps fresh cache and refreshes stale cache once while request is pending', () async {
    final controller = container.read(provider.notifier);
    await controller.onResume();
    expect(api.calls, 0);
    now = tripTestNow.add(const Duration(minutes: 30));
    final pending = Completer<ForecastSnapshot>();
    api.response = () => pending.future;
    final first = controller.onResume();
    await controller.onResume();
    expect(api.calls, 1);
    pending.complete(
      ForecastSnapshot(evenings: tripTestSnapshot.evenings, fetchedAtUtc: now),
    );
    await first;
    expect(
      (await LocalForecastRepository(
        db,
      ).watchCity(City.bishkek).first).single.fetchedAtUtc,
      now,
    );
  });

  test('Offline resume keeps cache, hides passed sunsets and throttles automatic retries', () async {
    final controller = container.read(provider.notifier);
    api.response = () async => throw const ForecastFailure('Нет сети');
    now = tripTestNow.add(const Duration(hours: 1));
    await controller.onResume();
    expect(container.read(provider).snapshot!.evenings, hasLength(1));
    expect(container.read(provider).error, 'Нет сети');
    await controller.onResume();
    expect(api.calls, 1);
    now = tripTestEvening.sunsetAtUtc;
    await controller.onResume();
    expect(container.read(provider).snapshot!.evenings, isEmpty);
    expect(
      (await LocalForecastRepository(db).watchCity(City.bishkek).first),
      hasLength(1),
    );
    expect(api.calls, 2);
    await controller.refresh();
    expect(api.calls, 3); // Explicit retry remains available immediately.
  });
}
