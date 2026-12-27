import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/itinerary.dart';
import '../providers/itinerary_provider.dart';
import '../providers/listing_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/primary_button.dart';
import 'itinerary_view_screen.dart';

class ItineraryFormScreen extends ConsumerStatefulWidget {
  const ItineraryFormScreen({super.key});

  @override
  ConsumerState<ItineraryFormScreen> createState() =>
      _ItineraryFormScreenState();
}

class _ItineraryFormScreenState extends ConsumerState<ItineraryFormScreen> {
  int _days = 3;
  String _pace = 'balanced';
  bool _familyFriendly = true;
  final Set<String> _interests = <String>{'Local food', 'Nature'};

  static const List<String> _allInterests = <String>[
    'Local food',
    'Nature',
    'Culture',
    'Photography',
  ];

  Future<void> _generate() async {
    final prefs = ItineraryPreferences(
      days: _days,
      pace: _pace,
      interests: _interests.toList(growable: false),
      familyFriendly: _familyFriendly,
    );

    final itinerary =
        await ref.read(itineraryControllerProvider.notifier).generate(prefs);
    if (!mounted) return;

    if (itinerary != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ItineraryViewScreen(itinerary: itinerary),
        ),
      );
      return;
    }

    final err = ref.read(itineraryControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Itinerary generation failed: $err')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(itineraryControllerProvider).isLoading;
    final localInfo = ref.watch(localInfoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Spaoh Itinerary Planner')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${localInfo.town}, ${localInfo.district}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                Text('Trip duration: $_days days'),
                Slider(
                  value: _days.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 6,
                  label: '$_days days',
                  onChanged: isLoading
                      ? null
                      : (v) => setState(() => _days = v.round()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _pace,
                  decoration: const InputDecoration(
                    labelText: 'Pace',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'relaxed', child: Text('Relaxed')),
                    DropdownMenuItem(value: 'balanced', child: Text('Balanced')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                  ],
                  onChanged: isLoading
                      ? null
                      : (val) {
                          if (val != null) setState(() => _pace = val);
                        },
                ),
                const SizedBox(height: 16),
                Text('Interests', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allInterests.map((item) {
                    final selected = _interests.contains(item);
                    return FilterChip(
                      label: Text(item),
                      selected: selected,
                      onSelected: isLoading
                          ? null
                          : (checked) {
                              setState(() {
                                if (checked) {
                                  _interests.add(item);
                                } else {
                                  _interests.remove(item);
                                }
                              });
                            },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Family-friendly pacing'),
                  value: _familyFriendly,
                  onChanged: isLoading
                      ? null
                      : (val) => setState(() => _familyFriendly = val),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Generate Itinerary',
                  semanticsLabel: 'Generate Spaoh itinerary',
                  isLoading: isLoading,
                  onPressed: _generate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}