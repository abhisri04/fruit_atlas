import '../models/world_country.dart';
import 'brew_service.dart';
import 'drink_mix_service.dart';
import 'spice_service.dart';
import 'nut_service.dart';
import 'state_travel_service.dart';

/// One country in your world passport and how you got there.
class PassportCountry {
  final WorldCountry country;
  final List<String> nuts;
  final List<String> drinks;
  final List<String> brews;
  final List<String> spices;
  final bool travelled;
  final DateTime? firstAt;
  const PassportCountry({
    required this.country,
    this.nuts = const [],
    this.drinks = const [],
    this.brews = const [],
    this.spices = const [],
    this.travelled = false,
    this.firstAt,
  });

  /// "2 nuts · 1 drink · travelled"
  String get summary => [
    if (nuts.isNotEmpty) '${nuts.length} ${nuts.length == 1 ? 'nut' : 'nuts'}',
    if (drinks.isNotEmpty)
      '${drinks.length} ${drinks.length == 1 ? 'drink' : 'drinks'}',
    if (brews.isNotEmpty)
      '${brews.length} ${brews.length == 1 ? 'cup' : 'cups'}',
    if (spices.isNotEmpty)
      '${spices.length} ${spices.length == 1 ? 'spice' : 'spices'}',
    if (travelled) 'travelled',
  ].join(' · ');
}

/// Every country you've reached by tasting, making or travelling.
class WorldPassport {
  final List<PassportCountry> countries;
  const WorldPassport(this.countries);

  int get count => countries.length;
  Set<String> get continents => {
    for (final c in countries) c.country.continent,
  };

  /// Countries first reached in a given month.
  List<PassportCountry> newIn(int year, int month) => [
    for (final c in countries)
      if (c.firstAt case final at? when at.year == year && at.month == month) c,
  ];

  String shareText({String appName = 'UPLYFA'}) =>
      "I've explored $count ${count == 1 ? 'country' : 'countries'} on "
      '${continents.length} ${continents.length == 1 ? 'continent' : 'continents'} '
      'through what I taste, make and visit. Made with $appName.';
}

abstract final class WorldPassportService {
  static Future<WorldPassport> load() async {
    final atlas = await NutService.atlas();
    final tried = await NutService.triedIds();
    final tastings = await NutService.tastings();
    final book = await DrinkMixService.book();
    final made = await DrinkMixService.madeIds();
    final records = await DrinkMixService.made();
    final brewAtlas = await BrewService.atlas();
    final brewTried = await BrewService.triedIds();
    final brewTastings = await BrewService.tastings();
    final spiceAtlas = await SpiceService.atlas();
    final spiceUsed = await SpiceService.usedIds();
    final spiceUses = await SpiceService.uses();
    final travel = StateTravelService();
    var travelled = false;
    try {
      await travel.load();
      travelled = travel.visitedCount > 0;
    } finally {
      travel.dispose();
    }

    final names = <String, WorldCountry>{};
    final nuts = <String, List<String>>{};
    final drinks = <String, List<String>>{};
    final first = <String, DateTime>{};
    void reach(String code, DateTime? at) {
      if (at == null) return;
      final current = first[code];
      if (current == null || at.isBefore(current)) first[code] = at;
    }

    for (final n in atlas.nuts) {
      if (!tried.contains(n.id)) continue;
      for (final code in n.native) {
        names[code] = atlas.country(code);
        (nuts[code] ??= []).add(n.name);
        reach(code, tastings[n.id]?.at);
      }
    }
    for (final d in book.drinks) {
      if (!made.contains(d.id)) continue;
      names[d.country] = book.country(d.country);
      (drinks[d.country] ??= []).add(d.name);
      reach(d.country, records[d.id]?.at);
    }
    final brews = <String, List<String>>{};
    for (final b in brewAtlas.brews) {
      if (!brewTried.contains(b.id)) continue;
      names[b.country] = brewAtlas.country(b.country);
      (brews[b.country] ??= []).add(b.name);
      reach(b.country, brewTastings[b.id]?.at);
    }
    final spices = <String, List<String>>{};
    for (final s in spiceAtlas.all) {
      if (!spiceUsed.contains(s.id)) continue;
      for (final code in s.native) {
        names[code] = spiceAtlas.country(code);
        (spices[code] ??= []).add(s.name);
        reach(code, spiceUses[s.id]?.at);
      }
    }
    if (travelled) names['IN'] ??= const WorldCountry('IN', 'India', 'Asia');

    final list = [
      for (final MapEntry(key: code, value: country) in names.entries)
        PassportCountry(
          country: country,
          nuts: nuts[code] ?? const [],
          drinks: drinks[code] ?? const [],
          brews: brews[code] ?? const [],
          spices: spices[code] ?? const [],
          travelled: code == 'IN' && travelled,
          firstAt: first[code],
        ),
    ]..sort((a, b) => a.country.name.compareTo(b.country.name));
    return WorldPassport(list);
  }
}
