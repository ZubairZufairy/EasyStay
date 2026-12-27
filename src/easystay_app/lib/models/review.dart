import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String bookingId;
  final String unitId;
  final String guestId;
  final int rating; // 1..5
  final String comment;
  final DateTime? createdAt;

  const Review({
    required this.id,
    required this.bookingId,
    required this.unitId,
    required this.guestId,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final createdRaw = data['createdAt'];

    return Review(
      id: doc.id,
      bookingId: (data['bookingId'] as String?) ?? '',
      unitId: (data['unitId'] as String?) ?? '',
      guestId: (data['guestId'] as String?) ?? '',
      rating: ((data['rating'] as num?)?.toInt() ?? 5).clamp(1, 5),
      comment: (data['comment'] as String?) ?? '',
      createdAt: createdRaw is Timestamp ? createdRaw.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'bookingId': bookingId,
      'unitId': unitId,
      'guestId': guestId,
      'rating': rating.clamp(1, 5),
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}