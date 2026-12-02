import 'package:flutter/material.dart';

import '../../models/my_garden.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/my_garden_service.dart';
import '../../services/share_studio_service.dart';
import '../../theme/app_colors.dart';
import 'garden_sheets.dart';
import '../../widgets/share_kit.dart';

/// The words that go with the card when it is shared.
String gardenShareText(MyGarden garden, {String appName = 'TriJar'}) {
  final growing = garden.growing.length;
  final parts = [
    growing == 1 ? '1 plant growing' : '$growing plants growing',
    for (final (plant, moment, _) in garden.milestones().take(2))
      '${moment.firstLabel.toLowerCase()} from my ${plant.name}',
  ];
  return 'My garden: ${parts.join(', ')}. Made with $appName.';
}

/// Preview and share My Garden as a story or square card.
class MyGardenSharePage extends StatefulWidget {
  final ShareStudioService service;
  final ShareBrandingConfig branding;
  const MyGardenSharePage({
    super.key,
    this.service = const ShareStudioService(),
    this.branding = const ShareBrandingConfig(),
  });

  @override
  State<MyGardenSharePage> createState() => _MyGardenSharePageState();
}

class _MyGardenSharePageState extends State<MyGardenSharePage> {
  final boundary = GlobalKey();
  ShareCardFormat format = ShareCardFormat.story;
  MyGarden? garden;
  bool sharing = false;

  @override
  void initState() {
    super.initState();
    MyGardenService.load().then((value) {
      if (mounted) setState(() => garden = value);
    });
  }

  Future<void> _share() async {
    final current = garden;
    if (current == null) return;
    setState(() => sharing = true);
    try {
      // Let photos finish loading before capturing.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await widget.service.shareCard(
        boundaryKey: boundary,
        text: gardenShareText(current, appName: widget.branding.appName),
        origin: box.localToGlobal(Offset.zero) & box.size,
        fileName: 'my-garden.png',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to share your garden. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Share My Garden')),
    body: SafeArea(
      child: garden == null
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
                        : (values) => setState(() => format = values.single),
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
                        child: MyGardenShareCard(
                          garden: garden!,
                          format: format,
                          branding: widget.branding,
                        ),
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Only shared when you tap Share.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    key: const ValueKey('garden-share-action'),
                    onPressed: sharing ? null : _share,
                    icon: const Icon(Icons.ios_share),
                    label: Text(sharing ? 'Preparing…' : 'Share'),
                  ),
                ),
              ],
            ),
    ),
  );
}

/// A garden card worth posting: your photos, or a garden of pots with one
/// plant for each you grow, and what your garden has given you.
class MyGardenShareCard extends StatelessWidget {
  final MyGarden garden;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;

  const MyGardenShareCard({
    super.key,
    required this.garden,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  static final theme = themeFor(const Color(0xFF2F6F3E), Icons.yard_outlined);

  @override
  Widget build(BuildContext context) {
    final growing = garden.growing;
    final n = growing.length;
    final kinds = garden.typeCounts().keys.where((k) => k != 'Other').length;
    final firsts = garden.milestones().length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: theme,
      title: 'My Garden',
      subtitle: 'What I grow and how it is doing',
      ringTitle: n == 1 ? '1 plant growing' : '$n plants growing',
      ringDetail: firsts == 0
          ? null
          : '$firsts ${firsts == 1 ? 'first' : 'firsts'}: sprouts, flowers and harvests',
      hero: (story) {
        final photos = garden.recentPhotos(limit: story ? 3 : 2);
        if (photos.isEmpty) {
          return GardenSceneHero(
            plants: n,
            names: [for (final p in growing.take(story ? 6 : 3)) p.name],
            theme: theme,
          );
        }
        return Row(
          children: [
            for (final (i, id) in photos.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => GardenPhoto(
                    photoId: id,
                    size: c.maxWidth,
                    height: c.maxHeight,
                    radius: 14,
                  ),
                ),
              ),
            ],
          ],
        );
      },
      stats: [
        ShareStat('$n', 'Growing'),
        ShareStat('$kinds', kinds == 1 ? 'Kind' : 'Kinds'),
        ShareStat('$firsts', firsts == 1 ? 'First' : 'Firsts'),
      ],
    );
  }
}
