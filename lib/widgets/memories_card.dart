import 'package:flutter/material.dart';

import '../navigation/search_navigation.dart';
import '../screens/my_life/month_recap_page.dart';
import '../screens/my_life/year_review_page.dart';
import '../services/life_memories.dart';
import '../services/life_timeline_service.dart';
import '../services/progress_service.dart';
import '../services/year_review.dart';
import '../theme/app_colors.dart';

/// A gentle look back: "On this day" from earlier years, or, early in the
/// month, last month's recap. Shows nothing when there's nothing to show.
class MemoriesCard extends StatefulWidget {
  final LifeTimelineService? service;
  final DateTime? today;
  final EdgeInsets padding;

  /// How long to wait after Home has drawn before loading.
  final Duration startDelay;
  const MemoriesCard({
    super.key,
    this.service,
    this.today,
    this.padding = EdgeInsets.zero,
    this.startDelay = const Duration(milliseconds: 600),
  });

  @override
  State<MemoriesCard> createState() => _MemoriesCardState();
}

class _MemoriesCardState extends State<MemoriesCard> {
  late final service = widget.service ?? LifeTimelineService();
  List<LifeMoment> onThisDay = const [];
  (int, int)? recap;
  int? year;

  DateTime get today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // The full timeline needs the whole catalogue, which is slow to load.
      // Check the dates first, and only load it when there's something to
      // show, after Home has drawn.
      final events = await ProgressService.getActivityEvents();
      if (!LifeMemories.worthLoading(events, today)) return;
      await WidgetsBinding.instance.endOfFrame;
      if (widget.startDelay > Duration.zero) {
        await Future<void>.delayed(widget.startDelay);
      }
      if (!mounted) return;
      final moments = await service.load();
      if (!mounted) return;
      setState(() {
        onThisDay = LifeMemories.onThisDay(moments, today);
        recap = LifeMemories.recapToOffer(moments, today);
        year = YearReview.yearToOffer(moments, today);
      });
    } catch (e, s) {
      debugPrint('MemoriesCard failed: $e $s');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (onThisDay.isNotEmpty) return _onThisDay(context);
    if (year case final y?) return _year(context, y);
    if (recap case final r?) return _recap(context, r);
    return const SizedBox.shrink();
  }

  Widget _shell({required Key key, required List<Widget> children}) => Padding(
    padding: widget.padding,
    child: Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF4E0), Color(0xFFF7D9E3)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  Widget _onThisDay(BuildContext context) => _shell(
    key: const ValueKey('memories-on-this-day'),
    children: [
      const Row(
        children: [
          Icon(Icons.history, color: Color(0xFFB24A6E), size: 20),
          SizedBox(width: 8),
          Text(
            'On this day',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ],
      ),
      const SizedBox(height: 8),
      for (final m in onThisDay.take(3))
        InkWell(
          onTap: m.result == null
              ? null
              : () => openSearchResult(context, m.result!, service.search),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${LifeMemories.yearsAgo(m, today)}: ',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  TextSpan(
                    text: m.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: ' · ${m.section}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  Widget _year(BuildContext context, int y) => _shell(
    key: const ValueKey('memories-year'),
    children: [
      Row(
        children: [
          const Icon(
            Icons.celebration_outlined,
            color: Color(0xFFB24A6E),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your $y in review is ready',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      const Text(
        'Your firsts, your busiest month and everything you added this year.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      FilledButton.tonal(
        key: const ValueKey('memories-open-year'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => YearReviewPage(year: y, service: service),
          ),
        ),
        child: const Text('See my year'),
      ),
    ],
  );

  Widget _recap(BuildContext context, (int, int) r) => _shell(
    key: const ValueKey('memories-recap'),
    children: [
      Row(
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFFB24A6E), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your ${monthNames[r.$2 - 1]} recap is ready',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      const Text(
        'A look back at everything you added last month.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      FilledButton.tonal(
        key: const ValueKey('memories-open-recap'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MonthRecapPage(year: r.$1, month: r.$2, service: service),
          ),
        ),
        child: const Text('See my recap'),
      ),
    ],
  );
}
