import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking.dart';

class BookingValidationException implements Exception {
  final String message;
  const BookingValidationException(this.message);

  @override
  String toString() => message;
}

class BookingRepository {
  final FirebaseFirestore _firestore;

  BookingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookingsRef =>
      _firestore.collection('bookings');

  Stream<List<Booking>> watchGuestBookings(String guestId) {
    return _bookingsRef
        .where('guestId', isEqualTo: guestId)
        .orderBy('checkIn', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Booking.fromDoc).toList(growable: false),
        );
  }

  Stream<List<Booking>> watchHostBookings(String hostId) {
    return _bookingsRef
        .where('hostId', isEqualTo: hostId)
        .orderBy('checkIn', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Booking.fromDoc).toList(growable: false),
        );
  }

  Stream<List<Booking>> watchUnitBookings(String unitId) {
    return _bookingsRef
        .where('unitId', isEqualTo: unitId)
        .orderBy('checkIn', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Booking.fromDoc).toList(growable: false),
        );
  }

  /// BR-01 overlap check & BR-05 input validation before creating a booking.
  Future<Booking> createBooking({
    required String unitId,
    required String hostId,
    required String guestId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestsCount,
    required int maxGuests,
    required int pricePerNightMyr,
    String? packageId,
    int packageTotalMyr = 0,
  }) async {
    final normalizedIn = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final normalizedOut = DateTime(checkOut.year, checkOut.month, checkOut.day);

    // BR-05: date & guest validation
    if (!normalizedOut.isAfter(normalizedIn)) {
      throw const BookingValidationException(
        'Check-out date must be after check-in date.',
      );
    }
    if (guestsCount < 1) {
      throw const BookingValidationException(
        'At least 1 guest is required.',
      );
    }
    if (guestsCount > maxGuests) {
      throw BookingValidationException(
        'Guest count exceeds unit capacity ($maxGuests max).',
      );
    }

    // BR-01: overlap check against active bookings for the same unit
    final existingSnap = await _bookingsRef
        .where('unitId', isEqualTo: unitId)
        .get();

    final hasOverlap = existingSnap.docs
        .map(Booking.fromDoc)
        .any((b) => b.overlapsRange(normalizedIn, normalizedOut));

    if (hasOverlap) {
      throw const BookingValidationException(
        'Selected dates overlap with an existing booking.',
      );
    }

    final nights = normalizedOut.difference(normalizedIn).inDays;
    final totalMyr = (nights * pricePerNightMyr) + packageTotalMyr;

    final draft = Booking(
      id: '',
      unitId: unitId,
      hostId: hostId,
      guestId: guestId,
      checkIn: normalizedIn,
      checkOut: normalizedOut,
      guestsCount: guestsCount,
      totalMyr: totalMyr,
      status: BookingStatus.pending,
      packageId: packageId,
    );

    final docRef = await _bookingsRef.add(draft.toCreateMap());
    final created = await docRef.get();
    return Booking.fromDoc(created);
  }

  /// Host/system status transition (enforced server-side via Firestore rules).
  Future<void> updateStatus({
    required String bookingId,
    required BookingStatus status,
  }) async {
    await _bookingsRef.doc(bookingId).update(<String, dynamic>{
      'status': status.label,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}