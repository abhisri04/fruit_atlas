import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../models/spice.dart';
import '../../services/spice_service.dart';
import '../../widgets/share_kit.dart';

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

/// The card: a stamp for every spice, with the flag of where it first grew.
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
    final origins = rack.origins.length;
    final blends = rack.atlas.blends
        .where((b) => rack.used.contains(b.id))
        .length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.spices,
      title: 'My Spice Journey',
      subtitle: 'Spices from around the world in my kitchen',
      ratio: rack.atlas.all.isEmpty ? 0 : n / rack.atlas.all.length,
      ringTitle: n == 0
          ? 'Ready to cook'
          : '$n ${n == 1 ? 'spice' : 'spices'} cooked with',
      ringDetail: n == 0
          ? null
          : 'first grown in $origins ${origins == 1 ? 'country' : 'countries'}',
      hero: (story) => StampBoard(
        theme: ShareTheme.spices,
        max: story ? 12 : 6,
        stamps: [
          for (final (s, _) in rack.latest)
            ShareStamp(
              s.local.isEmpty ? s.name : s.local,
              emoji: rack.atlas.country(s.native.first).flag,
            ),
        ],
      ),
      stats: [
        ShareStat('${n - blends}', n - blends == 1 ? 'Spice' : 'Spices'),
        ShareStat('$blends', blends == 1 ? 'Blend' : 'Blends'),
        ShareStat('$origins', origins == 1 ? 'Country' : 'Countries'),
      ],
    );
  }
}
