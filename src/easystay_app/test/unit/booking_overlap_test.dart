import 'package:flutter_test/flutter_test.dart';
import 'package:easystay_app/services/booking_repository.dart';

class BookingInterval {
  final String id;
  final String unitId;
  final DateTime checkIn;
  final DateTime checkOut;
  final String status; // e.g., pending, confirmed, completed, cancelled

  const BookingInterval({
    required this.id,
    required this.unitId,
    required this.checkIn,
    required this.checkOut,
    required this.status,
  });
}

class BookingOverlapValidator {
  static const Set<String> blockingStatuses = {'pending', 'confirmed'};

  static void validateRange(DateTime checkIn, DateTime checkOut) {
    if (!checkOut.isAfter(checkIn)) {
      throw const BookingValidationException(
        'Check-out must be after check-in.',
      );
    }
  }

  static bool overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    validateRange(aStart, aEnd);
    validateRange(bStart, bEnd);
    return aStart.isBefore(bEnd) && aEnd.isAfter(bStart);
  }

  static void assertNoOverlap({
    required String unitId,
    required DateTime checkIn,
    required DateTime checkOut,
    required List<BookingInterval> existingBookings,
    String? ignoreBookingId,
  }) {
    validateRange(checkIn, checkOut);

    for (final booking in existingBookings) {
      if (booking.unitId != unitId) continue;
      if (ignoreBookingId != null && booking.id == ignoreBookingId) continue;
      if (!blockingStatuses.contains(booking.status.toLowerCase())) continue;

      if (overlaps(checkIn, checkOut, booking.checkIn, booking.checkOut)) {
        throw BookingValidationException(
          'Requested dates overlap existing booking ${booking.id}.',
        );
      }
    }
  }
}

Matcher throwsBookingValidation([String? messageSubstring]) {
  final matcher = isA<BookingValidationException>().having(
    (e) => e.message,
    'message',
    messageSubstring == null ? isNotEmpty : contains(messageSubstring),
  );
  return throwsA(matcher);
}

void main() {
  group('BR-01 Booking overlap validation', () {
    final existingConfirmed = BookingInterval(
      id: 'bk-1',
      unitId: 'spaoh-unit-1',
      checkIn: DateTime.utc(2026, 12, 10),
      checkOut: DateTime.utc(2026, 12, 14),
      status: 'confirmed',
    );

    test('rejects identical date range', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 10),
          checkOut: DateTime.utc(2026, 12, 14),
          existingBookings: [existingConfirmed],
        ),
        throwsBookingValidation('bk-1'),
      );
    });

    test('rejects partial overlap at start of existing stay', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 8),
          checkOut: DateTime.utc(2026, 12, 11),
          existingBookings: [existingConfirmed],
        ),
        throwsBookingValidation('overlap'),
      );
    });

    test('rejects partial overlap at end of existing stay', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 13),
          checkOut: DateTime.utc(2026, 12, 16),
          existingBookings: [existingConfirmed],
        ),
        throwsBookingValidation('overlap'),
      );
    });

    test('rejects new stay completely inside existing stay', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 11),
          checkOut: DateTime.utc(2026, 12, 13),
          existingBookings: [existingConfirmed],
        ),
        throwsBookingValidation(),
      );
    });

    test('rejects new stay completely enclosing existing stay', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 9),
          checkOut: DateTime.utc(2026, 12, 15),
          existingBookings: [existingConfirmed],
        ),
        throwsBookingValidation(),
      );
    });

    test('allows back-to-back checkout on check-in day (turnover)', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 14),
          checkOut: DateTime.utc(2026, 12, 17),
          existingBookings: [existingConfirmed],
        ),
        returnsNormally,
      );
    });

    test('allows booking ending on existing check-in day', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 7),
          checkOut: DateTime.utc(2026, 12, 10),
          existingBookings: [existingConfirmed],
        ),
        returnsNormally,
      );
    });

    test('blocks overlap against pending booking', () {
      final pending = BookingInterval(
        id: 'bk-pending',
        unitId: 'spaoh-unit-1',
        checkIn: DateTime.utc(2026, 12, 20),
        checkOut: DateTime.utc(2026, 12, 22),
        status: 'pending',
      );

      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 21),
          checkOut: DateTime.utc(2026, 12, 24),
          existingBookings: [pending],
        ),
        throwsBookingValidation('bk-pending'),
      );
    });

    test('ignores cancelled and completed bookings', () {
      final cancelled = BookingInterval(
        id: 'bk-cancel',
        unitId: 'spaoh-unit-1',
        checkIn: DateTime.utc(2026, 12, 10),
        checkOut: DateTime.utc(2026, 12, 14),
        status: 'cancelled',
      );
      final completed = BookingInterval(
        id: 'bk-done',
        unitId: 'spaoh-unit-1',
        checkIn: DateTime.utc(2026, 12, 15),
        checkOut: DateTime.utc(2026, 12, 18),
        status: 'completed',
      );

      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 10),
          checkOut: DateTime.utc(2026, 12, 18),
          existingBookings: [cancelled, completed],
        ),
        returnsNormally,
      );
    });

    test('allows same dates on a different unit', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-2',
          checkIn: DateTime.utc(2026, 12, 10),
          checkOut: DateTime.utc(2026, 12, 14),
          existingBookings: [existingConfirmed],
        ),
        returnsNormally,
      );
    });

    test('ignores self when rescheduling an existing booking', () {
      expect(
        () => BookingOverlapValidator.assertNoOverlap(
          unitId: 'spaoh-unit-1',
          checkIn: DateTime.utc(2026, 12, 11),
          checkOut: DateTime.utc(2026, 12, 15),
          existingBookings: [existingConfirmed],
          ignoreBookingId: 'bk-1',
        ),
        returnsNormally,
      );
    });

    test('rejects check-out equal to or before check-in', () {
      expect(
        () => BookingOverlapValidator.validateRange(
          DateTime.utc(2026, 12, 10),
          DateTime.utc(2026, 12, 10),
        ),
        throwsBookingValidation('after check-in'),
      );

      expect(
        () => BookingOverlapValidator.validateRange(
          DateTime.utc(2026, 12, 12),
          DateTime.utc(2026, 12, 10),
        ),
        throwsBookingValidation('after check-in'),
      );
    });
  });
}