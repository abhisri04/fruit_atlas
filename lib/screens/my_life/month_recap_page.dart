import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../services/life_memories.dart';
import '../../services/life_timeline_service.dart';
import '../../services/log_photo_service.dart';
import '../../services/world_passport_service.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/share_kit.dart';

/// A month of your life as a card: how much you did, your firsts, new
/// countries and your photos.
class MonthRecapPage extends StatefulWidget {
  final int? year;
  final int? month;
  final LifeTimelineService? service;
  const MonthRecapPage({super.key, this.year, this.month, this.service});

  @override
  State<MonthRecapPage> createState() => _MonthRecapPageState();
}

class _MonthRecapPageState extends State<MonthRecapPage> {
  late final service = widget.service ?? LifeTimelineService();
  List<LifeMoment>? moments;
  WorldPassport? passport;
  (int, int)? selected;
  List<Uint8List> photos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await service.load();
    final p = await WorldPassportService.load();
    final months = LifeMemories.months(m);
    final wanted = widget.year != null && widget.month != null
        ? (widget.year!, widget.month!)
        : null;
    if (!mounted) return;
    setState(() {
      moments = m;
      passport = p;
      selected = months.contains(wanted)
          ? wanted
          : months.isEmpty
          ? null
          : months.first;
    });
    await _loadPhotos();
  }

  MonthRecap? get recap {
    final m = moments;
    final s = selected;
    if (m == null || s == null) return null;
    return LifeMemories.recap(
      m,
      s.$1,
      s.$2,
      newCountries: passport?.newIn(s.$1, s.$2).length ?? 0,
    );
  }

  Future<void> _loadPhotos() async {
    final r = recap;
    if (r == null) return;
    final bytes = <Uint8List>[];
    for (final m in r.withPhotos.take(3)) {
      if (await LogPhotoService.photo(m.reference) case final b?) bytes.add(b);
    }
    if (mounted) setState(() => photos = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final m = moments;
    if (m == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final r = recap;
    if (r == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Monthly recap')),
        body: const EmptyState(
          icon: Icons.calendar_month_outlined,
          title: 'No recap yet',
          message: 'Log anything this month and your first recap appears here.',
        ),
      );
    }
    final months = LifeMemories.months(m);
    return CardSharePage(
      title: 'Monthly recap',
      fileName: 'my-${r.title.toLowerCase().replaceAll(' ', '-')}.png',
      shareText: r.shareText(),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: DropdownButton<(int, int)>(
          key: const ValueKey('recap-month'),
          isExpanded: true,
          value: selected,
          items: [
            for (final (y, mo) in months)
              DropdownMenuItem(
                value: (y, mo),
                child: Text('${monthNames[mo - 1]} $y'),
              ),
          ],
          onChanged: (v) {
            setState(() {
              selected = v;
              photos = [];
            });
            _loadPhotos();
          },
        ),
      ),
      card: (format, branding) => MonthRecapCard(
        recap: r,
        photos: photos,
        format: format,
        branding: branding,
      ),
    );
  }
}

/// The recap card: your photos (or your highlights) and the month in numbers.
class MonthRecapCard extends StatelessWidget {
  final MonthRecap recap;
  final List<Uint8List> photos;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const MonthRecapCard({
    super.key,
    required this.recap,
    this.photos = const [],
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final r = recap;
    final n = r.moments.length;
    return VisualShareCard(
      format: format,
      branding: branding,
      theme: ShareTheme.recap,
      title: 'My ${r.title}',
      subtitle: 'A month of my life',
      ringTitle: '$n ${n == 1 ? 'moment' : 'moments'}',
      ringDetail: r.sections.isEmpty
          ? null
          : 'Most of all: ${r.sections.first.$1}',
      hero: (story) => photos.isNotEmpty
          ? PhotoCollage(photos: photos)
          : StampBoard(
              theme: ShareTheme.recap,
              max: story ? 9 : 4,
              stamps: [
                for (final m in r.highlights)
                  ShareStamp(
                    m.title,
                    icon: m.first ? Icons.star_rounded : Icons.check_circle,
                  ),
              ],
            ),
      stats: [
        ShareStat('$n', n == 1 ? 'Moment' : 'Moments'),
        ShareStat('${r.firsts}', r.firsts == 1 ? 'First' : 'Firsts'),
        ShareStat(
          '${r.newCountries}',
          r.newCountries == 1 ? 'New country' : 'New countries',
        ),
      ],
    );
  }
}
