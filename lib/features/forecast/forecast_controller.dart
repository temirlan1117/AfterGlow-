import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import '../../data/repositories/forecast_repository.dart';
import '../../di/forecast_providers.dart';
import '../../di/settings_providers.dart';

final selectedCityProvider = NotifierProvider<SelectedCity, City>(
  SelectedCity.new,
);

class SelectedCity extends Notifier<City> {
  @override
  City build() => ref.watch(settingsRepositoryProvider).readCity();

  Future<bool> select(City city) async {
    state = city;
    try {
      return await ref.read(settingsRepositoryProvider).saveCity(city);
    } catch (_) {
      // A storage failure must not prevent viewing another city's forecast.
      return false;
    }
  }
}

class ForecastState {
  const ForecastState({
    this.snapshot,
    this.isReading = false,
    this.isRefreshing = false,
    this.error,
  });
  final ForecastSnapshot? snapshot;
  final bool isReading;
  final bool isRefreshing;
  bool get isLoading => isReading || isRefreshing;
  final String? error;
}

final forecastControllerProvider =
    NotifierProvider.family<ForecastController, ForecastState, City>(
      ForecastController.new,
    );

class ForecastController extends Notifier<ForecastState> {
  ForecastController(this.city);
  final City city;
  static const staleAfter = Duration(minutes: 30);
  static const resumeRetryDelay = Duration(minutes: 1);
  DateTime? _lastAttempt;
  bool _resumePending = false;

  @override
  ForecastState build() {
    final repository = ref.read(offlineForecastRepositoryProvider);
    final now = ref.read(clockProvider);
    StreamSubscription<ForecastSnapshot?>? subscription;
    var firstRead = true;
    Future.microtask(() {
      if (!ref.mounted) return;
      subscription = repository
          .watchCity(city)
          .listen(
            (snapshot) {
              if (!ref.mounted) return;
              final initial = firstRead;
              firstRead = false;
              state = ForecastState(
                snapshot: snapshot == null
                    ? null
                    : ForecastSnapshot(
                        evenings: snapshot.evenings
                            .where(
                              (evening) => evening.sunsetAtUtc.isAfter(now()),
                            )
                            .toList(),
                        fetchedAtUtc: snapshot.fetchedAtUtc,
                      ),
                isRefreshing: state.isRefreshing,
                error: state.error,
              );
              // Cached startup works offline. A real return from the background
              // checks staleness after the initial database read completes.
              if (initial && snapshot == null) unawaited(refresh());
              if (_resumePending) {
                _resumePending = false;
                unawaited(onResume());
              }
            },
            onError: (Object error, StackTrace stack) {
              if (!ref.mounted) return;
              firstRead = false;
              state = ForecastState(
                snapshot: state.snapshot,
                isRefreshing: state.isRefreshing,
                error: 'Не удалось прочитать сохранённый прогноз. Попробуйте ещё раз.',
              );
            },
          );
    });
    ref.onDispose(() => unawaited(subscription?.cancel()));
    return const ForecastState(isReading: true);
  }

  Future<void> onResume() async {
    if (!ref.mounted) return;
    if (state.isReading) {
      _resumePending = true;
      return;
    }
    final now = ref.read(clockProvider)().toUtc();
    final snapshot = state.snapshot;
    if (snapshot != null) {
      state = ForecastState(
        snapshot: ForecastSnapshot(
          evenings: snapshot.evenings
              .where((evening) => evening.sunsetAtUtc.isAfter(now))
              .toList(),
          fetchedAtUtc: snapshot.fetchedAtUtc,
        ),
        isRefreshing: state.isRefreshing,
        error: state.error,
      );
    }
    if (state.isLoading) return;
    final age = snapshot == null ? null : now.difference(snapshot.fetchedAtUtc);
    if (age != null && !age.isNegative && age < staleAfter) return;
    final sinceAttempt = _lastAttempt == null
        ? null
        : now.difference(_lastAttempt!);
    if (sinceAttempt != null &&
        !sinceAttempt.isNegative &&
        sinceAttempt < resumeRetryDelay) {
      return;
    }
    await refresh();
  }

  Future<void> refresh() async {
    if (!ref.mounted || state.isLoading) return;
    _lastAttempt = ref.read(clockProvider)().toUtc();
    state = ForecastState(snapshot: state.snapshot, isRefreshing: true);
    try {
      await ref.read(offlineForecastRepositoryProvider).refresh(city);
      if (ref.mounted) state = ForecastState(snapshot: state.snapshot);
    } catch (error) {
      if (!ref.mounted) return;
      state = ForecastState(
        snapshot: state.snapshot,
        error: error is ForecastFailure
            ? error.message
            : 'Не удалось загрузить прогноз. Попробуйте ещё раз.',
      );
    }
  }
}
