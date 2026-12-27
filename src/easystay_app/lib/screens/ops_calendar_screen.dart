import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../providers/booking_provider.dart';
import '../widgets/offline_banner.dart';

class OpsCalendarScreen extends ConsumerWidget {
  const OpsCalendarScreen({super.key});

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(hostBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Operations Calendar')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: bookingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (bookings) {
                final active = bookings
                    .where(
                      (b) =>
                          b.status == BookingStatus.confirmed ||
                          b.status == BookingStatus.pending,
                    )
                    .toList(growable: false);

                if (active.isEmpty) {
                  return const Center(
                    child: Text('No upcoming check-ins or active stays.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: active.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final b = active[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_available),
                        title: Text(
                          'Check-in ${_formatDate(b.checkIn)} -> Out ${_formatDate(b.checkOut)}',
                        ),
                        subtitle: Text(
                          'Guests: ${b.guestsCount} · MYR ${b.totalMyr}',
                        ),
                        trailing: b.status == BookingStatus.confirmed
                            ? TextButton(
                                onPressed: () => ref
                                    .read(bookingControllerProvider.notifier)
                                    .setBookingStatus(
                                      bookingId: b.id,
                                      status: BookingStatus.completed,
                                    ),
                                child: const Text('Complete'),
                              )
                            : Chip(label: Text(b.status.label)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}