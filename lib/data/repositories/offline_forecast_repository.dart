import '../models/city.dart';
import '../models/forecast_evening.dart';
import 'forecast_repository.dart';
import 'local_forecast_repository.dart';

/// Screens observe SQLite; a network refresh only writes to SQLite.
class OfflineForecastRepository {
  OfflineForecastRepository({required this.remote, required this.local});
  final ForecastRepository remote;
  final LocalForecastRepository local;

  Stream<ForecastSnapshot?> watchCity(City city) => local.watchCity(city).map((
    rows,
  ) {
    if (rows.isEmpty) return null;
    // Be conservative if the database contains rows written at different times.
    final fetchedAt = rows
        .map((row) => row.fetchedAtUtc)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    return ForecastSnapshot(
      evenings: rows.map((row) => row.evening).toList(growable: false),
      fetchedAtUtc: fetchedAt,
    );
  });

  Future<void> refresh(City city) async {
    final snapshot = await remote.fetch(city);
    try {
      await local.replaceCity(city, snapshot);
    } catch (_) {
      throw const ForecastFailure(
        'Не удалось сохранить прогноз. Попробуйте ещё раз.',
      );
    }
  }
}
