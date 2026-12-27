import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  rejected;

  static BookingStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'completed':
        return BookingStatus.completed;
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'rejected':
        return BookingStatus.rejected;
      case 'pending':
      default:
        return BookingStatus.pending;
    }
  }

  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'Pending';
      case BookingStatus.confirmed:
        return 'Confirmed';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.rejected:
        return 'Rejected';
    }
  }
}

class Booking {
  final String id;
  final String unitId;
  final String hostId;
  final String guestId;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestsCount;
  final int totalMyr;
  final BookingStatus status;
  final String? packageId;
  final DateTime? createdAt;

  const Booking({
    required this.id,
    required this.unitId,
    required this.hostId,
    required this.guestId,
    required this.checkIn,
    required this.checkOut,
    required this.guestsCount,
    required this.totalMyr,
    required this.status,
    this.packageId,
    this.createdAt,
  });

  bool overlapsRange(DateTime start, DateTime end) {
    if (status == BookingStatus.cancelled || status == BookingStatus.rejected) {
      return false;
    }
    return checkIn.isBefore(end) && checkOut.isAfter(start);
  }

  factory Booking.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final checkInRaw = data['checkIn'];
    final checkOutRaw = data['checkOut'];
    final createdRaw = data['createdAt'];

    return Booking(
      id: doc.id,
      unitId: (data['unitId'] as String?) ?? '',
      hostId: (data['hostId'] as String?) ?? '',
      guestId: (data['guestId'] as String?) ?? '',
      checkIn: checkInRaw is Timestamp ? checkInRaw.toDate() : DateTime.now(),
      checkOut: checkOutRaw is Timestamp ? checkOutRaw.toDate() : DateTime.now(),
      guestsCount: (data['guestsCount'] as num?)?.toInt() ?? 1,
      totalMyr: (data['totalMyr'] as num?)?.toInt() ?? 0,
      status: BookingStatus.fromString(data['status'] as String?),
      packageId: data['packageId'] as String?,
      createdAt: createdRaw is Timestamp ? createdRaw.toDate() : null,
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'unitId': unitId,
      'hostId': hostId,
      'guestId': guestId,
      'checkIn': Timestamp.fromDate(checkIn),
      'checkOut': Timestamp.fromDate(checkOut),
      'guestsCount': guestsCount,
      'totalMyr': totalMyr,
      'status': BookingStatus.pending.label,
      if (packageId != null) 'packageId': packageId,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}