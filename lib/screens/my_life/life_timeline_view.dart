import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../navigation/search_navigation.dart';
import '../../services/life_timeline_service.dart';
import '../../services/log_photo_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/challenge_icon.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/memories_card.dart';
import 'month_recap_page.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Everything you've tried, made, read and visited, newest first, grouped by
/// month, with your photos and your firsts.
class LifeTimelineView extends StatefulWidget {
  final LifeTimelineService? service;
  const LifeTimelineView({super.key, this.service});

  @override
  State<LifeTimelineView> createState() => _LifeTimelineViewState();
}

class _LifeTimelineViewState extends State<LifeTimelineView> {
  static const filters = ['All', 'Firsts', 'With photos'];
  late final service = widget.service ?? LifeTimelineService();
  List<LifeMoment>? moments;
  String filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = await service.load();
      if (mounted) setState(() => moments = m);
    } catch (_) {
      if (mounted) setState(() => moments = const []);
    }
  }

  Future<void> _open(LifeMoment m) async {
    final result = m.result;
    if (result == null) return;
    await openSearchResult(context, result, service.search);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final all = moments;
    if (all == null) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (all.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Your timeline starts here',
        message:
            'Taste a fruit, make a drink, read a book or try a hobby. '
            'Everything you do lands here with its date.',
      );
    }
    final shown = [
      for (final m in all)
        if (filter == 'All' ||
            (filter == 'Firsts' && m.first) ||
            (filter == 'With photos' && m.hasPhoto))
          m,
    ];
    final months = <String, List<LifeMoment>>{};
    for (final m in shown) {
      months
          .putIfAbsent('${_months[m.date.month - 1]} ${m.date.year}', () => [])
          .add(m);
    }
    final firsts = all.where((m) => m.first).length;
    return Column(
      key: const ValueKey('life-timeline'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MemoriesCard(
          service: service,
          startDelay: Duration.zero,
          padding: const EdgeInsets.only(bottom: 14),
        ),
        Text(
          '${all.length} ${all.length == 1 ? 'moment' : 'moments'} · '
          '$firsts ${firsts == 1 ? 'first' : 'firsts'}',
          key: const ValueKey('life-timeline-summary'),
          style: const TextStyle(
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final f in filters)
              ChoiceChip(
                key: ValueKey('life-filter-$f'),
                label: Text(f),
                selected: filter == f,
                onSelected: (_) => setState(() => filter = f),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              filter == 'With photos'
                  ? 'Add a photo when you log something and it shows up here.'
                  : 'Nothing here yet.',
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        for (final MapEntry(key: month, value: list) in months.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Row(
              children: [
                Text(
                  month,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${list.length} ${list.length == 1 ? 'moment' : 'moments'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                IconButton(
                  key: ValueKey(
                    'month-recap-${list.first.date.year}-${list.first.date.month}',
                  ),
                  tooltip: 'Recap for $month',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.auto_awesome_outlined, size: 20),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MonthRecapPage(
                        year: list.first.date.year,
                        month: list.first.date.month,
                        service: service,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final m in list)
            _MomentTile(
              moment: m,
              onTap: m.result == null ? null : () => _open(m),
            ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MomentTile extends StatelessWidget {
  final LifeMoment moment;
  final VoidCallback? onTap;
  const _MomentTile({required this.moment, this.onTap});

  @override
  Widget build(BuildContext context) {
    final m = moment;
    final day = '${m.date.day} ${_months[m.date.month - 1].substring(0, 3)}';
    return Container(
      key: ValueKey('moment-${m.reference}-${m.date.toIso8601String()}'),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                m.hasPhoto
                    ? _Thumb(reference: m.reference)
                    : Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          challengeIcon(m.icon),
                          color: AppColors.primary,
                        ),
                      ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${m.section} · $day',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      if (m.note case final note?) ...[
                        const SizedBox(height: 4),
                        Text('“$note”'),
                      ],
                    ],
                  ),
                ),
                if (m.first)
                  Container(
                    key: const ValueKey('moment-first'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1D6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'A first',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF9A5B00),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String reference;
  const _Thumb({required this.reference});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: 48,
      height: 48,
      child: FutureBuilder<Uint8List?>(
        future: LogPhotoService.photo(reference),
        builder: (_, snap) => snap.data == null
            ? const ColoredBox(color: AppColors.outline)
            : Image.memory(
                snap.data!,
                key: const ValueKey('moment-photo'),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image_outlined, color: AppColors.muted),
              ),
      ),
    ),
  );
}
