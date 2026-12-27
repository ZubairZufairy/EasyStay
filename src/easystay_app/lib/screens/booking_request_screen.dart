import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_package.dart';
import '../models/homestay_unit.dart';
import '../providers/booking_provider.dart';
import '../providers/listing_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/primary_button.dart';
import 'my_bookings_screen.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  final HomestayUnit unit;

  const BookingRequestScreen({super.key, required this.unit});

  @override
  ConsumerState<BookingRequestScreen> createState() =>
      _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  DateTime _checkIn = DateTime.now().add(const Duration(days: 1));
  DateTime _checkOut = DateTime.now().add(const Duration(days: 3));
  int _guestsCount = 2;
  ActivityPackage? _selectedPackage;

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      initialDateRange: DateTimeRange(start: _checkIn, end: _checkOut),
    );
    if (picked != null && mounted) {
      setState(() {
        _checkIn = picked.start;
        _checkOut = picked.end;
      });
    }
  }

  int get _nights {
    final start = DateTime(_checkIn.year, _checkIn.month, _checkIn.day);
    final end = DateTime(_checkOut.year, _checkOut.month, _checkOut.day);
    final diff = end.difference(start).inDays;
    return diff < 1 ? 1 : diff;
  }

  int get _packageTotalMyr {
    final pkg = _selectedPackage;
    if (pkg == null) return 0;
    return pkg.pricePerPersonMyr * _guestsCount;
  }

  int get _estimatedTotalMyr {
    return (_nights * widget.unit.pricePerNightMyr) + _packageTotalMyr;
  }

  Future<void> _submit() async {
    final created =
        await ref.read(bookingControllerProvider.notifier).submitBooking(
              unit: widget.unit,
              checkIn: _checkIn,
              checkOut: _checkOut,
              guestsCount: _guestsCount,
              packageId: _selectedPackage?.id,
              packageTotalMyr: _packageTotalMyr,
            );

    if (!mounted) return;

    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking request submitted (Pending).')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MyBookingsScreen()),
      );
      return;
    }

    final err = ref.read(bookingControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Booking failed: $err')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(unitPackagesProvider(widget.unit.id));
    final isSubmitting = ref.watch(bookingControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text('Book · ${widget.unit.name}')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${widget.unit.locationLabel} · MYR ${widget.unit.pricePerNightMyr}/night',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: isSubmitting ? null : _pickDateRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    'Dates: ${_formatDate(_checkIn)} -> ${_formatDate(_checkOut)} ($_nights nights)',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Guests (max ${widget.unit.maxGuests})',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Decrease guests',
                          onPressed: _guestsCount > 1 && !isSubmitting
                              ? () => setState(() => _guestsCount--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$_guestsCount'),
                        IconButton(
                          tooltip: 'Increase guests',
                          onPressed: _guestsCount < widget.unit.maxGuests &&
                                  !isSubmitting
                              ? () => setState(() => _guestsCount++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Activity Package (optional)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                packagesAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Packages unavailable.'),
                  data: (packages) {
                    return DropdownButtonFormField<ActivityPackage?>(
                      initialValue: _selectedPackage,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<ActivityPackage?>(
                          value: null,
                          child: Text('No add-on package'),
                        ),
                        ...packages.map(
                          (pkg) => DropdownMenuItem<ActivityPackage?>(
                            value: pkg,
                            child: Text(
                              '${pkg.title} (+MYR ${pkg.pricePerPersonMyr}/guest)',
                            ),
                          ),
                        ),
                      ],
                      onChanged: isSubmitting
                          ? null
                          : (val) => setState(() => _selectedPackage = val),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Estimated Total'),
                        Text(
                          'MYR $_estimatedTotalMyr',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Confirm Booking Request',
                  semanticsLabel: 'Confirm booking request for ${widget.unit.name}',
                  isLoading: isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}