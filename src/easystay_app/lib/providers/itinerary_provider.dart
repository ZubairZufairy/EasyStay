import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/itinerary.dart';
import '../services/itinerary_service.dart';
import 'listing_provider.dart';

final itineraryServiceProvider = Provider<ItineraryService>((ref) {
  return ItineraryService(localInfo: ref.watch(localInfoProvider));
});

class ItineraryController extends AsyncNotifier<Itinerary?> {
  @override
  Future<Itinerary?> build() async => null;

  Future<Itinerary?> generate(ItineraryPreferences prefs) async {
    state = const AsyncLoading();
    final service = ref.read(itineraryServiceProvider);

    try {
      final result = await service.generateItinerary(prefs);
      if (!ref.mounted) return null; //
      state = AsyncData(result);
      return result;
    } catch (error, stackTrace) {
      if (!ref.mounted) return null; //
      state = AsyncError(error, stackTrace);
      return null;
    }
  }

  void clear() {
    ref.read(itineraryServiceProvider).clearCache();
    state = const AsyncData(null);
  }
}

final itineraryControllerProvider =
    AsyncNotifierProvider<ItineraryController, Itinerary?>(
  ItineraryController.new,
);