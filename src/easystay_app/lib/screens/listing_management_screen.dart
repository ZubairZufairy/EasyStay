import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/homestay_unit.dart';
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/primary_button.dart';

class ListingManagementScreen extends ConsumerStatefulWidget {
  const ListingManagementScreen({super.key});

  @override
  ConsumerState<ListingManagementScreen> createState() =>
      _ListingManagementScreenState();
}

class _ListingManagementScreenState
    extends ConsumerState<ListingManagementScreen> {
  final _nameCtrl = TextEditingController(text: 'Homestay Sri Damai');
  final _locationCtrl = TextEditingController(text: 'Spaoh, Sarawak');
  final _priceCtrl = TextEditingController(text: '160');
  final _guestsCtrl = TextEditingController(text: '6');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _priceCtrl.dispose();
    _guestsCtrl.dispose();
    super.dispose();
  }

  Future<void> _addUnit() async {
    final profile = await ref.read(currentAppUserProvider.future);
    final price = int.tryParse(_priceCtrl.text.trim()) ?? 160;
    final guests = int.tryParse(_guestsCtrl.text.trim()) ?? 6;

    final unit = HomestayUnit(
      id: '',
      hostId: profile.uid,
      name: _nameCtrl.text.trim().isEmpty
          ? 'Homestay Sri Damai'
          : _nameCtrl.text.trim(),
      locationLabel: _locationCtrl.text.trim().isEmpty
          ? 'Spaoh, Sarawak'
          : _locationCtrl.text.trim(),
      pricePerNightMyr: price < 1 ? 1 : price,
      maxGuests: guests < 1 ? 1 : guests,
      isActive: true,
    );

    await ref.read(listingControllerProvider.notifier).saveUnit(unit);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Homestay unit saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unitsAsync = ref.watch(hostUnitsProvider);
    final isSaving = ref.watch(listingControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Homestay Listings')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Add New Unit',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Unit name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _locationCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Location',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _priceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'MYR / night',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _guestsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Max guests',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: 'Save Unit',
                          semanticsLabel: 'Save homestay unit',
                          isLoading: isSaving,
                          onPressed: _addUnit,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your Units',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                unitsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Text('Error: $err'),
                  data: (units) {
                    if (units.isEmpty) {
                      return const Text('No units created yet.');
                    }
                    return Column(
                      children: units
                          .map(
                            (u) => Card(
                              child: SwitchListTile(
                                title: Text(u.name),
                                subtitle: Text(
                                  '${u.locationLabel} · MYR ${u.pricePerNightMyr}/night · ${u.maxGuests} guests',
                                ),
                                value: u.isActive,
                                onChanged: (active) {
                                  final updated = HomestayUnit(
                                    id: u.id,
                                    hostId: u.hostId,
                                    name: u.name,
                                    locationLabel: u.locationLabel,
                                    pricePerNightMyr: u.pricePerNightMyr,
                                    maxGuests: u.maxGuests,
                                    isActive: active,
                                    ratingAvg: u.ratingAvg,
                                    reviewCount: u.reviewCount,
                                    amenities: u.amenities,
                                  );
                                  ref
                                      .read(listingControllerProvider.notifier)
                                      .saveUnit(updated);
                                },
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}