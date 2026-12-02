import 'package:flutter/material.dart';

import '../../models/nut.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/nut_service.dart';
import '../../services/share_studio_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/share_kit.dart';

/// What you've tasted, ready for a card.
class NutPassport {
  final NutAtlas atlas;
  final Set<String> tried;
  final Map<String, NutTasting> tastings;
  const NutPassport(this.atlas, this.tried, this.tastings);

  Set<String> get origins => atlas.originCountries(tried);
  Set<String> get continents => {
    for (final c in origins) atlas.country(c).continent,
  };

  /// Most recent first.
  List<(Nut, NutTasting?)> get latest {
    final list = [
      for (final n in atlas.nuts)
        if (tried.contains(n.id)) (n, tastings[n.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'TriJar'}) {
    final n = tried.length;
    final c = origins.length;
    return "I've tasted $n ${n == 1 ? 'nut' : 'nuts'} from "
        '$c ${c == 1 ? 'country' : 'countries'}. Made with $appName.';
  }
}

/// Preview and share "My nut passport".
class NutSharePage extends StatefulWidget {
  final ShareStudioService service;
  final ShareBrandingConfig branding;
  const NutSharePage({
    super.key,
    this.service = const ShareStudioService(),
    this.branding = const ShareBrandingConfig(),
  });

  @override
  State<NutSharePage> createState() => _NutSharePageState();
}

class _NutSharePageState extends State<NutSharePage> {
  final boundary = GlobalKey();
  ShareCardFormat format = ShareCardFormat.story;
  NutPassport? passport;
  bool sharing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = NutPassport(
      await NutService.atlas(),
      await NutService.triedIds(),
      await NutService.tastings(),
    );
    if (mounted) setState(() => passport = p);
  }

  Future<void> _share() async {
    final p = passport;
    if (p == null) return;
    setState(() => sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await widget.service.shareCard(
        boundaryKey: boundary,
        text: p.shareText(appName: widget.branding.appName),
        origin: box.localToGlobal(Offset.zero) & box.size,
        fileName: 'my-nut-passport.png',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to share. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Share my nut passport')),
    body: SafeArea(
      child: passport == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SegmentedButton<ShareCardFormat>(
                    segments: [
                      for (final value in ShareCardFormat.values)
                        ButtonSegment(value: value, label: Text(value.label)),
                    ],
                    selected: {format},
                    onSelectionChanged: sharing
                        ? null
                        : (v) => setState(() => format = v.single),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: RepaintBoundary(
                        key: boundary,
                        child: NutPassportCard(
                          passport: passport!,
                          format: format,
                          branding: widget.branding,
                        ),
                      ),
                    ),
                  ),
                ),
                const Text(
                  'Only shared when you tap Share.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    key: const ValueKey('nut-share-action'),
                    onPressed: sharing || passport!.tried.isEmpty
                        ? null
                        : _share,
                    icon: const Icon(Icons.ios_share),
                    label: Text(
                      passport!.tried.isEmpty
                          ? 'Taste a nut to share'
                          : sharing
                          ? 'Preparing…'
                          : 'Share',
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}

/// The card: nut stamps from every country you've tasted from.
class NutPassportCard extends StatelessWidget {
  final NutPassport passport;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const NutPassportCard({
    super.key,
    required this.passport,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final p = passport;
    final n = p.tried.length;
    final origins = p.origins.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.nuts,
      title: 'My Nut Passport',
      subtitle: 'Nuts I have tasted from around the world',
      ratio: p.atlas.nuts.isEmpty ? 0 : n / p.atlas.nuts.length,
      ringTitle: n == 0
          ? 'Ready to taste the world'
          : '$n ${n == 1 ? 'nut' : 'nuts'} tasted',
      ringDetail: n == 0
          ? null
          : 'from $origins ${origins == 1 ? 'country' : 'countries'}',
      hero: (story) => StampBoard(
        theme: ShareTheme.nuts,
        max: story ? 12 : 6,
        stamps: [
          for (final (nut, _) in p.latest)
            ShareStamp(nut.name, emoji: p.atlas.country(nut.native.first).flag),
        ],
      ),
      stats: [
        ShareStat('$n', n == 1 ? 'Nut tasted' : 'Nuts tasted'),
        ShareStat('$origins', origins == 1 ? 'Country' : 'Countries'),
        ShareStat(
          '${p.continents.length}',
          p.continents.length == 1 ? 'Continent' : 'Continents',
        ),
      ],
    );
  }
}
