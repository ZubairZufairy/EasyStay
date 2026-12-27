import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';

import '../models/itinerary.dart';
import '../models/local_info.dart';

class ItineraryService {
  final FirebaseFunctions _functions;
  final Duration timeout;
  final Map<String, Itinerary> _cache = <String, Itinerary>{};
  final LocalInfo _localInfo;

  ItineraryService({
    FirebaseFunctions? functions,
    this.timeout = const Duration(seconds: 15),
    LocalInfo localInfo = const LocalInfo(),
  })  : _functions = functions ?? FirebaseFunctions.instance,
        _localInfo = localInfo;

  String _cacheKey(ItineraryPreferences prefs) {
    final sortedInterests = List<String>.from(prefs.interests)..sort();
    return '${prefs.days}|${prefs.pace}|${prefs.familyFriendly}|${sortedInterests.join(",")}';
  }

  /// PII-stripped payload sent to the Cloud Functions proxy with 15s timeout
  /// and deterministic Spaoh fallback on error/timeout.
  Future<Itinerary> generateItinerary(ItineraryPreferences prefs) async {
    final key = _cacheKey(prefs);
    final cached = _cache[key];
    if (cached != null) {
      return cached;
    }

    // Explicitly strip any PII: only non-identifying trip preferences are sent.
    final sanitizedPayload = prefs.toProxyPayload();

    try {
      final callable = _functions.httpsCallable('generateItinerary');
      final response = await callable.call(sanitizedPayload).timeout(timeout);

      final data = response.data;
      if (data is Map) {
        final mapped = Map<String, dynamic>.from(data);
        final itinerary = Itinerary.fromMap(
          DateTime.now().millisecondsSinceEpoch.toString(),
          mapped,
        );
        if (itinerary.days.isNotEmpty) {
          _cache[key] = itinerary;
          return itinerary;
        }
      }
    } catch (_) {
      // Timeout, offline, or proxy error falls back to client-approved Spaoh plan.
    }

    final fallback = _buildFallbackItinerary(prefs);
    _cache[key] = fallback;
    return fallback;
  }

  void clearCache() => _cache.clear();

  Itinerary _buildFallbackItinerary(ItineraryPreferences prefs) {
    final count = prefs.days.clamp(1, 7);
    final days = List<ItineraryDay>.generate(count, (index) {
      final dayNumber = index + 1;
      if (dayNumber == 1) {
        return ItineraryDay(
          dayNumber: dayNumber,
          title: 'Arrival & Homestay Sri Damai',
          activities: <String>[
            'Check in at ${_localInfo.approvedSpots.first}',
            'Brief orientation with your host and village walk',
            'Local dinner in ${_localInfo.town}',
          ],
          notes: _localInfo.culturalNotes.first,
        );
      }
      return ItineraryDay(
        dayNumber: dayNumber,
        title: 'Spaoh Local Discovery (Day $dayNumber)',
        activities: <String>[
          'Morning visit to ${_localInfo.approvedSpots[1]}',
          'Afternoon scenic stop at ${_localInfo.approvedSpots.last}',
          if (prefs.familyFriendly) 'Relaxed evening rest back at the homestay',
        ],
        notes: _localInfo.culturalNotes.last,
      );
    }, growable: false);

    return Itinerary(
      id: 'fallback-${DateTime.now().millisecondsSinceEpoch}',
      destination: '${_localInfo.town}, Sarawak',
      fromFallback: true,
      days: days,
    );
  }
}