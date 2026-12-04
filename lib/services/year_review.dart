import 'life_memories.dart';
import 'life_timeline_service.dart';
import 'world_passport_service.dart';
import '../models/count_label.dart';

/// A year of your life record: what you did, your firsts, the months you
/// were out trying things, and the new countries you reached.
class YearReview {
  final int year;
  final List<LifeMoment> moments;
  final int newCountries;
  const YearReview({
    required this.year,
    required this.moments,
    this.newCountries = 0,
  });

  /// Everything you did for the first time this year, oldest first.
  List<LifeMoment> get firsts => [
    for (final m in moments.reversed)
      if (m.first) m,
  ];

  /// Moments in each month, January first.
  List<int> get perMonth => [
    for (var month = 1; month <= 12; month++)
      moments.where((m) => m.date.month == month).length,
  ];

  int get activeMonths => perMonth.where((n) => n > 0).length;

  /// The month with the most moments, as (month, count), or null.
  (int, int)? get busiestMonth {
    final counts = perMonth;
    var best = 0;
    for (var i = 1; i < 12; i++) {
      if (counts[i] > counts[best]) best = i;
    }
    return counts[best] == 0 ? null : (best + 1, counts[best]);
  }

  /// Sections by how much you did in them, busiest first.
  List<(String, int)> get sections {
    final counts = <String, int>{};
    for (final m in moments) {
      counts[m.section] = (counts[m.section] ?? 0) + 1;
    }
    return counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  List<LifeMoment> get withPhotos => [
    for (final m in moments)
      if (m.hasPhoto) m,
  ];

  /// A few warm lines about the year. Only what was added, never what wasn't.
  List<String> get highlights => [
    if (busiestMonth case (final month, final n))
      'Your busiest month was ${monthNames[month - 1]}, with $n '
          '${n == 1 ? 'moment' : 'moments'}.',
    if (sections.isNotEmpty) 'You spent the most time on ${sections.first.$1}.',
    if (firsts.length > 1)
      'You tried ${countLabel(firsts.length, 'kind of thing', 'kinds of things')} for the first time.',
    if (newCountries > 0)
      'You reached $newCountries new '
          '${newCountries == 1 ? 'country' : 'countries'} through what you '
          'tasted and made.',
    if (sections.length > 2)
      'You explored ${sections.length} different parts of life.',
  ];

  String shareText({String appName = 'TriJar'}) {
    final n = moments.length;
    return 'My $year: $n ${n == 1 ? 'moment' : 'moments'}'
        '${firsts.isNotEmpty ? ', ${firsts.length} ${firsts.length == 1 ? 'first' : 'firsts'}' : ''}'
        '${newCountries > 0 ? ' and $newCountries new ${newCountries == 1 ? 'country' : 'countries'}' : ''}. '
        'Made with $appName.';
  }

  /// Years that have anything in them, newest first.
  static List<int> years(List<LifeMoment> moments) =>
      {for (final m in moments) m.date.year}.toList()
        ..sort((a, b) => b.compareTo(a));

  static Future<YearReview> load(
    int year, {
    LifeTimelineService? service,
  }) async {
    final moments = await (service ?? LifeTimelineService()).load();
    final passport = await WorldPassportService.load();
    return YearReview(
      year: year,
      moments: [
        for (final m in moments)
          if (m.date.year == year) m,
      ],
      newCountries: passport.countries
          .where((c) => c.firstAt?.year == year)
          .length,
    );
  }

  /// From mid-December to the end of January, the year is worth a nudge:
  /// this year in December, last year in January.
  static int? yearToOffer(List<LifeMoment> moments, DateTime today) {
    final year = switch (today.month) {
      12 when today.day >= 15 => today.year,
      1 => today.year - 1,
      _ => null,
    };
    if (year == null) return null;
    return moments.any((m) => m.date.year == year) ? year : null;
  }
}
