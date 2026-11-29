import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/challenge.dart';
import '../../models/heritage_site.dart';
import '../../services/heritage_service.dart';
import '../../services/india_map_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'heritage_detail_page.dart';
import 'heritage_share_card.dart';
import '../../widgets/item_picture.dart';

/// What the filter sheet can narrow the list by.
class HeritageFilters {
  final Set<String> kinds;
  final Set<String> eras;
  final Set<String> regions;
  final bool? visited;
  const HeritageFilters({
    this.kinds = const {},
    this.eras = const {},
    this.regions = const {},
    this.visited,
  });

  int get count =>
      kinds.length + eras.length + regions.length + (visited == null ? 0 : 1);

  bool allows(HeritageSite s, Set<String> seen) =>
      (kinds.isEmpty || kinds.contains(s.kind)) &&
      (eras.isEmpty || eras.contains(s.era)) &&
      (regions.isEmpty || regions.contains(s.region)) &&
      (visited == null || seen.contains(s.id) == visited);
}

/// India's UNESCO World Heritage Sites: plan, visit, stamp your passport.
class HeritagePage extends StatefulWidget {
  final Challenge challenge;
  const HeritagePage({super.key, required this.challenge});

  @override
  State<HeritagePage> createState() => _HeritagePageState();
}

class _HeritagePageState extends State<HeritagePage> {
  static const sections = ['All sites', 'By state', 'Want to go'];
  HeritageAtlas? atlas;
  Set<String> seen = {};
  Set<String> wish = {};
  String section = 'All sites';
  String query = '';
  HeritageFilters filters = const HeritageFilters();

  @override
  void initState() {
    super.initState();
    HeritageService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HeritageService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await HeritageService.atlas();
    final v = await HeritageService.visitedIds();
    final w = await HeritageService.wantToGo();
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = v.intersection({for (final s in a.sites) s.id});
      wish = w;
    });
  }

  Future<void> _toggle(HeritageSite s) async {
    final before = seen.length;
    final now = !seen.contains(s.id);
    setState(() => now ? seen.add(s.id) : seen.remove(s.id));
    await HeritageService.setVisited(s.id, now);
    if (mounted) {
      showCompletionFeedback(
        context,
        before: before,
        after: seen.length,
        total: atlas!.sites.length,
        challengeId: widget.challenge.id,
      );
    }
  }

  void _open(HeritageSite s) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => HeritageDetailPage(siteId: s.id)),
  );

  Future<void> _share(HeritageAtlas a) async {
    final visits = await HeritageService.visits();
    final regions = await IndiaMapRepository.load();
    if (!mounted) return;
    final trail = HeritageTrail(a, seen, visits);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardSharePage(
          title: 'Share my heritage trail',
          fileName: 'my-heritage-trail.png',
          shareText: trail.shareText(),
          emptyLabel: seen.isEmpty ? 'Visit a site to share' : null,
          card: (format, branding) => HeritageTrailCard(
            trail: trail,
            regions: regions,
            format: format,
            branding: branding,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = atlas;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        actions: [
          if (a != null)
            IconButton(
              key: const ValueKey('heritage-share'),
              tooltip: 'Share my heritage trail',
              icon: const Icon(Icons.ios_share),
              onPressed: () => _share(a),
            ),
          SavedChallengeButton(challengeId: widget.challenge.id),
        ],
      ),
      body: a == null
          ? const Center(child: CircularProgressIndicator())
          : _body(context, a),
    );
  }

  Widget _body(BuildContext context, HeritageAtlas a) {
    final states = {
      for (final s in a.sites)
        if (seen.contains(s.id)) ...s.states,
    };
    final latest = Achievement.latestFor(widget.challenge.id, seen.length);
    final header = <Widget>[
      ExplorationHero(
        title: widget.challenge.name,
        accent: AppColors.categoryAccent(widget.challenge.categoryId),
        icon: Icons.account_balance_outlined,
        subtitle: widget.challenge.description,
      ),
      ProgressCard(
        prominent: true,
        title: 'Your heritage trail',
        summary: seen.isEmpty
            ? 'Visit your first site to start'
            : '${seen.length} of ${a.sites.length} seen · in '
                  '${states.length} ${states.length == 1 ? 'state' : 'states'}',
        progress: seen.length / a.sites.length,
      ),
      if (latest != null) ...[
        const SizedBox(height: 12),
        AchievementCard(achievement: latest),
      ],
      const SizedBox(height: 14),
      FilterChipGroup(
        options: sections,
        selected: section,
        onChanged: (v) => setState(() => section = v),
      ),
    ];
    final children = switch (section) {
      'By state' => [_byState(context, a)],
      'Want to go' => _wishList(a),
      _ => null,
    };
    if (children != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [...header, ...children],
      );
    }
    return _all(context, a, header);
  }

  Widget _tile(HeritageSite s, {String? note}) => HeritageTile(
    site: s,
    seen: seen.contains(s.id),
    want: wish.contains(s.id),
    note: note,
    onTap: () => _open(s),
    onToggle: () => _toggle(s),
  );

  Widget _all(BuildContext context, HeritageAtlas a, List<Widget> header) {
    final visible = [
      for (final s in a.sites)
        if (s.matches(query) && filters.allows(s, seen)) s,
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      itemCount: header.length + 1 + (visible.isEmpty ? 1 : visible.length),
      itemBuilder: (context, index) {
        if (index < header.length) return header[index];
        if (index == header.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('heritage-search'),
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search: Hampi, Kerala, caves…',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Badge(
                    isLabelVisible: filters.count > 0,
                    label: Text('${filters.count}'),
                    child: IconButton.filledTonal(
                      key: const ValueKey('heritage-filter'),
                      tooltip: 'Filters',
                      icon: const Icon(Icons.tune),
                      onPressed: () => _openFilters(context, a),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${visible.length} ${visible.length == 1 ? 'site' : 'sites'}'
                ' · listed up to ${a.listedUpTo}',
                key: const ValueKey('heritage-count'),
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 8),
            ],
          );
        }
        if (visible.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('No sites match these filters.'),
                TextButton(
                  onPressed: () =>
                      setState(() => filters = const HeritageFilters()),
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          );
        }
        return _tile(visible[index - header.length - 1]);
      },
    );
  }

  Widget _byState(BuildContext context, HeritageAtlas a) {
    final states = a.states.entries.toList()
      ..sort((x, y) => x.value.compareTo(y.value));
    return Column(
      key: const ValueKey('heritage-by-state'),
      children: [
        for (final MapEntry(key: id, value: name) in states)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              key: ValueKey('heritage-state-$id'),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${a.inState(id).where((s) => seen.contains(s.id)).length} of '
                '${a.inState(id).length} seen',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              children: [for (final s in a.inState(id)) _tile(s)],
            ),
          ),
      ],
    );
  }

  List<Widget> _wishList(HeritageAtlas a) {
    final list = [
      for (final s in a.sites)
        if (wish.contains(s.id)) s,
    ];
    if (list.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'Tap the bookmark on any site to plan it for later. Your list '
            'shows the best time to go.',
            key: ValueKey('heritage-wish-empty'),
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ),
      ];
    }
    return [
      for (final s in list)
        _tile(s, note: 'Best: ${s.season} · from ${s.gateway}'),
    ];
  }

  Future<void> _openFilters(BuildContext context, HeritageAtlas a) async {
    final result = await showModalBottomSheet<HeritageFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: filters, atlas: a),
    );
    if (result != null) setState(() => filters = result);
  }
}

