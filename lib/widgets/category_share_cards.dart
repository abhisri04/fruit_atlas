import 'package:flutter/material.dart';

import '../models/share_branding_config.dart';
import '../models/share_highlight.dart';
import '../services/india_map_repository.dart';
import 'share_kit.dart';

String _plural(int n, String one, String many) => n == 1 ? one : many;

String _cap(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// A share card for any collection: a stamp for each thing you've done.
/// Used by Yoga, Hobbies, Games, Scent & Perfume, Collections, DIY & Art,
/// Garden skills and Life Experiences.
class CollectionShareCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final ShareTheme theme;
  final List<String> done;
  final int total;
  final String verb;
  final String noun;
  final String nouns;
  final int kinds;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const CollectionShareCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.done,
    required this.total,
    required this.verb,
    this.noun = 'thing',
    this.nouns = 'things',
    this.kinds = 0,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = done.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: theme,
      title: title,
      subtitle: subtitle,
      ratio: total == 0 ? 0 : n / total,
      ringTitle: n == 0
          ? 'Just getting started'
          : '$n ${_plural(n, noun, nouns)} $verb',
      ringDetail: total == 0 ? null : '$total to explore in all',
      hero: (story) => StampBoard(
        theme: theme,
        max: story ? 12 : 6,
        stamps: [for (final d in done) ShareStamp(d, icon: theme.icon)],
      ),
      stats: [
        ShareStat('$n', _cap(verb)),
        if (kinds > 0) ShareStat('$kinds', _plural(kinds, 'Kind', 'Kinds')),
        ShareStat('${total - n}', 'Still to try'),
      ],
    );
  }
}

/// A share card whose picture is the India map, with the states you've
/// reached filled in: fruits, dishes, drinks, Jyotirlingas and trips.
class IndiaMapShareCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final ShareTheme theme;
  final List<IndiaMapRegion> regions;
  final Set<String> states;
  final double? ratio;
  final String ringTitle;
  final String? ringDetail;
  final List<ShareStat> stats;
  final List<String> fallback;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const IndiaMapShareCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.regions,
    required this.states,
    required this.ringTitle,
    required this.stats,
    this.ratio,
    this.ringDetail,
    this.fallback = const [],
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) => VisualShareCard(
    format: format,
    branding: branding,
    theme: theme,
    title: title,
    subtitle: subtitle,
    ratio: ratio,
    ringTitle: ringTitle,
    ringDetail: ringDetail,
    hero: (story) => regions.isEmpty
        ? StampBoard(
            theme: theme,
            max: story ? 12 : 6,
            stamps: [for (final f in fallback) ShareStamp(f, icon: theme.icon)],
          )
        : IndiaStatesHero(regions: regions, states: states, theme: theme),
    stats: stats,
  );
}

/// The Books card: a shelf of the books you've read.
class BooksShareCard extends StatelessWidget {
  final List<String> titles;
  final int total;
  final int authors;
  final int languages;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const BooksShareCard({
    super.key,
    required this.titles,
    required this.total,
    required this.authors,
    required this.languages,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  static final theme = themeFor(
    const Color(0xFF8A5A44),
    Icons.menu_book_outlined,
  );

  @override
  Widget build(BuildContext context) {
    final n = titles.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: theme,
      title: 'My Bookshelf',
      subtitle: 'Great books I have read',
      ratio: total == 0 ? 0 : n / total,
      ringTitle: n == 0
          ? 'Ready to read'
          : '$n ${_plural(n, 'book', 'books')} read',
      ringDetail: n == 0
          ? null
          : 'by $authors ${_plural(authors, 'author', 'authors')}',
      hero: (story) =>
          BookShelfHero(titles: titles, theme: theme, max: story ? 14 : 7),
      stats: [
        ShareStat('$n', _plural(n, 'Book', 'Books')),
        ShareStat('$authors', _plural(authors, 'Author', 'Authors')),
        ShareStat('$languages', _plural(languages, 'Language', 'Languages')),
      ],
    );
  }
}

/// Films and live shows you've watched, as a stack of ticket stubs.
class TicketShareCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final ShareTheme theme;
  final List<ShareTicket> done;
  final int total;
  final String noun;
  final String nouns;
  final int kinds;
  final String kindsLabel;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const TicketShareCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.done,
    required this.total,
    this.noun = 'show',
    this.nouns = 'shows',
    this.kinds = 0,
    this.kindsLabel = 'Kinds',
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = done.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: theme,
      title: title,
      subtitle: subtitle,
      ratio: total == 0 ? 0 : n / total,
      ringTitle: n == 0
          ? 'Just getting started'
          : '$n ${_plural(n, noun, nouns)} watched',
      ringDetail: total == 0 ? null : '$total to explore in all',
      hero: (story) =>
          TicketBoard(theme: theme, max: story ? 6 : 4, tickets: done),
      stats: [
        ShareStat('$n', 'Watched'),
        if (kinds > 0) ShareStat('$kinds', kindsLabel),
        ShareStat('${total - n}', 'Still to watch'),
      ],
    );
  }
}
