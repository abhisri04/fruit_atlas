import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/challenge.dart';
import '../../models/spice.dart';
import '../../services/spice_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'spice_detail_page.dart';
import 'spice_share_card.dart';
import '../../widgets/item_picture.dart';

/// Spices of the World: where each spice comes from, how to use it, the
/// blends it goes into, and your own spice box.
class SpicesPage extends StatefulWidget {
  final Challenge challenge;
  const SpicesPage({super.key, required this.challenge});

  @override
  State<SpicesPage> createState() => _SpicesPageState();
}

class _SpicesPageState extends State<SpicesPage> {
  static const sections = ['Spices', 'Blends', 'My spice box'];
  SpiceAtlas? atlas;
  Set<String> used = {};
  Set<String> box = {};
  String section = 'Spices';
  String part = 'All';
  String origin = 'All';
  String query = '';

  @override
  void initState() {
    super.initState();
    SpiceService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    SpiceService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await SpiceService.atlas();
    final u = await SpiceService.usedIds();
    final b = await SpiceService.box();
    if (!mounted) return;
    setState(() {
      atlas = a;
      used = u.intersection({for (final s in a.all) s.id});
      box = b;
    });
  }

  Future<void> _toggle(Spice s) async {
    final before = used.length;
    final now = !used.contains(s.id);
    setState(() => now ? used.add(s.id) : used.remove(s.id));
    await SpiceService.setUsed(s.id, now);
    if (mounted) {
      showCompletionFeedback(
        context,
        before: before,
        after: used.length,
        total: atlas!.all.length,
        challengeId: widget.challenge.id,
      );
    }
  }

