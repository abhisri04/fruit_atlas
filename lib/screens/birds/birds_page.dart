import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/bird.dart';
import '../../models/challenge.dart';
import '../../services/bird_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'bird_detail_page.dart';
import 'bird_share_card.dart';
import '../../widgets/item_picture.dart';

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// What the filter sheet can narrow the list by.
class BirdFilters {
  final Set<String> groups;
  final Set<String> sizes;
  final Set<String> seasons;
  final Set<String> rarities;
  final bool threatened;
  final bool? seen;
  const BirdFilters({
    this.groups = const {},
    this.sizes = const {},
    this.seasons = const {},
    this.rarities = const {},
    this.threatened = false,
    this.seen,
  });

  int get count =>
      groups.length +
      sizes.length +
      seasons.length +
      rarities.length +
      (threatened ? 1 : 0) +
      (seen == null ? 0 : 1);

  bool allows(Bird b, Set<String> seenIds) =>
      (groups.isEmpty || groups.contains(b.group)) &&
      (sizes.isEmpty || sizes.contains(b.size)) &&
      (seasons.isEmpty || seasons.contains(b.season)) &&
      (rarities.isEmpty || rarities.contains(b.rarity)) &&
      (!threatened || b.isThreatened) &&
      (seen == null || seenIds.contains(b.id) == seen);
}

/// Birds of India: what's around now near you, and your own bird list.
class BirdsPage extends StatefulWidget {
  final Challenge challenge;
  final DateTime? today;
  const BirdsPage({super.key, required this.challenge, this.today});

  @override
  State<BirdsPage> createState() => _BirdsPageState();
}

class _BirdsPageState extends State<BirdsPage> {
  static const sections = ['Around now', 'All birds', 'My list'];
  BirdAtlas? atlas;
  Set<String> seen = {};
  String region = Bird.allIndia;
  String section = 'Around now';
  String query = '';
  BirdFilters filters = const BirdFilters();

  DateTime get today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    BirdService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    BirdService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await BirdService.atlas();
    final s = await BirdService.seenIds();
    final r = await BirdService.region();
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = s.intersection({for (final b in a.birds) b.id});
      region = r;
    });
  }

  Future<void> _toggle(Bird b) async {
    final before = seen.length;
    final now = !seen.contains(b.id);
    setState(() => now ? seen.add(b.id) : seen.remove(b.id));
    await BirdService.setSeen(b.id, now);
    if (mounted) {
      showCompletionFeedback(
        context,
        before: before,
        after: seen.length,
        total: atlas!.birds.length,
        challengeId: widget.challenge.id,
      );
    }
  }

  void _open(Bird b) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => BirdDetailPage(birdId: b.id)),
  );

  Future<void> _share(BirdAtlas a) async {
    final sightings = await BirdService.sightings();
    if (!mounted) return;
    final list = BirdList(a, seen, sightings);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardSharePage(
          title: 'Share my bird list',
          fileName: 'my-bird-list.png',
          shareText: list.shareText(),
          emptyLabel: seen.isEmpty ? 'Spot a bird to share' : null,
          card: (format, branding) =>
              BirdListCard(list: list, format: format, branding: branding),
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
              key: const ValueKey('birds-share'),
              tooltip: 'Share my bird list',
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

  Widget _body(BuildContext context, BirdAtlas a) {
    final latest = Achievement.latestFor(widget.challenge.id, seen.length);
    final groups = {
      for (final b in a.birds)
        if (seen.contains(b.id)) b.group,
    };
    final header = <Widget>[
      ExplorationHero(
        title: widget.challenge.name,
        accent: AppColors.categoryAccent(widget.challenge.categoryId),
        icon: Icons.flutter_dash,
        subtitle: widget.challenge.description,
      ),
      ProgressCard(
        prominent: true,
        title: 'Your bird list',
        summary: seen.isEmpty
            ? 'Spot your first bird to start'
            : '${seen.length} ${seen.length == 1 ? 'bird' : 'birds'} spotted · '
                  '${groups.length} ${groups.length == 1 ? 'habitat' : 'habitats'}',
        progress: seen.length / a.birds.length,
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

    final List<Bird> pool;
    final Widget intro;
    switch (section) {
      case 'Around now':
        pool = a.aroundNow(region, today.month);
        intro = _aroundIntro(a, pool);
      case 'My list':
        pool = [
          for (final b in a.birds)
            if (seen.contains(b.id)) b,
        ];
        intro = pool.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Birds you spot land here. Start with the ones outside your '
                  'window: a myna, a crow, a sparrow.',
                  key: ValueKey('birds-list-empty'),
                  style: TextStyle(color: AppColors.muted, height: 1.4),
                ),
              )
            : const SizedBox.shrink();
      default:
        pool = a.birds;
        intro = const SizedBox.shrink();
    }
    final visible = [
      for (final b in pool)
        if (b.matches(query) && filters.allows(b, seen)) b,
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      itemCount: header.length + 1 + visible.length,
      itemBuilder: (context, index) {
        if (index < header.length) return header[index];
        if (index == header.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              intro,
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('birds-search'),
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search: myna, koyal, eagle…',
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
                      key: const ValueKey('birds-filter'),
                      tooltip: 'Filters',
                      icon: const Icon(Icons.tune),
                      onPressed: () => _openFilters(context, a),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${visible.length} ${visible.length == 1 ? 'bird' : 'birds'}',
                key: const ValueKey('birds-count'),
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 8),
            ],
          );
        }
        final b = visible[index - header.length - 1];
        return BirdTile(
          bird: b,
          seen: seen.contains(b.id),
          onTap: () => _open(b),
          onToggle: () => _toggle(b),
        );
      },
    );
  }

  Widget _aroundIntro(BirdAtlas a, List<Bird> pool) {
    final arriving = pool.where((b) => b.season != a.seasons.first).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Birds you could see in ${monthNames[today.month - 1]}'
          '${region == Bird.allIndia ? '' : ' in the $region'}'
          '${arriving > 0 ? ', including $arriving seasonal visitors' : ''}.',
          key: const ValueKey('birds-around-intro'),
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 8),
        const Text(
          'Where you watch birds',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        FilterChipGroup(
          options: a.regions,
          selected: region,
          onChanged: (v) {
            setState(() => region = v);
            BirdService.setRegion(v);
          },
        ),
      ],
    );
  }

  Future<void> _openFilters(BuildContext context, BirdAtlas a) async {
    final result = await showModalBottomSheet<BirdFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: filters, atlas: a),
    );
    if (result != null) setState(() => filters = result);
  }
}

