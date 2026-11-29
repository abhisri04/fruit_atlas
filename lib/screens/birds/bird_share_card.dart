import 'package:flutter/material.dart';

import '../../models/bird.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/bird_service.dart';
import '../../widgets/card_share_page.dart';
import 'bird_detail_page.dart';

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
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.flutter_dash,
      label: 'My Bird List',
      colors: const [Color(0xFFE8F4EC), Color(0xFFDCEBF5)],
      ink: const Color(0xFF15302A),
      accent: const Color(0xFF3E8E5A),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            n == 0
                ? 'Ready to look up'
                : '$n ${n == 1 ? 'bird' : 'birds'} spotted',
            style: style(story ? 36 : 28, weight: FontWeight.w900),
          ),
        ),
        if (n > 0)
          Text(
            'in ${list.habitats.length} '
            '${list.habitats.length == 1 ? 'habitat' : 'habitats'} across India',
            style: style(14),
          ),
        SizedBox(height: story ? 22 : 10),
        for (final (bird, s) in list.latest.take(story ? 8 : 3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.flutter_dash,
                  size: 16,
                  color: Color(0xFF3E8E5A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${bird.name} · ${bird.local}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(14, weight: FontWeight.w700),
                  ),
                ),
                if (s != null) Text(birdDate(s.at), style: style(11)),
              ],
            ),
          ),
      ],
    );
  }
}
