import 'package:flutter/material.dart';

import '../../models/spice.dart';
import '../../services/spice_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_photo_tile.dart';
import '../../widgets/reward_animations.dart';
import 'spices_page.dart';
import '../../widgets/item_picture.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String spiceDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// One spice or blend: where it's from, how to use it, what it goes into,
/// and your own "cooked with it".
class SpiceDetailPage extends StatefulWidget {
  final String spiceId;
  const SpiceDetailPage({super.key, required this.spiceId});

  @override
  State<SpiceDetailPage> createState() => _SpiceDetailPageState();
}

class _SpiceDetailPageState extends State<SpiceDetailPage> {
  SpiceAtlas? atlas;
  SpiceUse? use;
  bool used = false;
  Set<String> box = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await SpiceService.atlas();
    final ids = await SpiceService.usedIds();
    final u = (await SpiceService.uses())[widget.spiceId];
    final b = await SpiceService.box();
    if (!mounted) return;
    setState(() {
      atlas = a;
      used = ids.contains(widget.spiceId);
      use = u;
      box = b;
    });
  }

  Future<void> _toggle() async {
    await SpiceService.setUsed(widget.spiceId, !used);
    await _load();
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: use?.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What did you cook?'),
        content: TextField(
          key: const ValueKey('spice-note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            hintText: "e.g. Nani's rajma, Sunday biryani",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('spice-note-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (note == null) return;
    await SpiceService.setNote(widget.spiceId, note);
    await _load();
  }

  void _open(Spice s) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => SpiceDetailPage(spiceId: s.id)),
  );

  @override
  Widget build(BuildContext context) {
    final a = atlas;
    final s = a?.byId(widget.spiceId);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 48),
      body: a == null || s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Center(
                  child: ItemPicture.hero(
                    reference: 'spice:${widget.spiceId}',
                    fallback: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: SpiceTile.color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        s.isBlend ? Icons.blender_outlined : Icons.spa_outlined,
                        size: 40,
                        color: SpiceTile.color,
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
                if (s.scientificName.isNotEmpty)
                  Text(
                    s.scientificName,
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
                    Chip(label: Text(s.part)),
                    Chip(label: Text(s.find)),
                    for (final t in s.tastes) Chip(label: Text(t)),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  child: Column(
                    children: [
                      TactileScale(
                        child: CheckboxListTile(
                          key: const ValueKey('spice-used'),
                          value: used,
                          onChanged: (_) => _toggle(),
                          title: Text(
                            used ? 'Cooked with it' : 'I cooked with this',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            used && use != null
                                ? 'First cooked ${spiceDate(use!.at)}'
                                : 'One tap adds it to your spice journey.',
                          ),
                        ),
                      ),
                      if (!s.isBlend)
                        SwitchListTile(
                          key: const ValueKey('spice-in-box'),
                          value: box.contains(s.id),
                          onChanged: (v) async {
                            await SpiceService.setInBox(s.id, v);
                            await _load();
                          },
                          title: const Text('In my spice box'),
                        ),
                      if (used) ...[
                        ListTile(
                          key: const ValueKey('spice-note'),
                          dense: true,
                          leading: const Icon(Icons.edit_note),
                          title: Text(
                            use?.note?.isNotEmpty == true
                                ? use!.note!
                                : 'Add what you cooked (optional)',
                          ),
                          onTap: _editNote,
                        ),
                        LogPhotoTile(reference: 'spice:${widget.spiceId}'),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (s.isBlend) ...[
                  _section(
                    'What goes in it',
                    Column(
                      children: [
                        for (final id in s.blendOf)
                          if (a.byId(id) case final part?)
                            ListTile(
                              key: ValueKey('blend-part-$id'),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                box.contains(id)
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: box.contains(id)
                                    ? AppColors.primary
                                    : AppColors.muted,
                              ),
                              title: Text(
                                part.local.isEmpty
                                    ? part.name
                                    : '${part.name} · ${part.local}',
                              ),
                              onTap: () => _open(part),
                            ),
                      ],
                    ),
                    icon: Icons.blender_outlined,
                  ),
                  Text(
                    'You have ${a.haveFor(s, box)} of ${s.blendOf.length} in your spice box.',
                    key: const ValueKey('blend-have'),
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  _section(
                    'In Indian kitchens',
                    Text(s.indian),
                    icon: Icons.soup_kitchen_outlined,
                  ),
                  _section(
                    'Around the world',
                    Text(s.world),
                    icon: Icons.public,
                  ),
                  _section(
                    'First came from',
                    Text(
                      s.native
                          .map(
                            (c) => '${a.country(c).flag} ${a.country(c).name}',
                          )
                          .join('   '),
                    ),
                    icon: Icons.history_edu_outlined,
                  ),
                  _section(
                    'Grown today in',
                    Text(
                      s.grown
                          .map(
                            (c) => '${a.country(c).flag} ${a.country(c).name}',
                          )
                          .join('   '),
                    ),
                    icon: Icons.agriculture_outlined,
                  ),
                  _section(
                    'Tip',
                    Text(s.tip),
                    icon: Icons.tips_and_updates_outlined,
                  ),
                  if (a.blendsWith(s.id) case final blends
                      when blends.isNotEmpty)
                    _section(
                      'Goes into',
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final b in blends)
                            ActionChip(
                              label: Text(b.name),
                              onPressed: () => _open(b),
                            ),
                        ],
                      ),
                      icon: Icons.blender_outlined,
                    ),
                ],
                _section(
                  'Did you know?',
                  Text(s.fact),
                  icon: Icons.lightbulb_outline,
                ),
              ],
            ),
    );
  }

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
