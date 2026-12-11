@Tags(['unit'])
library;

import 'dart:io';

import 'package:afterglow/data/local/app_database.dart';
import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/forecast_repository.dart';
import 'package:afterglow/data/repositories/local_forecast_repository.dart';
import 'package:afterglow/data/repositories/offline_forecast_repository.dart';
import 'package:afterglow/di/database_providers.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/features/forecast/forecast_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class Remote implements ForecastRepository {
  int calls = 0;
  Future<ForecastSnapshot> Function(City) respond = (city) async =>
      sample(city);
  @override
  Future<ForecastSnapshot> fetch(City city) {
    calls++;
    return respond(city);
  }
}

ForecastSnapshot sample(
  City city, {
  List<int> days = const [7, 8],
  int cloud = 20,
}) => ForecastSnapshot(
  fetchedAtUtc: DateTime.utc(2026, 12, 6, 9),
  evenings: [
    for (final day in days)
      ForecastEvening(
        city: city,
        localDate: '2026-12-${day.toString().padLeft(2, '0')}',
        zoneId: 'Asia/Bishkek',
        sunsetAtUtc: DateTime.utc(2026, 12, day, 11, 40),
        forecastHourUtc: DateTime.utc(2026, 12, day, 12),
        cloudPct: cloud,
        rainPct: 10,
        iconUrl: '',
        condition: 'Ясно',
      ),
  ],
);

void main() {
  group('Refresh transactions', () {
    late AppDatabase db;
    late LocalForecastRepository local;
    late Remote remote;
    late OfflineForecastRepository repository;
    setUp(() {
      db = AppDatabase.withExecutor(NativeDatabase.memory());
      local = LocalForecastRepository(db);
      remote = Remote();
      repository = OfflineForecastRepository(remote: remote, local: local);
    });
    tearDown(() => db.close());

    test(
      'Refresh upserts and removes obsolete dates only for its city',
      () async {
        await repository.refresh(City.bishkek);
        await repository.refresh(City.osh);
        remote.respond = (city) async => sample(city, days: [8, 9], cloud: 65);
        await repository.refresh(City.bishkek);
        final cached = (await repository.watchCity(City.bishkek).first)!;
        expect(cached.evenings.map((e) => e.localDate), [
          '2026-12-08',
          '2026-12-09',
        ]);
        expect(cached.evenings.first.cloudPct, 65);
        expect(
          (await repository.watchCity(City.osh).first)!
              .evenings
              .first
              .localDate,
          '2026-12-07',
        );
      },
    );

    test(
      'Network failure preserves rows and original fetch timestamp',
      () async {
        await repository.refresh(City.bishkek);
        remote.respond = (_) async => throw const ForecastFailure('Нет сети');
        await expectLater(
          repository.refresh(City.bishkek),
          throwsA(isA<ForecastFailure>()),
        );
        final cached = (await repository.watchCity(City.bishkek).first)!;
        expect(cached.evenings.length, 2);
        expect(cached.fetchedAtUtc, DateTime.utc(2026, 12, 6, 9));
      },
    );

    test(
      'Write failure rolls back cache instead of publishing API data',
      () async {
        await repository.refresh(City.bishkek);
        remote.respond = (city) async => sample(city, days: [8, 9], cloud: 200);
        await expectLater(
          repository.refresh(City.bishkek),
          throwsA(isA<ForecastFailure>()),
        );
        final cached = (await repository.watchCity(City.bishkek).first)!;
        expect(cached.evenings.map((e) => e.localDate), [
          '2026-12-07',
          '2026-12-08',
        ]);
        expect(cached.evenings.first.cloudPct, 20);
      },
    );

    test('Successful empty response clears only selected city without phantom cards', () async {
      await repository.refresh(City.bishkek);
      await repository.refresh(City.osh);
      remote.respond = (city) async => sample(city, days: []);
      await repository.refresh(City.bishkek);
      expect(await repository.watchCity(City.bishkek).first, isNull);
      expect(await repository.watchCity(City.osh).first, isNotNull);
    });
  });

  test('Controller restores disk cache offline after restart and hides expired evenings', () async {
    final directory = await Directory.systemTemp.createTemp(
      'afterglow_offline_',
    );
    final file = File('${directory.path}/cache.sqlite');
    var db = AppDatabase.withExecutor(NativeDatabase(file));
    ProviderContainer? container;
    try {
      final remote = Remote();
      await OfflineForecastRepository(
        remote: remote,
        local: LocalForecastRepository(db),
      ).refresh(City.bishkek);
      await db.close();
      db = AppDatabase.withExecutor(NativeDatabase(file));
      remote.calls = 0;
      remote.respond = (_) async => throw const ForecastFailure('Нет сети');
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          forecastRepositoryProvider.overrideWithValue(remote),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 7, 12)),
        ],
      );
      final ready = container.listen(
        forecastControllerProvider(City.bishkek),
        (_, _) {},
      );
      addTearDown(ready.close);
      // Read the state as it changes, with a bounded wait in case of regression.
      for (
        var i = 0;
        i < 100 &&
            container.read(forecastControllerProvider(City.bishkek)).isLoading;
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final state = container.read(forecastControllerProvider(City.bishkek));
      expect(state.isLoading, isFalse);
      expect(state.error, isNull);
      expect(state.snapshot!.evenings.single.localDate, '2026-12-08');
      expect(remote.calls, 0);
      await container
          .read(forecastControllerProvider(City.bishkek).notifier)
          .refresh();
      final failed = container.read(forecastControllerProvider(City.bishkek));
      expect(failed.error, 'Нет сети');
      expect(failed.snapshot!.evenings.single.localDate, '2026-12-08');
    } finally {
      container?.dispose();
      await db.close();
      await directory.delete(recursive: true);
    }
  });
}
