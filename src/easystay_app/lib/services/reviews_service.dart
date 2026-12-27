import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking.dart';
import '../models/review.dart';

class ReviewValidationException implements Exception {
  final String message;
  const ReviewValidationException(this.message);

  @override
  String toString() => message;
}

class ReviewsService {
  final FirebaseFirestore _firestore;

  ReviewsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reviewsRef =>
      _firestore.collection('reviews');

  Stream<List<Review>> watchUnitReviews(String unitId) {
    return _reviewsRef
        .where('unitId', isEqualTo: unitId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Review.fromDoc).toList(growable: false),
        );
  }

  Future<bool> hasReviewForBooking(String bookingId) async {
    final doc = await _reviewsRef.doc(bookingId).get();
    return doc.exists;
  }

  /// BR-03: allows exactly one review per completed stay, keyed by `booking.id`.
  Future<Review> submitReview({
    required Booking booking,
    required String guestId,
    required int rating,
    required String comment,
  }) async {
    if (booking.guestId != guestId) {
      throw const ReviewValidationException(
        'Only the guest who stayed can review this booking.',
      );
    }
    if (booking.status != BookingStatus.completed) {
      throw const ReviewValidationException(
        'Reviews can only be submitted after a stay is Completed.',
      );
    }
    if (rating < 1 || rating > 5) {
      throw const ReviewValidationException(
        'Rating must be between 1 and 5 stars.',
      );
    }
    final trimmedComment = comment.trim();
    if (trimmedComment.isEmpty) {
      throw const ReviewValidationException(
        'Please include a brief comment with your review.',
      );
    }

    final reviewRef = _reviewsRef.doc(booking.id);
    final existing = await reviewRef.get();
    if (existing.exists) {
      throw const ReviewValidationException(
        'A review has already been submitted for this stay.',
      );
    }

    final review = Review(
      id: booking.id,
      bookingId: booking.id,
      unitId: booking.unitId,
      guestId: guestId,
      rating: rating,
      comment: trimmedComment,
    );

    await reviewRef.set(review.toMap());
    final saved = await reviewRef.get();
    return Review.fromDoc(saved);
  }
}