@Tags(['unit'])
library;

import 'dart:async';

import 'package:afterglow/data/models/city.dart';
import 'package:afterglow/data/models/forecast_evening.dart';
import 'package:afterglow/data/repositories/offline_forecast_repository.dart';
import 'package:afterglow/di/forecast_providers.dart';
import 'package:afterglow/features/forecast/forecast_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'support/trip_fixture.dart';

class MockOfflineForecast extends Mock implements OfflineForecastRepository {}

void main() {
  late StreamController<ForecastSnapshot?> stream;
  late MockOfflineForecast repository;
  late ProviderContainer container;
  final provider = forecastControllerProvider(City.bishkek);
  setUp(() {
    stream = StreamController<ForecastSnapshot?>();
    repository = MockOfflineForecast();
    when(() => repository.watchCity(City.bishkek))
        .thenAnswer((_) => stream.stream);
    container = ProviderContainer(
      overrides: [
        offlineForecastRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(
          () => tripTestNow.add(const Duration(hours: 1)),
        ),
      ],
    );
    container.listen(provider, (_, _) {});
  });
  tearDown(() async {
    container.dispose();
    await stream.close();
  });

  Future<ForecastState> waitFor(bool Function(ForecastState) predicate) async {
    final result = Completer<ForecastState>();
    final subscription = container.listen(provider, (_, next) {
      if (predicate(next) && !result.isCompleted) result.complete(next);
    }, fireImmediately: true);
    try {
      return await result.future.timeout(const Duration(seconds: 3));
    } finally {
      subscription.close();
    }
  }

  test(
    'Database stream error preserves cache and a successful retry clears it',
    () async {
      stream.add(tripTestSnapshot);
      await waitFor((state) => !state.isReading);
      stream.addError(StateError('SQLite internal details'));
      final failed = await waitFor((state) => state.error != null);
      expect(failed.snapshot!.evenings.single, tripTestEvening);
      expect(failed.error, contains('Не удалось прочитать'));
      expect(failed.error, isNot(contains('SQLite')));
      when(() => repository.refresh(City.bishkek)).thenAnswer((_) async {
        stream.add(tripTestSnapshot);
      });
      await container.read(provider.notifier).refresh();
      final recovered = await waitFor(
        (state) => !state.isLoading && state.error == null,
      );
      expect(recovered.snapshot!.evenings.single, tripTestEvening);
    },
  );

  test(
    'Resume during initial read waits for cache before starting one refresh',
    () async {
      final started = Completer<void>();
      final pending = Completer<void>();
      when(() => repository.refresh(City.bishkek)).thenAnswer((_) {
        started.complete();
        return pending.future;
      });
      await container.read(provider.notifier).onResume();
      verifyNever(() => repository.refresh(City.bishkek));
      stream.add(tripTestSnapshot);
      await started.future.timeout(const Duration(seconds: 3));
      expect(
        container.read(provider).snapshot!.evenings.single,
        tripTestEvening,
      );
      await container.read(provider.notifier).onResume();
      verify(() => repository.refresh(City.bishkek)).called(1);
      pending.complete();
      await waitFor((state) => !state.isLoading);
    },
  );

  test('Unexpected refresh error is sanitized and late completion after disposal is safe', () async {
    stream.add(tripTestSnapshot);
    await waitFor((state) => !state.isReading);
    when(() => repository.refresh(City.bishkek))
        .thenThrow(StateError('sensitive transport error'));
    final controller = container.read(provider.notifier);
    await controller.refresh();
    expect(
      container.read(provider).error,
      'Не удалось загрузить прогноз. Попробуйте ещё раз.',
    );
    expect(container.read(provider).snapshot, isNotNull);
    final pending = Completer<void>();
    when(() => repository.refresh(City.bishkek))
        .thenAnswer((_) => pending.future);
    final operation = controller.refresh();
    container.dispose();
    pending.completeError(StateError('Late error'));
    await expectLater(operation, completes);
    expect(stream.hasListener, isFalse);
    container = ProviderContainer();
  });
}
