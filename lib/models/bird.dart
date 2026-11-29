/// A place to see a bird, linked to a World Heritage Site.
class BirdPlace {
  final String name;
  final String? heritageId;
  const BirdPlace(this.name, {this.heritageId});
}

/// A bird of India to spot.
class Bird {
  static const allIndia = 'All India';
  static const threatened = {
    'Near threatened',
    'Vulnerable',
    'Endangered',
    'Critically endangered',
  };

  final String id;
  final String name;
  final String local;
  final String scientificName;
  final String group;
  final String size;
  final String season;
  final List<int> months;
  final List<String> regions;
  final String status;
  final String rarity;
  final String identify;
  final String call;
  final String fact;
  final List<BirdPlace> places;

  const Bird({
    required this.id,
    required this.name,
    this.local = '',
    this.scientificName = '',
    required this.group,
    required this.size,
    required this.season,
    this.months = const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    this.regions = const [allIndia],
    this.status = 'Least concern',
    this.rarity = 'Common',
    this.identify = '',
    this.call = '',
    this.fact = '',
    this.places = const [],
  });

  bool get isThreatened => threatened.contains(status);

  bool livesIn(String region) =>
      region == allIndia ||
      regions.contains(allIndia) ||
      regions.contains(region);

  bool aroundIn(int month) => months.contains(month);

  /// "October to March", or "All year".
  String get monthsLabel {
    if (months.length == 12) return 'All year';
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June', //
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[months.first - 1]} to ${names[months.last - 1]}';
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        local.toLowerCase().contains(q) ||
        scientificName.toLowerCase().contains(q);
  }

  factory Bird.fromJson(Map<String, dynamic> json) {
    final b = json['bird'] as Map<String, dynamic>;
    List<String> list(Object? v) =>
        (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
    return Bird(
      id: json['id'] as String,
      name: json['name'] as String,
      local: b['local'] as String? ?? '',
      scientificName: json['scientific_name'] as String? ?? '',
      group: b['group'] as String,
      size: b['size'] as String,
      season: b['season'] as String,
      months: (b['months'] as List<dynamic>).cast<int>(),
      regions: list(b['regions']),
      status: b['iucn'] as String? ?? 'Least concern',
      rarity: b['rarity'] as String? ?? 'Common',
      identify: b['identify'] as String? ?? '',
      call: b['call'] as String? ?? '',
      fact: b['fact'] as String? ?? '',
      places: [
        for (final p in b['places'] as List<dynamic>? ?? const [])
          BirdPlace(
            (p as Map<String, dynamic>)['name'] as String,
            heritageId: p['heritage_id'] as String?,
          ),
      ],
    );
  }
}

/// All the birds, and the ways to sort them.
class BirdAtlas {
  final List<Bird> birds;
  final List<String> groups;
  final List<String> sizes;
  final List<String> seasons;
  final List<String> regions;
  final List<String> statuses;

  const BirdAtlas({
    required this.birds,
    this.groups = const [],
    this.sizes = const [],
    this.seasons = const [],
    this.regions = const [],
    this.statuses = const [],
  });

  factory BirdAtlas.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List<dynamic>? ?? const []).cast<String>();
    return BirdAtlas(
      birds: (json['items'] as List<dynamic>)
          .map((e) => Bird.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      groups: list('groups'),
      sizes: list('sizes'),
      seasons: list('seasons'),
      regions: list('regions'),
      statuses: list('statuses'),
    );
  }

  Bird? byId(String id) => birds.where((b) => b.id == id).firstOrNull;

  /// Birds you could see in [region] in [month].
  List<Bird> aroundNow(String region, int month) => [
    for (final b in birds)
      if (b.livesIn(region) && b.aroundIn(month)) b,
  ];
}
