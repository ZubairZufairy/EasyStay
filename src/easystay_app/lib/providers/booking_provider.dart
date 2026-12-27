import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../models/homestay_unit.dart';
import '../services/booking_repository.dart';
import 'auth_provider.dart';
import 'listing_provider.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(firestore: ref.watch(firestoreProvider));
});

final guestBookingsProvider = StreamProvider<List<Booking>>((ref) async* {
  final profile = await ref.watch(currentAppUserProvider.future);
  final repo = ref.watch(bookingRepositoryProvider);
  yield* repo.watchGuestBookings(profile.uid);
});

final hostBookingsProvider = StreamProvider<List<Booking>>((ref) async* {
  final profile = await ref.watch(currentAppUserProvider.future);
  final repo = ref.watch(bookingRepositoryProvider);
  yield* repo.watchHostBookings(profile.uid);
});

final unitBookingsProvider =
    StreamProvider.family<List<Booking>, String>((ref, unitId) {
  return ref.watch(bookingRepositoryProvider).watchUnitBookings(unitId);
});

class BookingController extends AsyncNotifier<Booking?> {
  @override
  Future<Booking?> build() async => null;

  Future<Booking?> submitBooking({
    required HomestayUnit unit,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestsCount,
    String? packageId,
    int packageTotalMyr = 0,
  }) async {
    state = const AsyncLoading();
    final profile = await ref.read(currentAppUserProvider.future);
    final repo = ref.read(bookingRepositoryProvider);

    try {
      final created = await repo.createBooking(
        unitId: unit.id,
        hostId: unit.hostId,
        guestId: profile.uid,
        checkIn: checkIn,
        checkOut: checkOut,
        guestsCount: guestsCount,
        maxGuests: unit.maxGuests,
        pricePerNightMyr: unit.pricePerNightMyr,
        packageId: packageId,
        packageTotalMyr: packageTotalMyr,
      );
      if (!ref.mounted) return null; //
      state = AsyncData(created);
      return created;
    } catch (error, stackTrace) {
      if (!ref.mounted) return null; //
      state = AsyncError(error, stackTrace);
      return null;
    }
  }

  Future<void> setBookingStatus({
    required String bookingId,
    required BookingStatus status,
  }) async {
    state = const AsyncLoading();
    final repo = ref.read(bookingRepositoryProvider);
    state = await AsyncValue.guard(
      () => repo.updateStatus(bookingId: bookingId, status: status),
    ).then((value) => value.hasError ? AsyncError(value.error!, value.stackTrace!) : state);
  }
}

final bookingControllerProvider =
    AsyncNotifierProvider<BookingController, Booking?>(BookingController.new);