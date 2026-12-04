import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/life_memories.dart';
import '../../services/life_timeline_service.dart';
import '../../services/log_photo_service.dart';
import '../../services/year_review.dart';
import '../../theme/app_colors.dart';
import '../../widgets/challenge_icon.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/share_kit.dart';

const _short = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

/// Twelve bars, one per month, lit for the months you were out trying
/// things. Taller bars are busier months.
class MonthStrip extends StatelessWidget {
  final List<int> perMonth;
  final Color on;
  final Color off;
  final Color ink;
  final double height;
  const MonthStrip({
    super.key,
    required this.perMonth,
    required this.on,
    required this.off,
    required this.ink,
    this.height = 80,
  });

  @override
  Widget build(BuildContext context) {
    final top = perMonth.fold<int>(1, (a, b) => b > a ? b : a);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 12; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: perMonth[i] == 0
                        ? 6
                        : 8 + (height - 30) * perMonth[i] / top,
                    decoration: BoxDecoration(
                      color: perMonth[i] == 0 ? off : on,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _short[i],
                    style: TextStyle(
                      inherit: false,
                      fontFamily: 'Roboto',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// My year: the whole year of your life record, gently celebrated, with a
/// card to share.
class YearReviewPage extends StatefulWidget {
  final int? year;
  final LifeTimelineService? service;
  const YearReviewPage({super.key, this.year, this.service});

  @override
  State<YearReviewPage> createState() => _YearReviewPageState();
}

class _YearReviewPageState extends State<YearReviewPage> {
  late final service = widget.service ?? LifeTimelineService();
  List<int>? years;
  int? year;
  YearReview? review;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await service.load();
    final ys = YearReview.years(all);
    final pick = ys.contains(widget.year)
        ? widget.year
        : ys.isEmpty
        ? null
        : ys.first;
    final r = pick == null
        ? null
        : await YearReview.load(pick, service: service);
    if (!mounted) return;
    setState(() {
      years = ys;
      year = pick;
      review = r;
    });
  }

  Future<void> _pick(int y) async {
    final r = await YearReview.load(y, service: service);
    if (mounted) {
      setState(() {
        year = y;
        review = r;
      });
    }
  }

  Future<void> _share(YearReview r) async {
    final photos = <Uint8List>[];
    for (final m in r.withPhotos.take(4)) {
      if (await LogPhotoService.photo(m.reference) case final p?) photos.add(p);
    }
    if (!mounted) return;
    await openShareCard(
      context,
      title: 'Share my year',
      fileName: 'my-${r.year}.png',
      shareText: r.shareText(),
      empty: r.moments.isEmpty,
      emptyLabel: 'Nothing to share yet',
      card: (format, branding) => YearCard(
        review: r,
        photos: photos,
        format: format,
        branding: branding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = review;
    final ys = years;
    return Scaffold(
      appBar: AppBar(
        title: Text(year == null ? 'My year' : 'My $year'),
        actions: [
          if (r != null && r.moments.isNotEmpty)
            IconButton(
              key: const ValueKey('year-share'),
              tooltip: 'Share my year',
              icon: const Icon(Icons.ios_share),
              onPressed: () => _share(r),
            ),
        ],
      ),
      body: ys == null
          ? const Center(child: CircularProgressIndicator())
          : r == null
          ? const EmptyState(
              icon: Icons.auto_awesome,
              title: 'Your year starts here',
              message:
                  'Everything you taste, make, read and visit adds to your '
                  'year. Come back in December for your year in review.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (ys.length > 1)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final y in ys)
                        ChoiceChip(
                          key: ValueKey('year-$y'),
                          label: Text('$y'),
                          selected: y == year,
                          onSelected: (_) => _pick(y),
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                _hero(r),
                const SizedBox(height: 18),
                for (final line in r.highlights)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 18,
                          color: Color(0xFFB24A6E),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(line)),
                      ],
                    ),
                  ),
                if (r.firsts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Your year in firsts',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final m in r.firsts)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          challengeIcon(m.icon),
                          color: AppColors.primary,
                        ),
                        title: Text(
                          m.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'First in ${m.section} · '
                          '${m.date.day} ${monthNames[m.date.month - 1]}',
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('year-share-button'),
                  onPressed: () => _share(r),
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Share my year'),
                ),
              ],
            ),
    );
  }

  Widget _hero(YearReview r) {
    final t = ShareTheme.recap;
    Widget tile(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: t.ink,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 12, color: t.ink)),
        ],
      ),
    );
    return Container(
      key: const ValueKey('year-hero'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: t.background),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Text(
            '${r.moments.length} ${r.moments.length == 1 ? 'moment' : 'moments'}',
            key: const ValueKey('year-count'),
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: t.ink,
            ),
          ),
          Text('in ${r.year}', style: TextStyle(color: t.ink)),
          const SizedBox(height: 14),
          MonthStrip(
            perMonth: r.perMonth,
            on: t.accent,
            off: t.soft,
            ink: t.ink,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              tile('${r.firsts.length}', 'Firsts'),
              tile('${r.activeMonths}', 'Active months'),
              tile('${r.newCountries}', 'New countries'),
            ],
          ),
        ],
      ),
    );
  }
}

/// The year as a card: the month strip, your photos or firsts, and numbers.
class YearCard extends StatelessWidget {
  final YearReview review;
  final List<Uint8List> photos;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const YearCard({
    super.key,
    required this.review,
    this.photos = const [],
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final r = review;
    final n = r.moments.length;
    const t = ShareTheme.recap;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: t,
      title: 'My ${r.year}',
      subtitle: 'A year of trying new things',
      ringTitle: '$n ${n == 1 ? 'moment' : 'moments'}',
      ringDetail: r.sections.isEmpty
          ? null
          : 'Most of all: ${r.sections.first.$1}',
      hero: (story) => Column(
        children: [
          MonthStrip(
            perMonth: r.perMonth,
            on: t.accent,
            off: t.soft,
            ink: t.ink,
            height: story ? 90 : 60,
          ),
          SizedBox(height: story ? 12 : 6),
          Expanded(
            child: photos.isNotEmpty
                ? PhotoCollage(photos: photos)
                : StampBoard(
                    theme: t,
                    max: story ? 9 : 3,
                    stamps: [
                      for (final m in r.firsts.reversed)
                        ShareStamp(m.title, icon: Icons.star_rounded),
                    ],
                  ),
          ),
        ],
      ),
      stats: [
        ShareStat(
          '${r.firsts.length}',
          r.firsts.length == 1 ? 'First' : 'Firsts',
        ),
        ShareStat('${r.activeMonths}', 'Active months'),
        ShareStat(
          '${r.newCountries}',
          r.newCountries == 1 ? 'New country' : 'New countries',
        ),
      ],
    );
  }
}
