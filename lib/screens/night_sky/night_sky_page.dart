import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/challenge.dart';
import '../../models/night_sky.dart';
import '../../services/sky_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/achievement_card.dart';
import '../../widgets/card_share_page.dart';
import '../../widgets/completion_feedback.dart';
import '../../widgets/exploration_hero.dart';
import '../../widgets/filter_chip_group.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/saved_challenge_button.dart';
import 'sky_detail_page.dart';
import 'sky_share_card.dart';
import '../../widgets/item_picture.dart';

/// Night Sky: tonight's Moon, what's up this month, the yearly sky calendar,
/// dark-sky places, and your own list of what you've seen.
class NightSkyPage extends StatefulWidget {
  final Challenge challenge;
  final DateTime? today;
  const NightSkyPage({super.key, required this.challenge, this.today});

  @override
  State<NightSkyPage> createState() => _NightSkyPageState();
}

class _NightSkyPageState extends State<NightSkyPage> {
  static const sections = [
    'Tonight',
    'All sights',
    'Sky calendar',
    'Dark places',
  ];
  SkyAtlas? atlas;
  Set<String> seen = {};
  String section = 'Tonight';
  String kind = 'All';
  String query = '';

  DateTime get today => widget.today ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    SkyService.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    SkyService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final a = await SkyService.atlas();
    final s = await SkyService.seenIds();
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = s.intersection({for (final x in a.sights) x.id});
    });
  }

  Future<void> _toggle(SkySight s) async {
    final before = seen.length;
    final now = !seen.contains(s.id);
    setState(() => now ? seen.add(s.id) : seen.remove(s.id));
    await SkyService.setSeen(s.id, now);
    if (mounted) {
      showCompletionFeedback(
        context,
        before: before,
        after: seen.length,
        total: atlas!.sights.length,
        challengeId: widget.challenge.id,
      );
    }
  }

  void _open(SkySight s) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => SkyDetailPage(sightId: s.id)),
  );

  Future<void> _share(SkyAtlas a) async {
    final sightings = await SkyService.sightings();
    if (!mounted) return;
    final log = SkyLog(a, seen, sightings);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardSharePage(
          title: 'Share my night sky',
          fileName: 'my-night-sky.png',
          shareText: log.shareText(),
          emptyLabel: seen.isEmpty ? 'See something to share' : null,
          card: (format, branding) =>
              SkyLogCard(log: log, format: format, branding: branding),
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
              key: const ValueKey('sky-share'),
              tooltip: 'Share my night sky',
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
                  icon: Icons.nightlight_outlined,
                  subtitle: widget.challenge.description,
                ),
                ProgressCard(
                  prominent: true,
                  title: 'Your night sky',
                  summary: seen.isEmpty
                      ? 'Look up tonight to start'
                      : '${seen.length} of ${a.sights.length} seen',
                  progress: seen.length / a.sights.length,
                ),
                if (Achievement.latestFor(widget.challenge.id, seen.length)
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
                  'All sights' => _all(a),
                  'Sky calendar' => _calendar(a),
                  'Dark places' => _places(a),
                  _ => _tonight(a),
                },
              ],
            ),
    );
  }

  Widget _tile(SkySight s, {String? note}) => SkyTile(
    sight: s,
    seen: seen.contains(s.id),
    note: note,
    onTap: () => _open(s),
    onToggle: () => _toggle(s),
  );

  List<Widget> _tonight(SkyAtlas a) {
    final up = a.upThisMonth(today.month);
    final soon = a.upcoming(today, withinDays: 30);
    return [
      MoonCard(phase: MoonPhase.on(today)),
      const SizedBox(height: 14),
      if (soon.isNotEmpty) ...[
        Text(
          'Coming up',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final e in soon.take(3)) _eventTile(a, e),
        const SizedBox(height: 10),
      ],
      Text(
        'Up in ${monthNames[today.month - 1]}',
        key: const ValueKey('sky-up-title'),
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      const Text(
        'Easiest first. Most can be seen from a city.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      for (final s in up) _tile(s),
    ];
  }

  List<Widget> _all(SkyAtlas a) {
    final visible = [
      for (final s in a.sights)
        if ((kind == 'All' || s.kind == kind) && s.matches(query)) s,
    ];
    return [
      TextField(
        key: const ValueKey('sky-search'),
        decoration: const InputDecoration(
          isDense: true,
          prefixIcon: Icon(Icons.search),
          hintText: 'Search: Saptarishi, Venus, Krittika…',
          border: OutlineInputBorder(),
        ),
        onChanged: (v) => setState(() => query = v),
      ),
      const SizedBox(height: 10),
      FilterChipGroup(
        options: ['All', ...a.kinds],
        selected: kind,
        onChanged: (v) => setState(() => kind = v),
      ),
      Text(
        '${visible.length} ${visible.length == 1 ? 'sight' : 'sights'}',
        key: const ValueKey('sky-count'),
        style: const TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 8),
      for (final s in visible) _tile(s),
    ];
  }

  Widget _eventTile(SkyAtlas a, SkyEvent e) {
    final days = e.daysFrom(today);
    final sight = e.sightId == null ? null : a.byId(e.sightId!);
    final when = e.nextFrom(today);
    return Card(
      key: ValueKey('sky-event-${e.name}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          sight == null ? Icons.wb_twilight : Icons.auto_awesome,
          color: AppColors.primary,
        ),
        title: Text(
          e.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${when.day} ${monthNames[when.month - 1]} · '
          '${days == 0
              ? 'tonight'
              : days == 1
              ? 'tomorrow'
              : 'in $days days'}'
          '\n${e.about}',
        ),
        isThreeLine: true,
        onTap: sight == null ? null : () => _open(sight),
      ),
    );
  }

  List<Widget> _calendar(SkyAtlas a) => [
    const Text(
      'These happen on the same dates every year. Meteor showers are best '
      'away from city lights, after midnight, on nights without a bright Moon.',
      key: ValueKey('sky-calendar-intro'),
      style: TextStyle(color: AppColors.muted, height: 1.4),
    ),
    const SizedBox(height: 10),
    for (final e in a.upcoming(today)) _eventTile(a, e),
  ];

  List<Widget> _places(SkyAtlas a) => [
    const Text(
      'Places in India where the sky is dark enough to see the Milky Way.',
      style: TextStyle(color: AppColors.muted, height: 1.4),
    ),
    const SizedBox(height: 10),
    for (final p in a.places)
      Card(
        key: ValueKey('sky-place-${p.state}'),
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const Icon(Icons.landscape_outlined),
          title: Text(
            '${p.name}, ${p.stateName}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text('${p.about}\nBest: ${p.season}'),
          isThreeLine: true,
        ),
      ),
  ];
}

