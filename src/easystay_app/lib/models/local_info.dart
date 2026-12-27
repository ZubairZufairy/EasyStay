class LocalInfo {
  final String town;
  final String district;
  final String currency;
  final List<String> approvedSpots;
  final List<String> culturalNotes;

  const LocalInfo({
    this.town = 'Spaoh',
    this.district = 'Betong Division, Sarawak',
    this.currency = 'MYR',
    this.approvedSpots = const <String>[
      'Homestay Sri Damai compound & orchard walk',
      'Spaoh morning market & local Kopitiam',
      'Saribas River waterfront viewpoint',
    ],
    this.culturalNotes = const <String>[
      'Ask host permission before photographing private residences or elders.',
      'Carry small MYR notes for rural stalls and transport.',
    ],
  });
}