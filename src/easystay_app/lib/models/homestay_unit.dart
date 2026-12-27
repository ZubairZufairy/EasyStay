import 'package:cloud_firestore/cloud_firestore.dart';

class HomestayUnit {
  final String id;
  final String hostId;
  final String name;
  final String locationLabel;
  final int pricePerNightMyr;
  final int maxGuests;
  final bool isActive;
  final double ratingAvg;
  final int reviewCount;
  final List<String> amenities;
  final DateTime? updatedAt;

  const HomestayUnit({
    required this.id,
    required this.hostId,
    required this.name,
    required this.locationLabel,
    required this.pricePerNightMyr,
    required this.maxGuests,
    required this.isActive,
    this.ratingAvg = 0,
    this.reviewCount = 0,
    this.amenities = const <String>[],
    this.updatedAt,
  });

  factory HomestayUnit.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawAmenities = data['amenities'];
    final ts = data['updatedAt'];

    return HomestayUnit(
      id: doc.id,
      hostId: (data['hostId'] as String?) ?? '',
      name: (data['name'] as String?) ?? 'Homestay Sri Damai',
      locationLabel: (data['locationLabel'] as String?) ?? 'Spaoh, Sarawak',
      pricePerNightMyr: (data['pricePerNightMyr'] as num?)?.toInt() ?? 0,
      maxGuests: (data['maxGuests'] as num?)?.toInt() ?? 1,
      isActive: (data['isActive'] as bool?) ?? true,
      ratingAvg: (data['ratingAvg'] as num?)?.toDouble() ?? 0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      amenities: rawAmenities is List
          ? rawAmenities.map((e) => e.toString()).toList(growable: false)
          : const <String>[],
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'hostId': hostId,
      'name': name.trim(),
      'locationLabel': locationLabel.trim(),
      'pricePerNightMyr': pricePerNightMyr,
      'maxGuests': maxGuests,
      'isActive': isActive,
      'ratingAvg': ratingAvg,
      'reviewCount': reviewCount,
      'amenities': amenities,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}