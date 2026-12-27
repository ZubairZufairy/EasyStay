import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityPackage {
  final String id;
  final String unitId;
  final String title;
  final String summary;
  final int pricePerPersonMyr;
  final int durationHours;
  final bool isAvailable;

  const ActivityPackage({
    required this.id,
    required this.unitId,
    required this.title,
    required this.summary,
    required this.pricePerPersonMyr,
    required this.durationHours,
    this.isAvailable = true,
  });

  factory ActivityPackage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ActivityPackage(
      id: doc.id,
      unitId: (data['unitId'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      summary: (data['summary'] as String?) ?? '',
      pricePerPersonMyr: (data['pricePerPersonMyr'] as num?)?.toInt() ?? 0,
      durationHours: (data['durationHours'] as num?)?.toInt() ?? 2,
      isAvailable: (data['isAvailable'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'unitId': unitId,
      'title': title.trim(),
      'summary': summary.trim(),
      'pricePerPersonMyr': pricePerPersonMyr,
      'durationHours': durationHours,
      'isAvailable': isAvailable,
    };
  }
}