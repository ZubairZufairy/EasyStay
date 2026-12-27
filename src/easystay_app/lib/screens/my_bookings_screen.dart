import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../providers/booking_provider.dart';
import '../providers/review_provider.dart';
import '../widgets/offline_banner.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _openReviewDialog(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) async {
    int rating = 5;
    final commentCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Leave a Review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: rating,
                decoration: const InputDecoration(labelText: 'Rating (1-5)'),
                items: [1, 2, 3, 4, 5]
                    .map(
                      (r) => DropdownMenuItem<int>(
                        value: r,
                        child: Text('$r stars'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => rating = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comment',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true || !context.mounted) {
      commentCtrl.dispose();
      return;
    }

    final created =
        await ref.read(reviewControllerProvider.notifier).submitReview(
              booking: booking,
              rating: rating,
              comment: commentCtrl.text,
            );
    commentCtrl.dispose();

    if (!context.mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted.')),
      );
    } else {
      final err = ref.read(reviewControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Review failed: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(guestBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: bookingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (bookings) {
                if (bookings.isEmpty) {
                  return const Center(child: Text('No bookings yet.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final booking = bookings[index];
                    final reviewedAsync =
                        ref.watch(bookingReviewedProvider(booking.id));
                    final alreadyReviewed = reviewedAsync.asData?.value ?? false;
                    final canReview = booking.status == BookingStatus.completed &&
                        !alreadyReviewed;

                    return Card(
                      child: ListTile(
                        title: Text(
                          '${_formatDate(booking.checkIn)} -> ${_formatDate(booking.checkOut)}',
                        ),
                        subtitle: Text(
                          '${booking.status.label} · ${booking.guestsCount} guests · MYR ${booking.totalMyr}',
                        ),
                        trailing: canReview
                            ? TextButton(
                                onPressed: () =>
                                    _openReviewDialog(context, ref, booking),
                                child: const Text('Review'),
                              )
                            : Chip(
                                label: Text(
                                  alreadyReviewed
                                      ? 'Reviewed'
                                      : booking.status.label,
                                ),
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