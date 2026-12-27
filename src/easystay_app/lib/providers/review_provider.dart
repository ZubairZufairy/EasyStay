import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../models/review.dart';
import '../services/reviews_service.dart';
import 'auth_provider.dart';
import 'listing_provider.dart';

final reviewsServiceProvider = Provider<ReviewsService>((ref) {
  return ReviewsService(firestore: ref.watch(firestoreProvider));
});

final unitReviewsProvider =
    StreamProvider.family<List<Review>, String>((ref, unitId) {
  return ref.watch(reviewsServiceProvider).watchUnitReviews(unitId);
});

final bookingReviewedProvider =
    FutureProvider.family<bool, String>((ref, bookingId) {
  return ref.watch(reviewsServiceProvider).hasReviewForBooking(bookingId);
});

class ReviewController extends AsyncNotifier<Review?> {
  @override
  Future<Review?> build() async => null;

  Future<Review?> submitReview({
    required Booking booking,
    required int rating,
    required String comment,
  }) async {
    state = const AsyncLoading();
    final profile = await ref.read(currentAppUserProvider.future);
    final service = ref.read(reviewsServiceProvider);

    try {
      final created = await service.submitReview(
        booking: booking,
        guestId: profile.uid,
        rating: rating,
        comment: comment,
      );
      if (!ref.mounted) return null; //
      ref.invalidate(bookingReviewedProvider(booking.id));
      state = AsyncData(created);
      return created;
    } catch (error, stackTrace) {
      if (!ref.mounted) return null; //
      state = AsyncError(error, stackTrace);
      return null;
    }
  }
}

final reviewControllerProvider =
    AsyncNotifierProvider<ReviewController, Review?>(ReviewController.new);