/// Tonight's Moon, worked out from the date.
class MoonCard extends StatelessWidget {
  final MoonPhase phase;
  const MoonCard({super.key, required this.phase});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('sky-moon'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF1B2440), Color(0xFF34406A)],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 64,
          child: CustomPaint(painter: _MoonPainter(phase)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Tonight's Moon: ${phase.name}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              Text(
                '${phase.indianName} · ${(phase.lit * 100).round()}% lit',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 6),
              Text(
                phase.advice,
                style: const TextStyle(color: Colors.white, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MoonPainter extends CustomPainter {
  final MoonPhase phase;
  const _MoonPainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0E1426));
    final dark = Paint()..color = const Color(0xFF0E1426);
    final light = Paint()..color = const Color(0xFFF4EBC8);
    // Light the half facing the Sun (right while waxing, as seen from India),
    // then a middle ellipse: dark for a crescent, lit for a gibbous Moon.
    canvas.save();
    canvas.clipRect(
      phase.waxing
          ? Rect.fromLTWH(r, 0, r, size.height)
          : Rect.fromLTWH(0, 0, r, size.height),
    );
    canvas.drawCircle(c, r, light);
    canvas.restore();
    final f = 1 - 2 * phase.lit; // 1 at new moon, -1 at full
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 2 * r * f.abs(), height: 2 * r),
      f > 0 ? dark : light,
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.phase.age != phase.age;
}

/// One sight in a list, with one-tap "seen".
class SkyTile extends StatelessWidget {
  final SkySight sight;
  final bool seen;
  final String? note;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const SkyTile({
    super.key,
    required this.sight,
    required this.seen,
    required this.onTap,
    required this.onToggle,
    this.note,
  });

  static IconData iconFor(String kind) => switch (kind) {
    'Moon' => Icons.nightlight_round,
    'Planets' => Icons.public,
    'Constellations' => Icons.scatter_plot_outlined,
    'Clusters & galaxies' => Icons.blur_on,
    'Meteor showers' => Icons.auto_awesome,
    'Made by people' => Icons.satellite_alt_outlined,
    _ => Icons.star_outline,
  };

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('sky-${sight.id}'),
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
          reference: 'sky:${sight.id}',
          fallback: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF34406A).withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(iconFor(sight.kind), color: const Color(0xFF34406A)),
          ),
        ),
        title: Text(
          sight.local.isEmpty || sight.local == sight.name
              ? sight.name
              : '${sight.name} · ${sight.local}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: seen ? AppColors.primary : AppColors.ink,
          ),
        ),
        subtitle: Text(
          note ?? '${sight.kind} · ${sight.ease}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Checkbox(
          key: ValueKey('sky-check-${sight.id}'),
          value: seen,
          onChanged: (_) => onToggle(),
        ),
      ),
    ),
  );
}
