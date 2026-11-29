import 'life_timeline_service.dart';

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// One month of your life record, ready for a recap card.
class MonthRecap {
  final int year;
  final int month;
  final List<LifeMoment> moments;
  final int newCountries;
  const MonthRecap({
    required this.year,
    required this.month,
    required this.moments,
    this.newCountries = 0,
  });

  String get title => '${monthNames[month - 1]} $year';
  int get firsts => moments.where((m) => m.first).length;
  List<LifeMoment> get withPhotos => [
    for (final m in moments)
      if (m.hasPhoto) m,
  ];

  /// Sections by how much you did in them, busiest first.
  List<(String, int)> get sections {
    final counts = <String, int>{};
    for (final m in moments) {
      counts[m.section] = (counts[m.section] ?? 0) + 1;
    }
    return counts.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// Distinct things, newest first: a hobby practised five times counts once.
  List<LifeMoment> get highlights {
    final seen = <String>{};
    return [
      for (final m in moments)
        if (seen.add(m.reference)) m,
    ];
  }

  String shareText({String appName = 'UPLYFA'}) {
    final n = moments.length;
    return 'My $title: $n ${n == 1 ? 'moment' : 'moments'}'
        '${firsts > 0 ? ', $firsts ${firsts == 1 ? 'first' : 'firsts'}' : ''}'
        '${newCountries > 0 ? ' and $newCountries new ${newCountries == 1 ? 'country' : 'countries'}' : ''}. '
        'Made with $appName.';
  }
}

/// Looking back: monthly recaps and "on this day" moments.
abstract final class LifeMemories {
  /// Months that have anything in them, newest first.
  static List<(int, int)> months(List<LifeMoment> moments) {
    final seen = <(int, int)>{};
    return [
      for (final m in moments)
        if (seen.add((m.date.year, m.date.month))) (m.date.year, m.date.month),
    ];
  }

  static MonthRecap recap(
    List<LifeMoment> moments,
    int year,
    int month, {
    int newCountries = 0,
  }) => MonthRecap(
    year: year,
    month: month,
    moments: [
      for (final m in moments)
        if (m.date.year == year && m.date.month == month) m,
    ],
    newCountries: newCountries,
  );

  /// Whether anything could show today, judged from dates alone, so the
  /// slow full timeline is only loaded when it's needed.
  static bool worthLoading(List<(DateTime, String)> events, DateTime today) {
    if (events.isEmpty) return false;
    final yearWindow =
        (today.month == 12 && today.day >= 15) || today.month == 1;
    final recapWindow = today.day <= 7;
    final sameDay = events.any(
      (e) =>
          e.$1.month == today.month &&
          e.$1.day == today.day &&
          e.$1.year < today.year,
    );
    return sameDay || yearWindow || recapWindow;
  }

  /// What you did on this date in earlier years, most recent year first.
  static List<LifeMoment> onThisDay(List<LifeMoment> moments, DateTime today) =>
      [
        for (final m in moments)
          if (m.date.month == today.month &&
              m.date.day == today.day &&
              m.date.year < today.year)
            m,
      ];

  /// "1 year ago", "3 years ago".
  static String yearsAgo(LifeMoment m, DateTime today) {
    final years = today.year - m.date.year;
    return years == 1 ? '1 year ago' : '$years years ago';
  }

  /// Early in a month, last month's recap is worth a nudge.
  static (int, int)? recapToOffer(List<LifeMoment> moments, DateTime today) {
    if (today.day > 7) return null;
    final last = today.month == 1
        ? (today.year - 1, 12)
        : (today.year, today.month - 1);
    final has = moments.any(
      (m) => m.date.year == last.$1 && m.date.month == last.$2,
    );
    return has ? last : null;
  }
}
