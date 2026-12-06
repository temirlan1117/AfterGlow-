import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database.dart';
import '../data/repositories/local_forecast_repository.dart';
import '../data/repositories/trips_repository.dart';

/// One lazy, file-backed connection for this ProviderScope. Tests can override
/// it with an in-memory database without calling platform plugins.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final localForecastRepositoryProvider = Provider<LocalForecastRepository>((
  ref,
) {
  return LocalForecastRepository(ref.watch(appDatabaseProvider));
});

final tripsRepositoryProvider = Provider<TripsRepository>((ref) {
  return TripsRepository(ref.watch(appDatabaseProvider));
});
