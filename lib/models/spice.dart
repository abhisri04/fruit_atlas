import 'world_country.dart';

export 'world_country.dart';

/// A spice, or a blend of spices.
class Spice {
  static const blend = 'Blend';

  final String id;
  final String name;
  final String local;
  final String scientificName;
  final String part;
  final List<String> native;
  final List<String> grown;
  final List<String> tastes;
  final String find;
  final String indian;
  final String world;
  final String tip;
  final String fact;

  /// For a blend: the ids of the spices in it.
  final List<String> blendOf;

  const Spice({
    required this.id,
    required this.name,
    this.local = '',
    this.scientificName = '',
    required this.part,
    this.native = const [],
    this.grown = const [],
    this.tastes = const [],
    this.find = '',
    this.indian = '',
    this.world = '',
    this.tip = '',
    this.fact = '',
    this.blendOf = const [],
  });

  bool get isBlend => part == blend;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || local.toLowerCase().contains(q);
  }

  factory Spice.fromJson(Map<String, dynamic> json) {
    final s = json['spice'] as Map<String, dynamic>;
    List<String> list(Object? v) =>
        (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
    return Spice(
      id: json['id'] as String,
      name: json['name'] as String,
      local: s['local'] as String? ?? '',
      scientificName: json['scientific_name'] as String? ?? '',
      part: s['part'] as String,
      native: list(s['native']),
      grown: list(s['grown']),
      tastes: list(s['tastes']),
      find: s['find'] as String? ?? '',
      indian: s['indian'] as String? ?? '',
      world: s['world'] as String? ?? '',
      tip: s['tip'] as String? ?? '',
      fact: s['fact'] as String? ?? '',
      blendOf: list(s['blend']),
    );
  }
}

/// All the spices and blends, and where they come from.
class SpiceAtlas {
  final List<Spice> all;
  final Map<String, WorldCountry> countries;
  final List<String> parts;
  final List<String> tastes;
  final List<String> finds;

  const SpiceAtlas({
    required this.all,
    required this.countries,
    this.parts = const [],
    this.tastes = const [],
    this.finds = const [],
  });

  factory SpiceAtlas.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List<dynamic>? ?? const []).cast<String>();
    return SpiceAtlas(
      all: (json['items'] as List<dynamic>)
          .map((e) => Spice.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      countries: {
        for (final MapEntry(:key, :value)
            in (json['countries'] as Map<String, dynamic>).entries)
          key: WorldCountry(
            key,
            (value as Map<String, dynamic>)['name'] as String,
            value['continent'] as String,
          ),
      },
      parts: list('parts'),
      tastes: list('tastes'),
      finds: list('finds'),
    );
  }

  List<Spice> get spices => [
    for (final s in all)
      if (!s.isBlend) s,
  ];
  List<Spice> get blends => [
    for (final s in all)
      if (s.isBlend) s,
  ];

  Spice? byId(String id) => all.where((s) => s.id == id).firstOrNull;

  WorldCountry country(String code) =>
      countries[code] ?? WorldCountry(code, code, 'Asia');

  /// How many of a blend's spices are in your spice box.
  int haveFor(Spice blend, Set<String> box) =>
      blend.blendOf.where(box.contains).length;

  /// Blends you could mix from your spice box right now.
  List<Spice> canMix(Set<String> box) => [
    for (final b in blends)
      if (b.blendOf.isNotEmpty && haveFor(b, box) == b.blendOf.length) b,
  ];

  /// Blends that use a spice.
  List<Spice> blendsWith(String spiceId) => [
    for (final b in blends)
      if (b.blendOf.contains(spiceId)) b,
  ];

  Set<String> originCountries(Iterable<String> ids) => {
    for (final s in all)
      if (ids.contains(s.id)) ...s.native,
  };
}
