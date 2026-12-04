import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/brew.dart';
import '../../models/challenge.dart';
import '../../services/brew_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'brew_detail_page.dart';
import 'brew_share_card.dart';
import '../../widgets/item_picture.dart';

/// What the filter sheet can narrow the list by.
class BrewFilters {
  final Set<String> styles;
  final Set<String> tastes;
  final Set<String> caffeine;
  final Set<String> finds;
  final bool? tried;
  const BrewFilters({
    this.styles = const {},
    this.tastes = const {},
    this.caffeine = const {},
    this.finds = const {},
    this.tried,
  });

  int get count =>
      styles.length +
      tastes.length +
      caffeine.length +
      finds.length +
      (tried == null ? 0 : 1);

  bool allows(Brew b, Set<String> triedIds) =>
      (styles.isEmpty || styles.contains(b.style)) &&
      (tastes.isEmpty || b.tastes.any(tastes.contains)) &&
      (caffeine.isEmpty || caffeine.contains(b.caffeine)) &&
      (finds.isEmpty || finds.contains(b.find)) &&
      (tried == null || triedIds.contains(b.id) == tried);
}

/// Teas & Coffees of the World: what to try, where it's from, how to brew it.
class BrewsPage extends StatefulWidget {
  final Challenge challenge;
  const BrewsPage({super.key, required this.challenge});

  @override
  State<BrewsPage> createState() => _BrewsPageState();
}

class _BrewsPageState extends State<BrewsPage> {
  static const sections = ['Teas', 'Coffees', 'By country'];
  BrewAtlas? atlas;
  Set<String> tried = {};
  String section = 'Teas';
  String origin = 'All';
  String query = '';
  BrewFilters filters = const BrewFilters();

  @override
  void initState() {
    super.initState();
    BrewService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    BrewService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await BrewService.atlas();
    final t = await BrewService.triedIds();
    if (!mounted) return;
    setState(() {
      atlas = a;
      tried = t.intersection({for (final b in a.brews) b.id});
    });
  }

  Future<void> _toggle(Brew b) async {
    final before = tried.length;
    final now = !tried.contains(b.id);
    setState(() => now ? tried.add(b.id) : tried.remove(b.id));
    await BrewService.setTried(b.id, now);
    if (mounted) {
      showCompletionFeedback(
        context,
        before: before,
        after: tried.length,
        total: atlas!.brews.length,
        challengeId: widget.challenge.id,
      );
    }
  }

