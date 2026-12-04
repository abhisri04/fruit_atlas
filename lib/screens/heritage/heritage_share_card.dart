import 'package:flutter/material.dart';

import '../../models/heritage_site.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/heritage_service.dart';
import '../../services/india_map_repository.dart';
import '../../widgets/share_kit.dart';

/// The sites you've seen, ready for a card.
class HeritageTrail {
  final HeritageAtlas atlas;
  final Set<String> seen;
  final Map<String, HeritageVisit> visits;
  const HeritageTrail(this.atlas, this.seen, this.visits);

  Set<String> get states => {
    for (final s in atlas.sites)
      if (seen.contains(s.id)) ...s.states,
  };

  /// Most recent first.
  List<(HeritageSite, HeritageVisit?)> get latest {
    final list = [
      for (final s in atlas.sites)
        if (seen.contains(s.id)) (s, visits[s.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'TriJar'}) =>
      "I've seen ${seen.length} of India's ${atlas.sites.length} World "
      'Heritage Sites. Made with $appName.';
}

/// The card: India's map with every state where you've seen a site.
class HeritageTrailCard extends StatelessWidget {
  final HeritageTrail trail;
  final List<IndiaMapRegion> regions;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const HeritageTrailCard({
    super.key,
    required this.trail,
    this.regions = const [],
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = trail.seen.length;
    final total = trail.atlas.sites.length;
    final states = trail.states.length;
    final nature = trail.atlas.sites
        .where((s) => trail.seen.contains(s.id) && s.kind != 'Cultural')
        .length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.heritage,
      title: 'My Heritage Trail',
      subtitle: "India's UNESCO World Heritage Sites I have seen",
      ratio: total == 0 ? 0 : n / total,
      ringTitle: '$n of $total',
      ringDetail: 'across $states ${states == 1 ? 'state' : 'states'}',
      hero: (story) => regions.isEmpty
          ? StampBoard(
              theme: ShareTheme.heritage,
              max: story ? 12 : 6,
              stamps: [
                for (final (s, _) in trail.latest)
                  ShareStamp(s.name, icon: Icons.account_balance_outlined),
              ],
            )
          : IndiaStatesHero(
              regions: regions,
              states: trail.states,
              theme: ShareTheme.heritage,
            ),
      stats: [
        ShareStat('$n', n == 1 ? 'Site seen' : 'Sites seen'),
        ShareStat('$states', states == 1 ? 'State' : 'States'),
        ShareStat('$nature', nature == 1 ? 'Wild place' : 'Wild places'),
      ],
    );
  }
}
