import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/homestay_unit.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/primary_button.dart';
import 'booking_request_screen.dart';
import 'itinerary_form_screen.dart';
import 'my_bookings_screen.dart';

class GuestHomeScreen extends ConsumerWidget {
  const GuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(activeUnitsProvider);
    final profileAsync = ref.watch(currentAppUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('EasyStay · Spaoh Units'),
        actions: [
          IconButton(
            tooltip: 'My bookings',
            icon: const Icon(Icons.calendar_month),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MyBookingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Plan itinerary',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ItineraryFormScreen(),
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
          profileAsync.maybeWhen(
            data: (user) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      user.displayName.isEmpty
                          ? 'Welcome, Guest'
                          : 'Welcome, ${user.displayName}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Chip(label: Text(user.role.name.toUpperCase())),
                ],
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          Expanded(
            child: unitsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load units: $err'),
                ),
              ),
              data: (units) {
                if (units.isEmpty) {
                  return const Center(
                    child: Text('No active homestay units available right now.'),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: units.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final HomestayUnit unit = units[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    unit.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Text(
                                  'MYR ${unit.pricePerNightMyr}/night',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${unit.locationLabel} · Up to ${unit.maxGuests} guests',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (unit.reviewCount > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Rating: ${unit.ratingAvg.toStringAsFixed(1)} (${unit.reviewCount} reviews)',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 12),
                            PrimaryButton(
                              label: 'Request Booking',
                              semanticsLabel: 'Request booking for ${unit.name}',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        BookingRequestScreen(unit: unit),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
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