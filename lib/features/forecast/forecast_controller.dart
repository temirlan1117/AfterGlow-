import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/city.dart';
import '../../data/models/forecast_evening.dart';
import '../../data/repositories/forecast_repository.dart';
import '../../di/forecast_providers.dart';

final selectedCityProvider = NotifierProvider<SelectedCity, City>(
  SelectedCity.new,
);

class SelectedCity extends Notifier<City> {
  @override
  City build() => City.bishkek;
  void select(City city) => state = city;
}

class ForecastState {
  const ForecastState({this.snapshot, this.isLoading = false, this.error});
  final ForecastSnapshot? snapshot;
  final bool isLoading;
  final String? error;
}

final forecastControllerProvider =
    NotifierProvider.family<ForecastController, ForecastState, City>(
      ForecastController.new,
    );

class ForecastController extends Notifier<ForecastState> {
  ForecastController(this.city);
  final City city;

  @override
  ForecastState build() {
    Future.microtask(refresh);
    return const ForecastState();
  }

  Future<void> refresh() async {
    if (!ref.mounted || state.isLoading) return;
    final previous = state.snapshot;
    state = ForecastState(snapshot: previous, isLoading: true);
    try {
      final snapshot = await ref.read(forecastRepositoryProvider).fetch(city);
      if (ref.mounted) state = ForecastState(snapshot: snapshot);
    } catch (error) {
      if (!ref.mounted) return;
      state = ForecastState(
        snapshot: previous,
        error: error is ForecastFailure
            ? error.message
            : 'Не удалось загрузить прогноз. Попробуйте ещё раз.',
      );
    }
  }
}
