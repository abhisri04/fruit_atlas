import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../models/world_country.dart';
import '../../services/world_passport_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/empty_state.dart';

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

/// The world passport as a card: count, continents and every flag.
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
  Widget build(BuildContext context) => LifeCardFrame(
    format: format,
    branding: branding,
    icon: Icons.public,
    label: 'My World Passport',
    colors: const [Color(0xFFE9F2FF), Color(0xFFDDEFE6)],
    ink: const Color(0xFF13294B),
    accent: const Color(0xFF2B5DA8),
    children: (story, style) => [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          '${passport.count} ${passport.count == 1 ? 'country' : 'countries'}',
          style: style(story ? 40 : 30, weight: FontWeight.w900),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'on ${passport.continents.length} '
        '${passport.continents.length == 1 ? 'continent' : 'continents'}, '
        'tasted, made and visited',
        style: style(14),
      ),
      SizedBox(height: story ? 24 : 12),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final c in passport.countries.take(story ? 40 : 16))
            Text(
              c.country.flag,
              style: TextStyle(inherit: false, fontSize: story ? 30 : 22),
            ),
        ],
      ),
      if (story) ...[
        const SizedBox(height: 20),
        for (final continent in WorldCountry.continents)
          if (passport.countries.any((c) => c.country.continent == continent))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '$continent · ${passport.countries.where((c) => c.country.continent == continent).length}',
                style: style(14, weight: FontWeight.w700),
              ),
            ),
      ],
    ],
  );
}