class _FilterSheet extends StatefulWidget {
  final HeritageFilters initial;
  final HeritageAtlas atlas;
  const _FilterSheet({required this.initial, required this.atlas});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late Set<String> kinds = {...widget.initial.kinds};
  late Set<String> eras = {...widget.initial.eras};
  late Set<String> regions = {...widget.initial.regions};
  late bool? visited = widget.initial.visited;

  Widget _group(String title, List<String> options, Set<String> chosen) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final o in options)
                FilterChip(
                  label: Text(o),
                  selected: chosen.contains(o),
                  onSelected: (on) =>
                      setState(() => on ? chosen.add(o) : chosen.remove(o)),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
      );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filter sites', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          _group('Type', widget.atlas.kinds, kinds),
          _group('Era', widget.atlas.eras, eras),
          _group('Region', widget.atlas.regions, regions),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('All')),
              ButtonSegment(value: 1, label: Text('Seen')),
              ButtonSegment(value: 2, label: Text('Not yet')),
            ],
            selected: {
              visited == null
                  ? 0
                  : visited!
                  ? 1
                  : 2,
            },
            onSelectionChanged: (v) => setState(
              () => visited = switch (v.single) {
                1 => true,
                2 => false,
                _ => null,
              },
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const HeritageFilters()),
                child: const Text('Clear'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('heritage-filter-apply'),
                onPressed: () => Navigator.pop(
                  context,
                  HeritageFilters(
                    kinds: kinds,
                    eras: eras,
                    regions: regions,
                    visited: visited,
                  ),
                ),
                child: const Text('Show sites'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A badge: monument for cultural, tree for natural, mountain for mixed.
class HeritageBadge extends StatelessWidget {
  final HeritageSite site;
  final double size;
  const HeritageBadge({super.key, required this.site, this.size = 40});

  static Color colorFor(String kind) => switch (kind) {
    HeritageSite.natural => const Color(0xFF3E8E5A),
    HeritageSite.mixed => const Color(0xFF3D6FA8),
    _ => const Color(0xFFB5652B),
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(site.kind);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(
        switch (site.kind) {
          HeritageSite.natural => Icons.forest_outlined,
          HeritageSite.mixed => Icons.landscape_outlined,
          _ => Icons.account_balance_outlined,
        },
        color: color,
        size: size * .55,
      ),
    );
  }
}

/// One site in a list, with one-tap "visited".
class HeritageTile extends StatelessWidget {
  final HeritageSite site;
  final bool seen;
  final bool want;
  final String? note;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const HeritageTile({
    super.key,
    required this.site,
    required this.seen,
    required this.onTap,
    required this.onToggle,
    this.want = false,
    this.note,
  });

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('heritage-${site.id}'),
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: seen ? AppColors.completedSurface : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      border: Border.all(
        color: seen
            ? AppColors.primary.withValues(alpha: .35)
            : AppColors.outline,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      type: MaterialType.transparency,
      child: ListTile(
        onTap: onTap,
        leading: ItemPicture(
          reference: 'heritage:${site.id}',
          photoId: site.id,
          fallback: HeritageBadge(site: site),
        ),
        title: Text(
          site.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: seen ? AppColors.primary : AppColors.ink,
          ),
        ),
        subtitle: Text(
          note ?? '${site.stateNames.join(', ')} · listed ${site.year}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (want && !seen)
              const Icon(Icons.bookmark, size: 18, color: AppColors.muted),
            Checkbox(
              key: ValueKey('heritage-check-${site.id}'),
              value: seen,
              onChanged: (_) => onToggle(),
            ),
          ],
        ),
      ),
    ),
  );
}