  void _open(Spice s) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => SpiceDetailPage(spiceId: s.id)),
  );

  Future<void> _share(SpiceAtlas a) async {
    final uses = await SpiceService.uses();
    if (!mounted) return;
    final rack = SpiceRack(a, used, uses);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardSharePage(
          title: 'Share my spice journey',
          fileName: 'my-spices.png',
          shareText: rack.shareText(),
          emptyLabel: used.isEmpty ? 'Cook with a spice to share' : null,
          card: (format, branding) =>
              SpiceRackCard(rack: rack, format: format, branding: branding),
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
              key: const ValueKey('spices-share'),
              tooltip: 'Share my spice journey',
              icon: const Icon(Icons.ios_share),
              onPressed: () => _share(a),
            ),
          SavedChallengeButton(challengeId: widget.challenge.id),
        ],
      ),
      body: a == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                ExplorationHero(
                  title: widget.challenge.name,
                  accent: AppColors.categoryAccent(widget.challenge.categoryId),
                  icon: Icons.local_fire_department_outlined,
                  subtitle: widget.challenge.description,
                ),
                ProgressCard(
                  prominent: true,
                  title: 'Your spice journey',
                  summary: used.isEmpty
                      ? 'Cook with your first spice to start'
                      : '${used.length} cooked with · from '
                            '${a.originCountries(used).length} '
                            '${a.originCountries(used).length == 1 ? 'country' : 'countries'}',
                  progress: used.length / a.all.length,
                ),
                if (Achievement.latestFor(widget.challenge.id, used.length)
                    case final latest?) ...[
                  const SizedBox(height: 12),
                  AchievementCard(achievement: latest),
                ],
                const SizedBox(height: 14),
                FilterChipGroup(
                  options: sections,
                  selected: section,
                  onChanged: (v) => setState(() => section = v),
                ),
                ...switch (section) {
                  'Blends' => _blends(a),
                  'My spice box' => _box(a),
                  _ => _spices(a),
                },
              ],
            ),
    );
  }

  Widget _tile(Spice s, {String? note}) => SpiceTile(
    spice: s,
    atlas: atlas!,
    used: used.contains(s.id),
    inBox: box.contains(s.id),
    note: note,
    onTap: () => _open(s),
    onToggle: () => _toggle(s),
  );

  List<Widget> _spices(SpiceAtlas a) {
    final continents = [
      for (final c in WorldCountry.continents)
        if (a.spices.any(
          (s) => s.native.any((n) => a.country(n).continent == c),
        ))
          c,
    ];
    final visible = [
      for (final s in a.spices)
        if (s.matches(query) &&
            (part == 'All' || s.part == part) &&
            (origin == 'All' ||
                s.native.any((n) => a.country(n).continent == origin)))
          s,
    ];
    return [
      TextField(
        key: const ValueKey('spices-search'),
        decoration: const InputDecoration(
          isDense: true,
          prefixIcon: Icon(Icons.search),
          hintText: 'Search: jeera, hing, saffron…',
          border: OutlineInputBorder(),
        ),
        onChanged: (v) => setState(() => query = v),
      ),
      const SizedBox(height: 10),
      const Text(
        'Part of the plant',
        style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      FilterChipGroup(
        options: ['All', ...a.parts],
        selected: part,
        onChanged: (v) => setState(() => part = v),
      ),
      const Text(
        'First came from',
        style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      FilterChipGroup(
        options: ['All', ...continents],
        selected: origin,
        onChanged: (v) => setState(() => origin = v),
      ),
      Text(
        '${visible.length} ${visible.length == 1 ? 'spice' : 'spices'}',
        key: const ValueKey('spices-count'),
        style: const TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      for (final s in visible) _tile(s),
    ];
  }

  List<Widget> _blends(SpiceAtlas a) => [
    const Text(
      "Famous spice mixes from around the world, and how many of each one's "
      'spices are already in your spice box.',
      style: TextStyle(color: AppColors.muted, height: 1.4),
    ),
    const SizedBox(height: 10),
    for (final b in a.blends)
      _tile(
        b,
        note:
            '${a.country(b.native.first).flag} ${a.country(b.native.first).name} · '
            'you have ${a.haveFor(b, box)} of ${b.blendOf.length} spices',
      ),
  ];

  List<Widget> _box(SpiceAtlas a) {
    final ready = a.canMix(box);
    return [
      Text(
        box.isEmpty
            ? 'Tick the spices in your kitchen, like a masala dabba. '
                  "We'll show which blends you can mix yourself."
            : '${box.length} ${box.length == 1 ? 'spice' : 'spices'} in your box'
                  '${ready.isEmpty ? '' : ' · you can mix ${ready.length} '
                            '${ready.length == 1 ? 'blend' : 'blends'}'}',
        key: const ValueKey('spice-box-summary'),
        style: const TextStyle(color: AppColors.muted, height: 1.4),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final s in a.spices)
            FilterChip(
              key: ValueKey('spice-box-${s.id}'),
              label: Text(s.local.isEmpty ? s.name : s.local),
              selected: box.contains(s.id),
              onSelected: (on) => SpiceService.setInBox(s.id, on),
            ),
        ],
      ),
      if (ready.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          'You can mix',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final b in ready) _tile(b),
      ],
    ];
  }
}

/// One spice or blend in a list, with one-tap "cooked with".
class SpiceTile extends StatelessWidget {
  final Spice spice;
  final SpiceAtlas atlas;
  final bool used;
  final bool inBox;
  final String? note;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const SpiceTile({
    super.key,
    required this.spice,
    required this.atlas,
    required this.used,
    required this.onTap,
    required this.onToggle,
    this.inBox = false,
    this.note,
  });

  static const color = Color(0xFFB4532A);

  @override
  Widget build(BuildContext context) {
    final from = spice.native.map((c) => atlas.country(c).flag).join(' ');
    return Container(
      key: ValueKey('spice-${spice.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: used ? AppColors.completedSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(
          color: used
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
            reference: 'spice:${spice.id}',
            fallback: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                spice.isBlend ? Icons.blender_outlined : Icons.spa_outlined,
                color: color,
              ),
            ),
          ),
          title: Text(
            spice.local.isEmpty || spice.local == spice.name
                ? spice.name
                : '${spice.name} · ${spice.local}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: used ? AppColors.primary : AppColors.ink,
            ),
          ),
          subtitle: Text(
            note ??
                '$from ${spice.part}'
                    '${inBox ? ' · in your spice box' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Checkbox(
            key: ValueKey('spice-check-${spice.id}'),
            value: used,
            onChanged: (_) => onToggle(),
          ),
        ),
      ),
    );
  }
}
