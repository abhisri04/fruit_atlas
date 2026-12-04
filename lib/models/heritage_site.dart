/// A UNESCO World Heritage Site in India.
class HeritageSite {
  static const cultural = 'Cultural';
  static const natural = 'Natural';
  static const mixed = 'Mixed';

  final String id;
  final String name;
  final List<String> aliases;
  final String about;
  final String kind;
  final int year;
  final List<String> states;
  final List<String> stateNames;
  final String region;
  final String? era;
  final String gateway;
  final String season;
  final String time;
  final List<String> highlights;
  final String fact;

  const HeritageSite({
    required this.id,
    required this.name,
    this.aliases = const [],
    this.about = '',
    required this.kind,
    required this.year,
    required this.states,
    required this.stateNames,
    required this.region,
    this.era,
    this.gateway = '',
    this.season = '',
    this.time = '',
    this.highlights = const [],
    this.fact = '',
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        aliases.any((a) => a.toLowerCase().contains(q)) ||
        stateNames.any((s) => s.toLowerCase().contains(q)) ||
        gateway.toLowerCase().contains(q);
  }

  factory HeritageSite.fromJson(Map<String, dynamic> json) {
    final s = json['site'] as Map<String, dynamic>;
    List<String> list(Object? v) =>
        (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
    return HeritageSite(
      id: json['id'] as String,
      name: json['name'] as String,
      aliases: list(json['aliases']),
      about: json['about'] as String? ?? '',
      kind: s['kind'] as String,
      year: (s['year'] as num).toInt(),
      states: list(s['states']),
      stateNames: list(s['state_names']),
      region: s['region'] as String,
      era: s['era'] as String?,
      gateway: s['gateway'] as String? ?? '',
      season: s['season'] as String? ?? '',
      time: s['time'] as String? ?? '',
      highlights: list(s['highlights']),
      fact: s['fact'] as String? ?? '',
    );
  }
}

/// All of India's World Heritage Sites.
class HeritageAtlas {
  final List<HeritageSite> sites;
  final List<String> regions;
  final List<String> eras;
  final List<String> kinds;
  final int listedUpTo;

  const HeritageAtlas({
    required this.sites,
    this.regions = const [],
    this.eras = const [],
    this.kinds = const [],
    this.listedUpTo = 2025,
  });

  factory HeritageAtlas.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List<dynamic>? ?? const []).cast<String>();
    return HeritageAtlas(
      sites: (json['items'] as List<dynamic>)
          .map((e) => HeritageSite.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      regions: list('regions'),
      eras: list('eras'),
      kinds: list('kinds'),
      listedUpTo: (json['listed_up_to'] as num?)?.toInt() ?? 2025,
    );
  }

  HeritageSite? byId(String id) => sites.where((s) => s.id == id).firstOrNull;

  /// State id -> state name, for every state with a site.
  Map<String, String> get states => {
    for (final s in sites)
      for (final (i, id) in s.states.indexed) id: s.stateNames[i],
  };

  List<HeritageSite> inState(String stateId) => [
    for (final s in sites)
      if (s.states.contains(stateId)) s,
  ];
}