  void _open(Brew b) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => BrewDetailPage(brewId: b.id)),
  );

  Future<void> _share(BrewAtlas a) async {
    final tastings = await BrewService.tastings();
    if (!mounted) return;
    final map = BrewMap(a, tried, tastings);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardSharePage(
          title: 'Share my tea & coffee map',
          fileName: 'my-tea-and-coffee-map.png',
          shareText: map.shareText(),
          emptyLabel: tried.isEmpty ? 'Try a tea or coffee to share' : null,
          card: (format, branding) =>
              BrewMapCard(map: map, format: format, branding: branding),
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
              key: const ValueKey('brews-share'),
              tooltip: 'Share my tea & coffee map',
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

  Widget _body(BuildContext context, BrewAtlas a) {
    final origins = a.originCountries(tried);
    final latest = Achievement.latestFor(widget.challenge.id, tried.length);
    final teas = a.brews.where((b) => b.isTea && tried.contains(b.id)).length;
    final header = <Widget>[
      ExplorationHero(
        title: widget.challenge.name,
        accent: AppColors.categoryAccent(widget.challenge.categoryId),
        icon: Icons.emoji_food_beverage_outlined,
        subtitle: widget.challenge.description,
      ),
      ProgressCard(
        prominent: true,
        title: 'Your tea & coffee map',
        summary: tried.isEmpty
            ? 'Try your first cup to start'
            : '$teas ${teas == 1 ? 'tea' : 'teas'} · '
                  '${tried.length - teas} '
                  '${tried.length - teas == 1 ? 'coffee' : 'coffees'} · from '
                  '${origins.length} '
                  '${origins.length == 1 ? 'country' : 'countries'}',
        progress: tried.length / a.brews.length,
      ),
      if (latest != null) ...[
        const SizedBox(height: 12),
        AchievementCard(achievement: latest),
      ],
      const SizedBox(height: 14),
      FilterChipGroup(
        options: sections,
        selected: section,
        onChanged: (v) => setState(() {
          section = v;
          filters = const BrewFilters();
          origin = 'All';
        }),
      ),
    ];
    if (section == 'By country') {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          ...header,
          BrewCountryView(
            atlas: a,
            tried: tried,
            onOpen: _open,
            onToggle: _toggle,
          ),
        ],
      );
    }
    return _list(
      context,
      a,
      header,
      section == 'Teas' ? Brew.tea : Brew.coffee,
    );
  }

  Widget _list(
    BuildContext context,
    BrewAtlas a,
    List<Widget> header,
    String kind,
  ) {
    final pool = a.of(kind);
    final visible = [
      for (final b in pool)
        if (b.matches(query) &&
            (origin == 'All' || a.country(b.country).continent == origin) &&
            filters.allows(b, tried))
          b,
    ];
    final continents = [
      for (final c in WorldCountry.continents)
        if (pool.any((b) => a.country(b.country).continent == c)) c,
    ];
    final noun = kind == Brew.tea ? 'tea' : 'coffee';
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
                      key: const ValueKey('brews-search'),
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: const Icon(Icons.search),
                        hintText: kind == Brew.tea
                            ? 'Search: matcha, oolong, rooibos…'
                            : 'Search: espresso, Turkish, cold brew…',
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Badge(
                    isLabelVisible: filters.count > 0,
                    label: Text('${filters.count}'),
                    child: IconButton.filledTonal(
                      key: const ValueKey('brews-filter'),
                      tooltip: 'Filters',
                      icon: const Icon(Icons.tune),
                      onPressed: () => _openFilters(context, a, kind),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    key: const ValueKey('brews-caffeine-free'),
                    avatar: const Icon(Icons.bedtime_outlined, size: 18),
                    label: const Text('Caffeine-free'),
                    selected:
                        filters.caffeine.length == 1 &&
                        filters.caffeine.contains('None'),
                    onSelected: (on) => setState(
                      () => filters = BrewFilters(
                        styles: filters.styles,
                        tastes: filters.tastes,
                        finds: filters.finds,
                        tried: filters.tried,
                        caffeine: on ? const {'None'} : const {},
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Comes from',
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              FilterChipGroup(
                options: ['All', ...continents],
                selected: origin,
                onChanged: (v) => setState(() => origin = v),
              ),
              Text(
                '${visible.length} ${visible.length == 1 ? noun : '${noun}s'}',
                key: const ValueKey('brews-count'),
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
                Text('No ${noun}s match these filters.'),
                TextButton(
                  onPressed: () => setState(() {
                    filters = const BrewFilters();
                    origin = 'All';
                  }),
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          );
        }
        final b = visible[index - header.length - 1];
        return BrewTile(
          brew: b,
          atlas: a,
          tried: tried.contains(b.id),
          onTap: () => _open(b),
          onToggle: () => _toggle(b),
        );
      },
    );
  }

  Future<void> _openFilters(
    BuildContext context,
    BrewAtlas a,
    String kind,
  ) async {
    final result = await showModalBottomSheet<BrewFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(
        initial: filters,
        styles: kind == Brew.tea ? a.teaStyles : a.coffeeStyles,
        atlas: a,
      ),
    );
    if (result != null) setState(() => filters = result);
  }
}

