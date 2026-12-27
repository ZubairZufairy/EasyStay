import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../widgets/offline_banner.dart';
import 'guest_home_screen.dart';
import 'listing_management_screen.dart';
import 'ops_calendar_screen.dart';

class HostDashboardScreen extends ConsumerWidget {
  const HostDashboardScreen({super.key});

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(hostBookingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Host Dashboard · Spaoh'),
        actions: [
          IconButton(
            tooltip: 'Operations calendar',
            icon: const Icon(Icons.event_note),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OpsCalendarScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Manage listings',
            icon: const Icon(Icons.cottage),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ListingManagementScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Guest view',
            icon: const Icon(Icons.visibility),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const GuestHomeScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: bookingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (bookings) {
                final pendingCount = bookings
                    .where((b) => b.status == BookingStatus.pending)
                    .length;
                final confirmedCount = bookings
                    .where((b) => b.status == BookingStatus.confirmed)
                    .length;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Pending'),
                                  Text(
                                    '$pendingCount',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Confirmed'),
                                  Text(
                                    '$confirmedCount',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Booking Requests',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (bookings.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No host bookings yet.'),
                      )
                    else
                      ...bookings.map(
                        (b) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              '${_formatDate(b.checkIn)} -> ${_formatDate(b.checkOut)} (${b.guestsCount} guests)',
                            ),
                            subtitle: Text(
                              '${b.status.label} · MYR ${b.totalMyr}',
                            ),
                            trailing: b.status == BookingStatus.pending
                                ? Wrap(
                                    spacing: 4,
                                    children: [
                                      IconButton(
                                        tooltip: 'Approve',
                                        icon: const Icon(Icons.check_circle),
                                        onPressed: () => ref
                                            .read(bookingControllerProvider
                                                .notifier)
                                            .setBookingStatus(
                                              bookingId: b.id,
                                              status: BookingStatus.confirmed,
                                            ),
                                      ),
                                      IconButton(
                                        tooltip: 'Reject',
                                        icon: const Icon(Icons.cancel),
                                        onPressed: () => ref
                                            .read(bookingControllerProvider
                                                .notifier)
                                            .setBookingStatus(
                                              bookingId: b.id,
                                              status: BookingStatus.rejected,
                                            ),
                                      ),
                                    ],
                                  )
                                : Chip(label: Text(b.status.label)),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}