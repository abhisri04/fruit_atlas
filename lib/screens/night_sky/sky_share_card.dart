import 'package:flutter/material.dart';

import '../../models/night_sky.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/sky_service.dart';
import '../../widgets/share_kit.dart';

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

  String shareText({String appName = 'TriJar'}) {
    final n = seen.length;
    return "I've spotted $n ${n == 1 ? 'thing' : 'things'} in the night sky. "
        'Made with $appName.';
  }
}

/// The card: a starry sky with a bright star for every sight you've seen.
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
    int count(String kind) => log.atlas.sights
        .where((s) => log.seen.contains(s.id) && s.kind == kind)
        .length;
    final shapes = count('Constellations');
    final planets = count('Planets');
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.sky,
      title: 'My Night Sky',
      subtitle: 'What I have seen above India',
      ratio: log.atlas.sights.isEmpty ? 0 : n / log.atlas.sights.length,
      ringTitle: n == 0
          ? 'Looking up'
          : '$n ${n == 1 ? 'sight' : 'sights'} seen',
      hero: (story) => StarfieldHero(
        seen: n,
        theme: ShareTheme.sky,
        names: [for (final (s, _) in log.latest.take(story ? 6 : 3)) s.name],
      ),
      stats: [
        ShareStat('$n', n == 1 ? 'Sight' : 'Sights'),
        ShareStat('$planets', planets == 1 ? 'Planet' : 'Planets'),
        ShareStat('$shapes', shapes == 1 ? 'Constellation' : 'Constellations'),
      ],
    );
  }
}