class _FilterSheet extends StatefulWidget {
  final BirdFilters initial;
  final BirdAtlas atlas;
  const _FilterSheet({required this.initial, required this.atlas});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late Set<String> groups = {...widget.initial.groups};
  late Set<String> sizes = {...widget.initial.sizes};
  late Set<String> seasons = {...widget.initial.seasons};
  late Set<String> rarities = {...widget.initial.rarities};
  late bool threatened = widget.initial.threatened;
  late bool? seen = widget.initial.seen;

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
          Text('Filter birds', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          _group('Where it lives', widget.atlas.groups, groups),
          _group('Size', widget.atlas.sizes, sizes),
          _group('When', widget.atlas.seasons, seasons),
          _group('How easy to see', const [
            'Common',
            'Uncommon',
            'Rare',
          ], rarities),
          SwitchListTile(
            key: const ValueKey('birds-filter-threatened'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Birds that need protecting'),
            value: threatened,
            onChanged: (v) => setState(() => threatened = v),
          ),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('All')),
              ButtonSegment(value: 1, label: Text('Spotted')),
              ButtonSegment(value: 2, label: Text('Not yet')),
            ],
            selected: {
              seen == null
                  ? 0
                  : seen!
                  ? 1
                  : 2,
            },
            onSelectionChanged: (v) => setState(
              () => seen = switch (v.single) {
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
                onPressed: () => Navigator.pop(context, const BirdFilters()),
                child: const Text('Clear'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('birds-filter-apply'),
                onPressed: () => Navigator.pop(
                  context,
                  BirdFilters(
                    groups: groups,
                    sizes: sizes,
                    seasons: seasons,
                    rarities: rarities,
                    threatened: threatened,
                    seen: seen,
                  ),
                ),
                child: const Text('Show birds'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A badge coloured by where the bird lives.
class BirdBadge extends StatelessWidget {
  final Bird bird;
  final double size;
  const BirdBadge({super.key, required this.bird, this.size = 40});

  static Color colorFor(String group) => switch (group) {
    'Wetland & water' => const Color(0xFF2F7FA8),
    'Forest' => const Color(0xFF3E8E5A),
    'Fields & grassland' => const Color(0xFFB08A2E),
    'Birds of prey' => const Color(0xFF8A4B2A),
    'Mountains' => const Color(0xFF5B6E8C),
    'Coast & islands' => const Color(0xFF2A8C8C),
    _ => const Color(0xFF7A5BA8),
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(bird.group);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(Icons.flutter_dash, color: color, size: size * .55),
    );
  }
}

/// One bird in a list, with one-tap "spotted".
class BirdTile extends StatelessWidget {
  final Bird bird;
  final bool seen;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const BirdTile({
    super.key,
    required this.bird,
    required this.seen,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('bird-${bird.id}'),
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
          reference: 'bird:${bird.id}',
          photoId: bird.id,
          fallback: BirdBadge(bird: bird),
        ),
        title: Text(
          '${bird.name} · ${bird.local}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: seen ? AppColors.primary : AppColors.ink,
          ),
        ),
        subtitle: Text(
          '${bird.group} · ${bird.rarity}'
          '${bird.season.startsWith('Lives') ? '' : ' · ${bird.season.toLowerCase()}'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Checkbox(
          key: ValueKey('bird-check-${bird.id}'),
          value: seen,
          onChanged: (_) => onToggle(),
        ),
      ),
    ),
  );
}
