import 'package:flutter/material.dart';

import '../../models/night_sky.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/sky_service.dart';
import '../../widgets/card_share_page.dart';
import 'night_sky_page.dart';
import 'sky_detail_page.dart';

/// What you've seen in the sky, ready for a card.
class SkyLog {
  final SkyAtlas atlas;
  final Set<String> seen;
  final Map<String, SkySighting> sightings;
  const SkyLog(this.atlas, this.seen, this.sightings);

  /// Most recent first.
  List<(SkySight, SkySighting?)> get latest {
    final list = [
      for (final s in atlas.sights)
        if (seen.contains(s.id)) (s, sightings[s.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'UPLYFA'}) {
    final n = seen.length;
    return "I've spotted $n ${n == 1 ? 'thing' : 'things'} in the night sky. "
        'Made with $appName.';
  }
}

class SkyLogCard extends StatelessWidget {
  final SkyLog log;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const SkyLogCard({
    super.key,
    required this.log,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = log.seen.length;
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.nightlight_outlined,
      label: 'My Night Sky',
      colors: const [Color(0xFF1B2440), Color(0xFF3B3F78)],
      ink: Colors.white,
      accent: const Color(0xFFF4EBC8),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            n == 0 ? 'Looking up' : '$n ${n == 1 ? 'sight' : 'sights'} seen',
            style: style(story ? 36 : 28, weight: FontWeight.w900),
          ),
        ),
        Text('in the night sky over India', style: style(14)),
        SizedBox(height: story ? 22 : 10),
        for (final (sight, s) in log.latest.take(story ? 8 : 3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  SkyTile.iconFor(sight.kind),
                  size: 16,
                  color: const Color(0xFFF4EBC8),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sight.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(14, weight: FontWeight.w700),
                  ),
                ),
                if (s != null) Text(skyDate(s.at), style: style(11)),
              ],
            ),
          ),
      ],
    );
  }
}
