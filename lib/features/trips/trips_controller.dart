import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/photo_trip.dart';
import '../../di/database_providers.dart';

final tripsProvider = StreamProvider.autoDispose<List<PhotoTrip>>((ref) {
  return ref.watch(tripsRepositoryProvider).watchAll();
}, retry: (retryCount, error) => null);

final tripDetailsProvider = StreamProvider.autoDispose.family<PhotoTrip?, int>((
  ref,
  id,
) {
  return ref.watch(tripsRepositoryProvider).watchById(id);
}, retry: (retryCount, error) => null);

final cancelTripProvider = NotifierProvider.autoDispose
    .family<CancelTripController, AsyncValue<void>, int>(
      CancelTripController.new,
    );

class CancelTripController extends Notifier<AsyncValue<void>> {
  CancelTripController(this.id);
  final int id;
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> cancel() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      // Already deleted is an idempotent success.
      await ref.read(tripsRepositoryProvider).delete(id);
      if (ref.mounted) state = const AsyncData(null);
      return true;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
      return false;
    }
  }
}
