import 'package:flutter/material.dart';

import '../../models/mixed_drink.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/drink_mix_service.dart';
import '../../services/share_studio_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/share_kit.dart';

/// What you've mixed, ready for a card.
class MixBook {
  final DrinkBook book;
  final Set<String> made;
  final Map<String, DrinkMade> records;
  const MixBook(this.book, this.made, this.records);

  Set<String> get origins => book.originCountries(made);
  int get mocktails =>
      book.drinks.where((d) => made.contains(d.id) && !d.isCocktail).length;
  int get cocktails =>
      book.drinks.where((d) => made.contains(d.id) && d.isCocktail).length;

  /// Most recent first.
  List<(MixedDrink, DrinkMade?)> get latest {
    final list = [
      for (final d in book.drinks)
        if (made.contains(d.id)) (d, records[d.id]),
    ];
    list.sort(
      (a, b) =>
          (b.$2?.at ?? DateTime(2000)).compareTo(a.$2?.at ?? DateTime(2000)),
    );
    return list;
  }

  String shareText({String appName = 'TriJar'}) {
    final n = made.length;
    final c = origins.length;
    return "I've mixed $n ${n == 1 ? 'drink' : 'drinks'} from "
        '$c ${c == 1 ? 'country' : 'countries'} at home. Made with $appName.';
  }
}

/// Preview and share "My mix book".
class MixSharePage extends StatefulWidget {
  final ShareStudioService service;
  final ShareBrandingConfig branding;
  const MixSharePage({
    super.key,
    this.service = const ShareStudioService(),
    this.branding = const ShareBrandingConfig(),
  });

  @override
  State<MixSharePage> createState() => _MixSharePageState();
}

class _MixSharePageState extends State<MixSharePage> {
  final boundary = GlobalKey();
  ShareCardFormat format = ShareCardFormat.story;
  MixBook? book;
  bool sharing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final b = MixBook(
      await DrinkMixService.book(),
      await DrinkMixService.madeIds(),
      await DrinkMixService.made(),
    );
    if (mounted) setState(() => book = b);
  }

  Future<void> _share() async {
    final b = book;
    if (b == null) return;
    setState(() => sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await widget.service.shareCard(
        boundaryKey: boundary,
        text: b.shareText(appName: widget.branding.appName),
        origin: box.localToGlobal(Offset.zero) & box.size,
        fileName: 'my-mix-book.png',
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
    appBar: AppBar(title: const Text('Share my mix book')),
    body: SafeArea(
      child: book == null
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
                        child: MixBookCard(
                          book: book!,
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
                    key: const ValueKey('mix-share-action'),
                    onPressed: sharing || book!.made.isEmpty ? null : _share,
                    icon: const Icon(Icons.ios_share),
                    label: Text(
                      book!.made.isEmpty
                          ? 'Make a drink to share'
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

/// The card: a stamp for every drink you've made, with where it's from.
class MixBookCard extends StatelessWidget {
  final MixBook book;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const MixBookCard({
    super.key,
    required this.book,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final p = book;
    final n = p.made.length;
    final origins = p.origins.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.drinks,
      title: 'My Mix Book',
      subtitle: 'Drinks I have made at home',
      ratio: p.book.drinks.isEmpty ? 0 : n / p.book.drinks.length,
      ringTitle: n == 0
          ? 'Ready to mix'
          : '$n ${n == 1 ? 'drink' : 'drinks'} made',
      ringDetail: n == 0
          ? null
          : 'recipes from $origins ${origins == 1 ? 'country' : 'countries'}',
      hero: (story) => StampBoard(
        theme: ShareTheme.drinks,
        max: story ? 12 : 6,
        stamps: [
          for (final (d, _) in p.latest)
            ShareStamp(d.name, emoji: p.book.country(d.country).flag),
        ],
      ),
      stats: [
        ShareStat('$n', n == 1 ? 'Drink made' : 'Drinks made'),
        ShareStat(
          '${p.mocktails}',
          p.mocktails == 1 ? 'Mocktail' : 'Mocktails',
        ),
        ShareStat('$origins', origins == 1 ? 'Country' : 'Countries'),
      ],
    );
  }
}
