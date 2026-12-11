import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/photo_trip.dart';
import '../../di/database_providers.dart';
import '../../di/reminder_providers.dart';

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
    .family<CancelTripController, AsyncValue<String?>, int>(
      CancelTripController.new,
    );

class CancelTripController extends Notifier<AsyncValue<String?>> {
  CancelTripController(this.id);
  final int id;
  @override
  AsyncValue<String?> build() => const AsyncData(null);

  Future<bool> cancel() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final repository = ref.read(tripsRepositoryProvider);
    final coordinator = ref.read(tripReminderCoordinatorProvider);
    try {
      // Already deleted is an idempotent success.
      await repository.delete(id);
      String? warning;
      try {
        await coordinator.cancel(id);
      } catch (_) {
        warning = 'Выезд отменён. Не удалось убрать его уведомление. В настройках нажмите «Повторить синхронизацию».';
      }
      if (ref.mounted) state = AsyncData(warning);
      return true;
    } catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
      return false;
    }
  }
}
