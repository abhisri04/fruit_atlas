import 'package:flutter/material.dart';

import '../../models/brew.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/brew_service.dart';
import '../../widgets/share_kit.dart';

/// What you've tried, ready for a card.
class BrewMap {
  final BrewAtlas atlas;
  final Set<String> tried;
  final Map<String, BrewTasting> tastings;
  const BrewMap(this.atlas, this.tried, this.tastings);

  Set<String> get origins => atlas.originCountries(tried);
  int get teas =>
      atlas.brews.where((b) => b.isTea && tried.contains(b.id)).length;
  int get coffees => tried.length - teas;

  /// Most recent first.
  List<(Brew, BrewTasting?)> get latest {
    final list = [
      for (final b in atlas.brews)
        if (tried.contains(b.id)) (b, tastings[b.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'UPLYFA'}) {
    final c = origins.length;
    return "I've tried $teas ${teas == 1 ? 'tea' : 'teas'} and $coffees "
        '${coffees == 1 ? 'coffee' : 'coffees'} from $c '
        '${c == 1 ? 'country' : 'countries'}. Made with $appName.';
  }
}

/// The card: a stamp for every cup, with the flag of where it's from.
class BrewMapCard extends StatelessWidget {
  final BrewMap map;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const BrewMapCard({
    super.key,
    required this.map,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = map.tried.length;
    final origins = map.origins.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.brews,
      title: 'My Tea & Coffee Map',
      subtitle: 'Cups I have tried from around the world',
      ratio: map.atlas.brews.isEmpty ? 0 : n / map.atlas.brews.length,
      ringTitle: n == 0
          ? 'Ready for a first cup'
          : '$n ${n == 1 ? 'cup' : 'cups'} tried',
      ringDetail: n == 0
          ? null
          : 'from $origins ${origins == 1 ? 'country' : 'countries'}',
      hero: (story) => StampBoard(
        theme: ShareTheme.brews,
        max: story ? 12 : 6,
        stamps: [
          for (final (b, _) in map.latest)
            ShareStamp(b.name, emoji: map.atlas.country(b.country).flag),
        ],
      ),
      stats: [
        ShareStat('${map.teas}', map.teas == 1 ? 'Tea' : 'Teas'),
        ShareStat('${map.coffees}', map.coffees == 1 ? 'Coffee' : 'Coffees'),
        ShareStat('$origins', origins == 1 ? 'Country' : 'Countries'),
      ],
    );
  }
}
