import 'package:flutter/material.dart';

import '../../models/heritage_site.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/heritage_service.dart';
import '../../widgets/card_share_page.dart';
import 'heritage_detail_page.dart';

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

  String shareText({String appName = 'UPLYFA'}) =>
      "I've seen ${seen.length} of India's ${atlas.sites.length} World "
      'Heritage Sites. Made with $appName.';
}

class HeritageTrailCard extends StatelessWidget {
  final HeritageTrail trail;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const HeritageTrailCard({
    super.key,
    required this.trail,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = trail.seen.length;
    final total = trail.atlas.sites.length;
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.account_balance_outlined,
      label: 'My Heritage Trail',
      colors: const [Color(0xFFFBEEDC), Color(0xFFF3D7C2)],
      ink: const Color(0xFF3B2414),
      accent: const Color(0xFFB5652B),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$n of $total',
            style: style(story ? 44 : 32, weight: FontWeight.w900),
          ),
        ),
        Text(
          "of India's World Heritage Sites, across ${trail.states.length} "
          '${trail.states.length == 1 ? 'state' : 'states'}',
          style: style(14),
        ),
        SizedBox(height: story ? 14 : 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : n / total,
            minHeight: 8,
            backgroundColor: const Color(0x33B5652B),
            color: const Color(0xFFB5652B),
          ),
        ),
        SizedBox(height: story ? 22 : 10),
        for (final (site, v) in trail.latest.take(story ? 7 : 3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: Color(0xFFB5652B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    site.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(14, weight: FontWeight.w700),
                  ),
                ),
                if (v != null) Text(heritageDate(v.at), style: style(11)),
              ],
            ),
          ),
      ],
    );
  }
}
