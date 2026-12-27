import 'package:flutter/material.dart';

import '../models/itinerary.dart';
import '../widgets/offline_banner.dart';

class ItineraryViewScreen extends StatelessWidget {
  final Itinerary itinerary;

  const ItineraryViewScreen({super.key, required this.itinerary});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${itinerary.destination} Itinerary')),
      body: Column(
        children: [
          const OfflineBanner(),
          if (itinerary.fromFallback)
            MaterialBanner(
              content: const Text(
                'Showing approved Spaoh fallback itinerary (offline or proxy timeout).',
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
                  child: const Text('OK'),
                ),
              ],
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: itinerary.days.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final ItineraryDay day = itinerary.days[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Day ${day.dayNumber}: ${day.title}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ...day.activities.map(
                          (activity) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• '),
                                Expanded(child: Text(activity)),
                              ],
                            ),
                          ),
                        ),
                        if (day.notes.isNotEmpty) ...[
                          const Divider(),
                          Text(
                            day.notes,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}