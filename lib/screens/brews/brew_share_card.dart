import 'package:flutter/material.dart';

import '../../models/brew.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/brew_service.dart';
import '../../widgets/card_share_page.dart';
import 'brew_detail_page.dart';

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
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.emoji_food_beverage_outlined,
      label: 'My Tea & Coffee Map',
      colors: const [Color(0xFFF6EFE3), Color(0xFFE3EFD9)],
      ink: const Color(0xFF2F2217),
      accent: const Color(0xFF6F4E37),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            n == 0
                ? 'Ready for a first cup'
                : '$n ${n == 1 ? 'cup' : 'cups'} tried',
            style: style(story ? 36 : 28, weight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 6),
        if (n > 0)
          Text(
            '${map.teas} ${map.teas == 1 ? 'tea' : 'teas'} · ${map.coffees} '
            '${map.coffees == 1 ? 'coffee' : 'coffees'} · from '
            '${map.origins.length} '
            '${map.origins.length == 1 ? 'country' : 'countries'}',
            style: style(14),
          ),
        SizedBox(height: story ? 20 : 10),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final c in map.origins.take(story ? 24 : 12))
              Text(
                map.atlas.country(c).flag,
                style: TextStyle(inherit: false, fontSize: story ? 26 : 20),
              ),
          ],
        ),
        SizedBox(height: story ? 22 : 10),
        for (final (brew, t) in map.latest.take(story ? 5 : 2))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  brew.isTea
                      ? Icons.emoji_food_beverage_outlined
                      : Icons.coffee_outlined,
                  size: 16,
                  color: const Color(0xFF6F4E37),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t?.note?.isNotEmpty == true
                        ? '${brew.name} · ${t!.note}'
                        : brew.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(14, weight: FontWeight.w700),
                  ),
                ),
                if (t != null) Text(brewDate(t.at), style: style(11)),
              ],
            ),
          ),
      ],
    );
  }
}
