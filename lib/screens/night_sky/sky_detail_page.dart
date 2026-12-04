import 'package:flutter/material.dart';

import '../../models/night_sky.dart';
import '../../services/sky_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_photo_tile.dart';
import '../../widgets/reward_animations.dart';
import 'night_sky_page.dart';
import '../../widgets/item_picture.dart';

String skyDate(DateTime d) =>
    '${d.day} ${monthNames[d.month - 1].substring(0, 3)} ${d.year}';

/// One sight: where and when to look, how easy it is, and your own sighting.
class SkyDetailPage extends StatefulWidget {
  final String sightId;
  const SkyDetailPage({super.key, required this.sightId});

  @override
  State<SkyDetailPage> createState() => _SkyDetailPageState();
}

class _SkyDetailPageState extends State<SkyDetailPage> {
  SkyAtlas? atlas;
  SkySighting? sighting;
  bool seen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await SkyService.atlas();
    final ids = await SkyService.seenIds();
    final s = (await SkyService.sightings())[widget.sightId];
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = ids.contains(widget.sightId);
      sighting = s;
    });
  }

  Future<void> _toggle() async {
    await SkyService.setSeen(widget.sightId, !seen);
    await _load();
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: sighting?.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Where did you see it?'),
        content: TextField(
          key: const ValueKey('sky-note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            hintText: 'e.g. from the terrace, camping in Spiti',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('sky-note-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (note == null) return;
    await SkyService.setNote(widget.sightId, note);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = atlas?.byId(widget.sightId);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 48),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Center(
                  child: ItemPicture.hero(
                    reference: 'sky:${widget.sightId}',
                    fallback: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFF34406A).withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        SkyTile.iconFor(s.kind),
                        size: 40,
                        color: const Color(0xFF34406A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (s.local.isNotEmpty && s.local != s.name)
                  Text(
                    s.local,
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
                    Chip(label: Text(s.ease)),
                    Chip(label: Text(s.monthsLabel)),
                  ],
                ),
                const SizedBox(height: 14),
                _seenCard(),
                const SizedBox(height: 18),
                Text(
                  s.about,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 18),
                if (s.meteors case final m?)
                  Container(
                    key: const ValueKey('sky-shower'),
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF34406A).withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Peaks around ${m.day} ${monthNames[m.month - 1]} every year',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Up to about ${m.rate} meteors an hour under a dark, '
                          'moonless sky. They seem to come from ${m.radiant}.',
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Left behind by ${m.parent}.',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                _section(
                  'Where to look',
                  Text(s.where),
                  icon: Icons.explore_outlined,
                ),
                _section(
                  'Tip',
                  Text(s.tip),
                  icon: Icons.tips_and_updates_outlined,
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

  Widget _seenCard() => Card(
    child: Column(
      children: [
        TactileScale(
          child: CheckboxListTile(
            key: const ValueKey('sky-seen'),
            value: seen,
            onChanged: (_) => _toggle(),
            title: Text(
              seen ? 'Seen' : 'I saw this',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              seen && sighting != null
                  ? 'First seen ${skyDate(sighting!.at)}'
                  : 'One tap adds it to your night sky.',
            ),
          ),
        ),
        if (seen) ...[
          ListTile(
            key: const ValueKey('sky-note'),
            dense: true,
            leading: const Icon(Icons.edit_note),
            title: Text(
              sighting?.note?.isNotEmpty == true
                  ? sighting!.note!
                  : 'Add where you saw it (optional)',
            ),
            onTap: _editNote,
          ),
          LogPhotoTile(reference: 'sky:${widget.sightId}'),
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
