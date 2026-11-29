import 'package:flutter/material.dart';

import '../../models/bird.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/bird_service.dart';
import '../../widgets/share_kit.dart';

/// The birds you've spotted, ready for a card.
class BirdList {
  final BirdAtlas atlas;
  final Set<String> seen;
  final Map<String, BirdSighting> sightings;
  const BirdList(this.atlas, this.seen, this.sightings);

  Set<String> get habitats => {
    for (final b in atlas.birds)
      if (seen.contains(b.id)) b.group,
  };

  /// Most recent first.
  List<(Bird, BirdSighting?)> get latest {
    final list = [
      for (final b in atlas.birds)
        if (seen.contains(b.id)) (b, sightings[b.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'UPLYFA'}) {
    final n = seen.length;
    return "I've spotted $n ${n == 1 ? 'bird' : 'birds'} of India. "
        'Made with $appName.';
  }
}

/// The card: a sky full of birds, one for each bird you've spotted.
class BirdListCard extends StatelessWidget {
  final BirdList list;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const BirdListCard({
    super.key,
    required this.list,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = list.seen.length;
    final habitats = list.habitats.length;
    final special = list.atlas.birds
        .where((b) => list.seen.contains(b.id) && b.rarity != 'Common')
        .length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.birds,
      title: 'My Bird List',
      subtitle: 'Birds I have spotted across India',
      ratio: list.atlas.birds.isEmpty ? 0 : n / list.atlas.birds.length,
      ringTitle: n == 0
          ? 'Ready to look up'
          : '$n ${n == 1 ? 'bird' : 'birds'} spotted',
      ringDetail: n == 0
          ? null
          : 'in $habitats ${habitats == 1 ? 'habitat' : 'habitats'}',
      hero: (story) => MeadowHero(
        birds: n,
        theme: ShareTheme.birds,
        names: [for (final (b, _) in list.latest.take(story ? 6 : 3)) b.name],
      ),
      stats: [
        ShareStat('$n', n == 1 ? 'Bird' : 'Birds'),
        ShareStat('$habitats', habitats == 1 ? 'Habitat' : 'Habitats'),
        ShareStat('$special', 'Special finds'),
      ],
    );
  }
}
