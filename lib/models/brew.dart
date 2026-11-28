import 'world_country.dart';

export 'world_country.dart';

/// A tea or coffee from somewhere in the world, with how to brew it.
class Brew {
  static const tea = 'Tea';
  static const coffee = 'Coffee';

  final String id;
  final String name;
  final List<String> aliases;
  final String about;
  final String kind;
  final String style;
  final String country;
  final String? region;
  final String caffeine;
  final List<String> tastes;
  final String find;
  final int? tempC;
  final int? seconds;
  final String amount;
  final List<String> steps;
  final String fact;

  const Brew({
    required this.id,
    required this.name,
    this.aliases = const [],
    this.about = '',
    required this.kind,
    required this.style,
    required this.country,
    this.region,
    this.caffeine = 'Medium',
    this.tastes = const [],
    this.find = '',
    this.tempC,
    this.seconds,
    this.amount = '',
    this.steps = const [],
    this.fact = '',
  });

  bool get isTea => kind == tea;
  bool get caffeineFree => caffeine == 'None';

  /// "3 min", "30 sec", "15 min".
  String? get time {
    final s = seconds;
    if (s == null) return null;
    if (s < 60) return '$s sec';
    final m = s ~/ 60;
    final r = s % 60;
    return r == 0 ? '$m min' : '$m min $r sec';
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        aliases.any((a) => a.toLowerCase().contains(q)) ||
        style.toLowerCase().contains(q) ||
        (region?.toLowerCase().contains(q) ?? false);
  }

  factory Brew.fromJson(Map<String, dynamic> json) {
    final b = json['brew'] as Map<String, dynamic>;
    List<String> list(Object? v) =>
        (v as List<dynamic>? ?? const []).map((e) => e.toString()).toList();
    return Brew(
      id: json['id'] as String,
      name: json['name'] as String,
      aliases: list(json['aliases']),
      about: json['about'] as String? ?? '',
      kind: b['kind'] as String,
      style: b['style'] as String,
      country: b['country'] as String,
      region: b['region'] as String?,
      caffeine: b['caffeine'] as String? ?? 'Medium',
      tastes: list(b['tastes']),
      find: b['find'] as String? ?? '',
      tempC: (b['temp_c'] as num?)?.toInt(),
      seconds: (b['seconds'] as num?)?.toInt(),
      amount: b['amount'] as String? ?? '',
      steps: list(b['steps']),
      fact: b['fact'] as String? ?? '',
    );
  }
}

/// Every tea and coffee, and the countries they come from.
class BrewAtlas {
  final List<Brew> brews;
  final Map<String, WorldCountry> countries;
  final List<String> teaStyles;
  final List<String> coffeeStyles;
  final List<String> caffeineLevels;
  final List<String> tastes;
  final List<String> finds;

  const BrewAtlas({
    required this.brews,
    required this.countries,
    this.teaStyles = const [],
    this.coffeeStyles = const [],
    this.caffeineLevels = const [],
    this.tastes = const [],
    this.finds = const [],
  });

  factory BrewAtlas.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List<dynamic>? ?? const []).cast<String>();
    return BrewAtlas(
      brews: (json['items'] as List<dynamic>)
          .map((e) => Brew.fromJson(e as Map<String, dynamic>))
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
      teaStyles: list('tea_styles'),
      coffeeStyles: list('coffee_styles'),
      caffeineLevels: list('caffeine'),
      tastes: list('tastes'),
      finds: list('finds'),
    );
  }

  WorldCountry country(String code) =>
      countries[code] ?? WorldCountry(code, code, 'Asia');

  Brew? byId(String id) => brews.where((b) => b.id == id).firstOrNull;

  List<Brew> of(String kind) => [
    for (final b in brews)
      if (b.kind == kind) b,
  ];

  Set<String> originCountries(Iterable<String> triedIds) => {
    for (final b in brews)
      if (triedIds.contains(b.id)) b.country,
  };
}