class _FilterSheet extends StatefulWidget {
  final BrewFilters initial;
  final List<String> styles;
  final BrewAtlas atlas;
  const _FilterSheet({
    required this.initial,
    required this.styles,
    required this.atlas,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late Set<String> styles = {...widget.initial.styles};
  late Set<String> tastes = {...widget.initial.tastes};
  late Set<String> caffeine = {...widget.initial.caffeine};
  late Set<String> finds = {...widget.initial.finds};
  late bool? tried = widget.initial.tried;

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
          Text('Filter', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          _group('Style', widget.styles, styles),
          _group('Taste', widget.atlas.tastes, tastes),
          _group('Caffeine', widget.atlas.caffeineLevels, caffeine),
          _group('Where to find it', widget.atlas.finds, finds),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('All')),
              ButtonSegment(value: 1, label: Text('Tried')),
              ButtonSegment(value: 2, label: Text('To try')),
            ],
            selected: {
              tried == null
                  ? 0
                  : tried!
                  ? 1
                  : 2,
            },
            onSelectionChanged: (v) => setState(
              () => tried = switch (v.single) {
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
                onPressed: () => Navigator.pop(context, const BrewFilters()),
                child: const Text('Clear'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('brews-filter-apply'),
                onPressed: () => Navigator.pop(
                  context,
                  BrewFilters(
                    styles: styles,
                    tastes: tastes,
                    caffeine: caffeine,
                    finds: finds,
                    tried: tried,
                  ),
                ),
                child: const Text('Show'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A coloured badge: leaf for tea, cup for coffee.
class BrewBadge extends StatelessWidget {
  final Brew brew;
  final double size;
  const BrewBadge({super.key, required this.brew, this.size = 40});

  static Color colorFor(Brew b) => switch (b.style) {
    'Green' || 'Yellow' => const Color(0xFF4E8B3A),
    'White' => const Color(0xFF9A8A5C),
    'Oolong' => const Color(0xFFB0782E),
    'Dark' => const Color(0xFF5B3A29),
    'Herbal' => const Color(0xFFB2456E),
    'Black' || 'Milk tea' => const Color(0xFFA0522D),
    _ => const Color(0xFF6F4E37),
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(brew);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(
        brew.isTea ? Icons.emoji_food_beverage_outlined : Icons.coffee_outlined,
        color: color,
        size: size * .55,
      ),
    );
  }
}

/// One tea or coffee in a list, with one-tap "tried".
class BrewTile extends StatelessWidget {
  final Brew brew;
  final BrewAtlas atlas;
  final bool tried;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const BrewTile({
    super.key,
    required this.brew,
    required this.atlas,
    required this.tried,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = atlas.country(brew.country);
    return Container(
      key: ValueKey('brew-${brew.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tried ? AppColors.completedSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(
          color: tried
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
            reference: 'brew:${brew.id}',
            fallback: BrewBadge(brew: brew),
          ),
          title: Text(
            brew.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: tried ? AppColors.primary : AppColors.ink,
            ),
          ),
          subtitle: Text(
            '${c.flag} ${c.name} · ${brew.style}'
            '${brew.caffeineFree ? ' · caffeine-free' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Checkbox(
            key: ValueKey('brew-check-${brew.id}'),
            value: tried,
            onChanged: (_) => onToggle(),
          ),
        ),
      ),
    );
  }
}

/// Countries by continent, with the teas and coffees from each.
class BrewCountryView extends StatelessWidget {
  final BrewAtlas atlas;
  final Set<String> tried;
  final ValueChanged<Brew> onOpen;
  final ValueChanged<Brew> onToggle;
  const BrewCountryView({
    super.key,
    required this.atlas,
    required this.tried,
    required this.onOpen,
    required this.onToggle,
  });

  List<Brew> _from(String code) => [
    for (final b in atlas.brews)
      if (b.country == code) b,
  ];

  @override
  Widget build(BuildContext context) {
    final reached = atlas.originCountries(tried);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tried.isEmpty
              ? 'Every cup has a home. Tap a country to see what it brews.'
              : "You've tried cups from ${reached.length} of "
                    '${atlas.countries.length} countries.',
          key: const ValueKey('brews-country-summary'),
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        for (final continent in WorldCountry.continents)
          if (atlas.countries.values.any((c) => c.continent == continent)) ...[
            Text(
              continent,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in atlas.countries.values.where(
                  (c) => c.continent == continent,
                ))
                  ActionChip(
                    key: ValueKey('brew-country-${c.code}'),
                    avatar: Text(c.flag),
                    label: Text(
                      '${c.name} · '
                      '${_from(c.code).where((b) => tried.contains(b.id)).length}'
                      '/${_from(c.code).length}',
                    ),
                    backgroundColor: reached.contains(c.code)
                        ? AppColors.completedSurface
                        : null,
                    onPressed: () => _openCountry(context, c),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],
      ],
    );
  }

  void _openCountry(BuildContext context, WorldCountry c) {
    final local = {...tried};
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              '${c.flag}  ${c.name}',
              key: ValueKey('brew-country-title-${c.code}'),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            for (final b in _from(c.code))
              BrewTile(
                brew: b,
                atlas: atlas,
                tried: local.contains(b.id),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onOpen(b);
                },
                onToggle: () {
                  onToggle(b);
                  setSheet(
                    () => local.contains(b.id)
                        ? local.remove(b.id)
                        : local.add(b.id),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
