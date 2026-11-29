import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../models/spice.dart';
import '../../services/spice_service.dart';
import '../../widgets/card_share_page.dart';
import 'spice_detail_page.dart';

/// The spices you've cooked with, ready for a card.
class SpiceRack {
  final SpiceAtlas atlas;
  final Set<String> used;
  final Map<String, SpiceUse> uses;
  const SpiceRack(this.atlas, this.used, this.uses);

  Set<String> get origins => atlas.originCountries(used);

  /// Most recent first.
  List<(Spice, SpiceUse?)> get latest {
    final list = [
      for (final s in atlas.all)
        if (used.contains(s.id)) (s, uses[s.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'UPLYFA'}) {
    final n = used.length;
    final c = origins.length;
    return "I've cooked with $n ${n == 1 ? 'spice' : 'spices'} from $c "
        '${c == 1 ? 'country' : 'countries'}. Made with $appName.';
  }
}

class SpiceRackCard extends StatelessWidget {
  final SpiceRack rack;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const SpiceRackCard({
    super.key,
    required this.rack,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final n = rack.used.length;
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.local_fire_department_outlined,
      label: 'My Spice Journey',
      colors: const [Color(0xFFFFF0DC), Color(0xFFF6C9A4)],
      ink: const Color(0xFF3B1D0C),
      accent: const Color(0xFFB4532A),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            n == 0
                ? 'Ready to cook'
                : '$n ${n == 1 ? 'spice' : 'spices'} cooked with',
            style: style(story ? 34 : 26, weight: FontWeight.w900),
          ),
        ),
        if (n > 0)
          Text(
            'from ${rack.origins.length} '
            '${rack.origins.length == 1 ? 'country' : 'countries'}',
            style: style(14),
          ),
        SizedBox(height: story ? 18 : 8),
        Wrap(
          spacing: 6,
          children: [
            for (final c in rack.origins.take(story ? 20 : 10))
              Text(
                rack.atlas.country(c).flag,
                style: TextStyle(inherit: false, fontSize: story ? 26 : 20),
              ),
          ],
        ),
        SizedBox(height: story ? 18 : 8),
        for (final (spice, u) in rack.latest.take(story ? 6 : 2))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.spa_outlined,
                  size: 16,
                  color: Color(0xFFB4532A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    u?.note?.isNotEmpty == true
                        ? '${spice.name} · ${u!.note}'
                        : spice.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(14, weight: FontWeight.w700),
                  ),
                ),
                if (u != null) Text(spiceDate(u.at), style: style(11)),
              ],
            ),
          ),
      ],
    );
  }
}
