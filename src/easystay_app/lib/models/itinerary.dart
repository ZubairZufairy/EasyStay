class ItineraryPreferences {
  final int days;
  final String pace; // 'relaxed' | 'balanced' | 'active'
  final List<String> interests;
  final bool familyFriendly;

  const ItineraryPreferences({
    required this.days,
    this.pace = 'balanced',
    this.interests = const <String>[],
    this.familyFriendly = true,
  });

  Map<String, dynamic> toProxyPayload() {
    return <String, dynamic>{
      'days': days.clamp(1, 14),
      'pace': pace,
      'interests': interests,
      'familyFriendly': familyFriendly,
      'destination': 'Spaoh, Sarawak',
    };
  }
}

class ItineraryDay {
  final int dayNumber;
  final String title;
  final List<String> activities;
  final String notes;

  const ItineraryDay({
    required this.dayNumber,
    required this.title,
    required this.activities,
    this.notes = '',
  });

  factory ItineraryDay.fromMap(Map<String, dynamic> map) {
    final rawActivities = map['activities'];
    return ItineraryDay(
      dayNumber: (map['dayNumber'] as num?)?.toInt() ?? 1,
      title: (map['title'] as String?) ?? 'Spaoh Exploration',
      activities: rawActivities is List
          ? rawActivities.map((e) => e.toString()).toList(growable: false)
          : const <String>[],
      notes: (map['notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'dayNumber': dayNumber,
      'title': title,
      'activities': activities,
      'notes': notes,
    };
  }
}

class Itinerary {
  final String id;
  final String destination;
  final bool fromFallback;
  final List<ItineraryDay> days;

  const Itinerary({
    required this.id,
    required this.destination,
    required this.days,
    this.fromFallback = false,
  });

  factory Itinerary.fromMap(String id, Map<String, dynamic> map) {
    final rawDays = map['days'];
    return Itinerary(
      id: id,
      destination: (map['destination'] as String?) ?? 'Spaoh, Sarawak',
      fromFallback: (map['fromFallback'] as bool?) ?? false,
      days: rawDays is List
          ? rawDays
              .whereType<Map<String, dynamic>>()
              .map(ItineraryDay.fromMap)
              .toList(growable: false)
          : const <ItineraryDay>[],
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'destination': destination,
      'fromFallback': fromFallback,
      'days': days.map((d) => d.toMap()).toList(growable: false),
    };
  }
}