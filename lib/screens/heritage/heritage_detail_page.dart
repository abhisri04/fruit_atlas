import 'package:flutter/material.dart';

import '../../models/heritage_site.dart';
import '../../services/heritage_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_photo_tile.dart';
import '../../widgets/reward_animations.dart';
import 'heritage_page.dart';
import '../../widgets/item_picture.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String heritageDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// One World Heritage Site: plan a visit, what not to miss, and your own
/// visit, which stamps the state in your India Passport.
class HeritageDetailPage extends StatefulWidget {
  final String siteId;
  const HeritageDetailPage({super.key, required this.siteId});

  @override
  State<HeritageDetailPage> createState() => _HeritageDetailPageState();
}

class _HeritageDetailPageState extends State<HeritageDetailPage> {
  HeritageAtlas? atlas;
  HeritageVisit? visit;
  bool seen = false;
  bool want = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await HeritageService.atlas();
    final ids = await HeritageService.visitedIds();
    final v = (await HeritageService.visits())[widget.siteId];
    final w = await HeritageService.wantToGo();
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = ids.contains(widget.siteId);
      visit = v;
      want = w.contains(widget.siteId);
    });
  }

  Future<void> _toggle() async {
    await HeritageService.setVisited(widget.siteId, !seen);
    await _load();
  }

  Future<void> _toggleWant() async {
    await HeritageService.setWantToGo(widget.siteId, !want);
    await _load();
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: visit?.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('A note about your visit'),
        content: TextField(
          key: const ValueKey('heritage-note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            hintText: 'e.g. school trip, with the family at sunrise',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('heritage-note-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (note == null) return;
    await HeritageService.setNote(widget.siteId, note);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = atlas?.byId(widget.siteId);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        actions: [
          if (s != null && !seen)
            IconButton(
              key: const ValueKey('heritage-want'),
              tooltip: want ? 'Remove from want to go' : 'Want to go',
              icon: Icon(want ? Icons.bookmark : Icons.bookmark_add_outlined),
              onPressed: _toggleWant,
            ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Center(
                  child: ItemPicture.hero(
                    reference: 'heritage:${widget.siteId}',
                    photoId: widget.siteId,
                    fallback: HeritageBadge(site: s, size: 72),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (s.aliases.isNotEmpty)
                  Text(
                    s.aliases.join(' · '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                const SizedBox(height: 4),
                Text(
                  s.stateNames.join(', '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(label: Text(s.kind)),
                    Chip(label: Text('Listed ${s.year}')),
                    if (s.era case final era?) Chip(label: Text(era)),
                  ],
                ),
                const SizedBox(height: 14),
                _visitCard(s),
                const SizedBox(height: 18),
                Text(
                  s.about,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 18),
                _plan(s),
                _section(
                  "Don't miss",
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final h in s.highlights)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('• $h'),
                        ),
                    ],
                  ),
                  icon: Icons.star_outline,
                ),
                _section(
                  'Did you know?',
                  Text(s.fact),
                  icon: Icons.lightbulb_outline,
                ),
              ],
            ),
    );
  }

  Widget _plan(HeritageSite s) => Container(
    key: const ValueKey('heritage-plan'),
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: HeritageBadge.colorFor(s.kind).withValues(alpha: .08),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Plan a visit',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 10),
        _row(Icons.location_city_outlined, 'Nearest city', s.gateway),
        _row(Icons.wb_sunny_outlined, 'Best time', s.season),
        _row(Icons.schedule, 'Time to spend', s.time),
      ],
    ),
  );

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _visitCard(HeritageSite s) => Card(
    child: Column(
      children: [
        TactileScale(
          child: CheckboxListTile(
            key: const ValueKey('heritage-visited'),
            value: seen,
            onChanged: (_) => _toggle(),
            title: Text(
              seen ? 'Visited' : 'I visited this',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              seen && visit != null
                  ? 'Visited ${heritageDate(visit!.at)}'
                  : 'Stamps ${s.stateNames.join(' and ')} in your India Passport.',
            ),
          ),
        ),
        if (seen) ...[
          ListTile(
            key: const ValueKey('heritage-note'),
            dense: true,
            leading: const Icon(Icons.edit_note),
            title: Text(
              visit?.note?.isNotEmpty == true
                  ? visit!.note!
                  : 'Add a note about your visit (optional)',
            ),
            onTap: _editNote,
          ),
          LogPhotoTile(reference: 'heritage:${widget.siteId}'),
        ],
      ],
    ),
  );

  Widget _section(String title, Widget body, {required IconData icon}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  body,
                ],
              ),
            ),
          ],
        ),
      );
}
