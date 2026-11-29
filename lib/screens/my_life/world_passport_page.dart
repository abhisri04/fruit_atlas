import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../models/world_country.dart';
import '../../services/world_passport_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/share_kit.dart';

/// Every country you've reached by tasting, making and travelling, by
/// continent, with a card to share.
class WorldPassportPage extends StatefulWidget {
  const WorldPassportPage({super.key});

  @override
  State<WorldPassportPage> createState() => _WorldPassportPageState();
}

class _WorldPassportPageState extends State<WorldPassportPage> {
  WorldPassport? passport;

  @override
  void initState() {
    super.initState();
    WorldPassportService.load().then((p) {
      if (mounted) setState(() => passport = p);
    });
  }

  void _share(WorldPassport p) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CardSharePage(
        title: 'Share my world passport',
        fileName: 'my-world-passport.png',
        shareText: p.shareText(),
        emptyLabel: p.count == 0 ? 'Reach a country to share' : null,
        card: (format, branding) =>
            WorldPassportCard(passport: p, format: format, branding: branding),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = passport;
    return Scaffold(
      appBar: AppBar(
        title: const Text('World Passport'),
        actions: [
          if (p != null)
            IconButton(
              key: const ValueKey('world-passport-share'),
              tooltip: 'Share my world passport',
              icon: const Icon(Icons.ios_share),
              onPressed: () => _share(p),
            ),
        ],
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : p.count == 0
          ? const EmptyState(
              icon: Icons.public,
              title: 'Your world passport is empty',
              message:
                  'Taste a nut, make a drink from another country, or mark '
                  'a place you visited. Every country you reach gets a stamp.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text(
                  '${p.count} ${p.count == 1 ? 'country' : 'countries'}',
                  key: const ValueKey('world-passport-count'),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'on ${p.continents.length} '
                  '${p.continents.length == 1 ? 'continent' : 'continents'}, '
                  'through what you taste, make and visit.',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 18),
                for (final continent in WorldCountry.continents)
                  if (p.countries.any(
                    (c) => c.country.continent == continent,
                  )) ...[
                    Text(
                      continent,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    for (final c in p.countries)
                      if (c.country.continent == continent)
                        Card(
                          key: ValueKey('passport-${c.country.code}'),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ExpansionTile(
                            leading: Text(
                              c.country.flag,
                              style: const TextStyle(fontSize: 26),
                            ),
                            title: Text(
                              c.country.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(c.summary),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              12,
                            ),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              if (c.nuts.isNotEmpty)
                                Text('Tasted: ${c.nuts.join(', ')}'),
                              if (c.drinks.isNotEmpty)
                                Text('Made: ${c.drinks.join(', ')}'),
                              if (c.brews.isNotEmpty)
                                Text('Sipped: ${c.brews.join(', ')}'),
                              if (c.spices.isNotEmpty)
                                Text('Cooked with: ${c.spices.join(', ')}'),
                              if (c.travelled)
                                const Text('Travelled around India'),
                            ],
                          ),
                        ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
    );
  }
}

/// The world passport as a card: a stamp for every country you've reached.
class WorldPassportCard extends StatelessWidget {
  final WorldPassport passport;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const WorldPassportCard({
    super.key,
    required this.passport,
    required this.format,
    required this.branding,
  });

  @override
  Widget build(BuildContext context) {
    final n = passport.count;
    final continents = passport.continents.length;
    final things = passport.countries.fold<int>(
      0,
      (sum, c) =>
          sum +
          c.nuts.length +
          c.drinks.length +
          c.brews.length +
          c.spices.length,
    );
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.world,
      title: 'My World Passport',
      subtitle: 'Countries I have reached by tasting, making and travelling',
      ratio: continents / 6,
      ringTitle: '$n ${n == 1 ? 'country' : 'countries'}',
      ringDetail:
          'on $continents ${continents == 1 ? 'continent' : 'continents'}',
      hero: (story) => StampBoard(
        theme: ShareTheme.world,
        max: story ? 15 : 6,
        stamps: [
          for (final c in passport.countries)
            ShareStamp(c.country.name, emoji: c.country.flag),
        ],
      ),
      stats: [
        ShareStat('$n', n == 1 ? 'Country' : 'Countries'),
        ShareStat('$continents', continents == 1 ? 'Continent' : 'Continents'),
        ShareStat('$things', 'Tastes & makes'),
      ],
    );
  }
}
