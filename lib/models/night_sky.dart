import 'dart:math';

/// A meteor shower's yearly peak.
class MeteorShower {
  final int month;
  final int day;
  final int rate;
  final String parent;
  final String radiant;
  const MeteorShower({
    required this.month,
    required this.day,
    required this.rate,
    required this.parent,
    required this.radiant,
  });
}

/// Something to look for in the night sky.
class SkySight {
  static const shower = 'Meteor showers';

  final String id;
  final String name;
  final String local;
  final String kind;
  final String ease;
  final List<int> months;
  final String where;
  final String about;
  final String tip;
  final String fact;
  final MeteorShower? meteors;

  const SkySight({
    required this.id,
    required this.name,
    this.local = '',
    required this.kind,
    required this.ease,
    this.months = const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    this.where = '',
    this.about = '',
    this.tip = '',
    this.fact = '',
    this.meteors,
  });

  bool get allYear => months.length == 12;
  bool upIn(int month) => months.contains(month);

  /// "December to April", or "All year".
  String get monthsLabel {
    if (allYear) return 'All year';
    if (months.length == 1) return monthNames[months.first - 1];
    return '${monthNames[months.first - 1]} to ${monthNames[months.last - 1]}';
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || local.toLowerCase().contains(q);
  }

  factory SkySight.fromJson(Map<String, dynamic> json) {
    final s = json['sky'] as Map<String, dynamic>;
    final m = s['shower'] as Map<String, dynamic>?;
    return SkySight(
      id: json['id'] as String,
      name: json['name'] as String,
      local: s['local'] as String? ?? '',
      kind: s['kind'] as String,
      ease: s['ease'] as String,
      months: (s['months'] as List<dynamic>).cast<int>(),
      where: s['where'] as String? ?? '',
      about: json['about'] as String? ?? '',
      tip: s['tip'] as String? ?? '',
      fact: s['fact'] as String? ?? '',
      meteors: m == null
          ? null
          : MeteorShower(
              month: m['month'] as int,
              day: m['day'] as int,
              rate: m['rate'] as int,
              parent: m['parent'] as String,
              radiant: m['radiant'] as String,
            ),
    );
  }
}

/// Something that happens on the same date every year.
class SkyEvent {
  final String name;
  final int month;
  final int day;
  final String about;
  final String? sightId;
  const SkyEvent(this.name, this.month, this.day, this.about, {this.sightId});

  /// The next time this happens, on or after [today].
  DateTime nextFrom(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    final thisYear = DateTime(today.year, month, day);
    return thisYear.isBefore(start)
        ? DateTime(today.year + 1, month, day)
        : thisYear;
  }

  int daysFrom(DateTime today) =>
      nextFrom(today)
          .difference(DateTime(today.year, today.month, today.day))
          .inDays;
}

/// A dark place in India to see the stars.
class DarkSkyPlace {
  final String name;
  final String state;
  final String stateName;
  final String about;
  final String season;
  const DarkSkyPlace({
    required this.name,
    required this.state,
    required this.stateName,
    this.about = '',
    this.season = '',
  });
}

/// The Moon's phase on a given day, worked out from the date.
class MoonPhase {
  /// A known new moon: 6 January 2000, 18:14 UTC.
  static final _newMoon = DateTime.utc(2000, 1, 6, 18, 14);
  static const cycle = 29.530588853;

  /// Days since the last new moon.
  final double age;
  const MoonPhase(this.age);

  factory MoonPhase.on(DateTime when) {
    final days =
        when.toUtc().difference(_newMoon).inMinutes / Duration.minutesPerDay;
    return MoonPhase(((days % cycle) + cycle) % cycle);
  }

  /// How much of the Moon is lit, from 0 to 1.
  double get lit => (1 - cos(2 * pi * age / cycle)) / 2;

  bool get waxing => age < cycle / 2;

  String get name => switch (age) {
    < 1.85 => 'New Moon',
    < 5.54 => 'Waxing crescent',
    < 9.23 => 'First quarter',
    < 12.92 => 'Waxing gibbous',
    < 16.61 => 'Full Moon',
    < 20.30 => 'Waning gibbous',
    < 23.99 => 'Last quarter',
    < 27.68 => 'Waning crescent',
    _ => 'New Moon',
  };

  /// The Indian name: Amavasya, Purnima, or which half of the month it is.
  String get indianName => switch (name) {
    'New Moon' => 'Amavasya',
    'Full Moon' => 'Purnima',
    _ => waxing ? 'Shukla paksha' : 'Krishna paksha',
  };

  int get daysToFull => ((cycle / 2 - age) % cycle).round();
  int get daysToNew => (cycle - age).round() % 30;

  String get advice => lit < .25
      ? 'Dark night: good for the Milky Way, meteors and faint stars.'
      : lit > .75
      ? 'Bright Moon tonight: lovely to look at, but it hides faint stars.'
      : 'Some moonlight tonight: bright stars and planets show well.';
}

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Every sight, the yearly calendar and dark-sky places.
class SkyAtlas {
  final List<SkySight> sights;
  final List<String> kinds;
  final List<String> ease;
  final List<SkyEvent> yearly;
  final List<DarkSkyPlace> places;

  const SkyAtlas({
    required this.sights,
    this.kinds = const [],
    this.ease = const [],
    this.yearly = const [],
    this.places = const [],
  });

  factory SkyAtlas.fromJson(Map<String, dynamic> json) {
    final sights = (json['items'] as List<dynamic>)
        .map((e) => SkySight.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return SkyAtlas(
      sights: sights,
      kinds: (json['kinds'] as List<dynamic>).cast<String>(),
      ease: (json['ease'] as List<dynamic>).cast<String>(),
      yearly: [
        for (final e in json['events'] as List<dynamic>)
          SkyEvent(
            (e as Map<String, dynamic>)['name'] as String,
            e['month'] as int,
            e['day'] as int,
            e['about'] as String,
          ),
      ],
      places: [
        for (final p in json['places'] as List<dynamic>)
          DarkSkyPlace(
            name: (p as Map<String, dynamic>)['name'] as String,
            state: p['state'] as String,
            stateName: p['state_name'] as String,
            about: p['about'] as String? ?? '',
            season: p['season'] as String? ?? '',
          ),
      ],
    );
  }

  SkySight? byId(String id) => sights.where((s) => s.id == id).firstOrNull;

  /// Everything that happens every year: solstices, equinoxes, shower peaks.
  List<SkyEvent> get calendar => [
    ...yearly,
    for (final s in sights)
      if (s.meteors case final m?)
        SkyEvent(
          '${s.name} meteor shower peak',
          m.month,
          m.day,
          'Up to about ${m.rate} meteors an hour from a dark place.',
          sightId: s.id,
        ),
  ];

  /// The calendar in order from [today], soonest first.
  List<SkyEvent> upcoming(DateTime today, {int? withinDays}) {
    final list = [
      for (final e in calendar)
        if (withinDays == null || e.daysFrom(today) <= withinDays) e,
    ]..sort((a, b) => a.daysFrom(today).compareTo(b.daysFrom(today)));
    return list;
  }

  /// Sights to look for this month, easiest first.
  List<SkySight> upThisMonth(int month) {
    final list = [
      for (final s in sights)
        if (s.upIn(month)) s,
    ];
    list.sort((a, b) => ease.indexOf(a.ease).compareTo(ease.indexOf(b.ease)));
    return list;
  }
}
