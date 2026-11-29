import 'package:flutter/material.dart';

import '../../models/bird.dart';
import '../../services/bird_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_photo_tile.dart';
import '../../widgets/reward_animations.dart';
import '../heritage/heritage_detail_page.dart';
import 'birds_page.dart';
import '../../widgets/item_picture.dart';

String birdDate(DateTime d) =>
    '${d.day} ${monthNames[d.month - 1].substring(0, 3)} ${d.year}';

/// One bird: how to recognise it, its call, where and when to look, and your
/// own sighting.
class BirdDetailPage extends StatefulWidget {
  final String birdId;
  const BirdDetailPage({super.key, required this.birdId});

  @override
  State<BirdDetailPage> createState() => _BirdDetailPageState();
}

class _BirdDetailPageState extends State<BirdDetailPage> {
  BirdAtlas? atlas;
  BirdSighting? sighting;
  bool seen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await BirdService.atlas();
    final ids = await BirdService.seenIds();
    final s = (await BirdService.sightings())[widget.birdId];
    if (!mounted) return;
    setState(() {
      atlas = a;
      seen = ids.contains(widget.birdId);
      sighting = s;
    });
  }

  Future<void> _toggle() async {
    await BirdService.setSeen(widget.birdId, !seen);
    await _load();
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: sighting?.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Where did you see it?'),
        content: TextField(
          key: const ValueKey('bird-note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            hintText: 'e.g. the neem tree outside, Sultanpur lake',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('bird-note-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (note == null) return;
    await BirdService.setNote(widget.birdId, note);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final b = atlas?.byId(widget.birdId);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 48),
      body: b == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Center(
                  child: ItemPicture.hero(
                    reference: 'bird:${widget.birdId}',
                    photoId: widget.birdId,
                    fallback: BirdBadge(bird: b, size: 72),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  b.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  b.local,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  b.scientificName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontStyle: FontStyle.italic,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(label: Text(b.group)),
                    Chip(label: Text(b.size)),
                    Chip(label: Text(b.rarity)),
                    if (b.isThreatened)
                      Chip(
                        key: const ValueKey('bird-threatened'),
                        avatar: const Icon(Icons.shield_outlined, size: 16),
                        label: Text(b.status),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _seenCard(),
                const SizedBox(height: 18),
                _section(
                  'How to recognise it',
                  Text(b.identify),
                  icon: Icons.visibility_outlined,
                ),
                _section('Listen for', Text(b.call), icon: Icons.graphic_eq),
                _section(
                  'Where and when',
                  Text(
                    '${b.regions.join(', ')}. ${b.season}'
                    '${b.months.length == 12 ? '' : ': ${b.monthsLabel}'}.',
                    key: const ValueKey('bird-where-when'),
                  ),
                  icon: Icons.place_outlined,
                ),
                if (b.places.isNotEmpty)
                  _section(
                    'Good places to look',
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in b.places)
                          ActionChip(
                            key: ValueKey('bird-place-${p.heritageId}'),
                            avatar: const Icon(
                              Icons.account_balance_outlined,
                              size: 16,
                            ),
                            label: Text(p.name),
                            onPressed: p.heritageId == null
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => HeritageDetailPage(
                                        siteId: p.heritageId!,
                                      ),
                                    ),
                                  ),
                          ),
                      ],
                    ),
                    icon: Icons.travel_explore,
                  ),
                _section(
                  'Did you know?',
                  Text(b.fact),
                  icon: Icons.lightbulb_outline,
                ),
                if (b.isThreatened)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6EA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'This bird needs protecting. Watch from a distance, keep '
                      'quiet near nests, and never share exact nest locations.',
                    ),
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
            key: const ValueKey('bird-seen'),
            value: seen,
            onChanged: (_) => _toggle(),
            title: Text(
              seen ? 'Spotted' : 'I spotted this',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              seen && sighting != null
                  ? 'First spotted ${birdDate(sighting!.at)}'
                  : 'One tap adds it to your bird list.',
            ),
          ),
        ),
        if (seen) ...[
          ListTile(
            key: const ValueKey('bird-note'),
            dense: true,
            leading: const Icon(Icons.edit_note),
            title: Text(
              sighting?.note?.isNotEmpty == true
                  ? sighting!.note!
                  : 'Add where you saw it (optional)',
            ),
            onTap: _editNote,
          ),
          LogPhotoTile(reference: 'bird:${widget.birdId}'),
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
