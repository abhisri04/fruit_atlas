import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/brew.dart';
import '../../services/brew_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_photo_tile.dart';
import '../../widgets/reward_animations.dart';
import 'brews_page.dart';
import '../../widgets/item_picture.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String brewDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// One tea or coffee: where it's from, how it tastes, how to brew it (with a
/// timer), and your own "tried it".
class BrewDetailPage extends StatefulWidget {
  final String brewId;
  const BrewDetailPage({super.key, required this.brewId});

  @override
  State<BrewDetailPage> createState() => _BrewDetailPageState();
}

class _BrewDetailPageState extends State<BrewDetailPage> {
  BrewAtlas? atlas;
  BrewTasting? tasting;
  bool tried = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await BrewService.atlas();
    final ids = await BrewService.triedIds();
    final t = (await BrewService.tastings())[widget.brewId];
    if (!mounted) return;
    setState(() {
      atlas = a;
      tried = ids.contains(widget.brewId);
      tasting = t;
    });
  }

  Future<void> _toggle() async {
    await BrewService.setTried(widget.brewId, !tried);
    await _load();
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: tasting?.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Where did you have it?'),
        content: TextField(
          key: const ValueKey('brew-note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            hintText: 'e.g. a café in Kochi, with Dadi',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('brew-note-save'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (note == null) return;
    await BrewService.setNote(widget.brewId, note);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final a = atlas;
    final b = a?.byId(widget.brewId);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 48),
      body: a == null || b == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Center(
                  child: ItemPicture.hero(
                    reference: 'brew:${widget.brewId}',
                    fallback: BrewBadge(brew: b, size: 72),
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
                if (b.aliases.isNotEmpty)
                  Text(
                    b.aliases.join(' · '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${a.country(b.country).flag}  '
                  '${b.region == null ? '' : '${b.region}, '}'
                  '${a.country(b.country).name}',
                  key: const ValueKey('brew-origin'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(label: Text(b.style)),
                    Chip(
                      label: Text(
                        b.caffeineFree
                            ? 'Caffeine-free'
                            : '${b.caffeine} caffeine',
                      ),
                    ),
                    Chip(label: Text(b.find)),
                    for (final t in b.tastes) Chip(label: Text(t)),
                  ],
                ),
                const SizedBox(height: 14),
                _triedCard(),
                const SizedBox(height: 18),
                Text(
                  b.about,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 18),
                _brewGuide(b),
                _section(
                  'Did you know?',
                  Text(b.fact),
                  icon: Icons.lightbulb_outline,
                ),
              ],
            ),
    );
  }

  Widget _brewGuide(Brew b) => Container(
    key: const ValueKey('brew-guide'),
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: BrewBadge.colorFor(b).withValues(alpha: .08),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How to brew it',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            if (b.tempC case final t?)
              _fact(Icons.thermostat_outlined, '$t°C water'),
            if (b.time case final t?) _fact(Icons.timer_outlined, t),
            if (b.amount.isNotEmpty) _fact(Icons.scale_outlined, b.amount),
          ],
        ),
        const SizedBox(height: 12),
        for (final (n, s) in b.steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('${n + 1}. $s'),
          ),
        if (b.seconds case final s?) ...[
          const SizedBox(height: 6),
          BrewTimer(seconds: s),
        ],
      ],
    ),
  );

  Widget _fact(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: AppColors.muted),
      const SizedBox(width: 4),
      Flexible(child: Text(text)),
    ],
  );

  Widget _triedCard() => Card(
    child: Column(
      children: [
        TactileScale(
          child: CheckboxListTile(
            key: const ValueKey('brew-tried'),
            value: tried,
            onChanged: (_) => _toggle(),
            title: Text(
              tried ? 'Tried' : 'I tried this',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              tried && tasting != null
                  ? 'First tried ${brewDate(tasting!.at)}'
                  : 'One tap adds it to your tea & coffee map.',
            ),
          ),
        ),
        if (tried) ...[
          ListTile(
            key: const ValueKey('brew-note'),
            dense: true,
            leading: const Icon(Icons.edit_note),
            title: Text(
              tasting?.note?.isNotEmpty == true
                  ? tasting!.note!
                  : 'Add where you had it (optional)',
            ),
            onTap: _editNote,
          ),
          LogPhotoTile(reference: 'brew:${widget.brewId}'),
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

/// A steep timer: start it when the water goes in, and it tells you when
/// your cup is ready.
class BrewTimer extends StatefulWidget {
  final int seconds;
  const BrewTimer({super.key, required this.seconds});

  @override
  State<BrewTimer> createState() => _BrewTimerState();
}

class _BrewTimerState extends State<BrewTimer> {
  Timer? timer;
  late int left = widget.seconds;

  bool get running => timer?.isActive ?? false;
  bool get done => left == 0;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (done) left = widget.seconds;
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => left--);
      if (left <= 0) {
        left = 0;
        t.cancel();
        HapticFeedback.mediumImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    });
    setState(() {});
  }

  void _pause() => setState(() => timer?.cancel());

  void _reset() => setState(() {
    timer?.cancel();
    left = widget.seconds;
  });

  @override
  Widget build(BuildContext context) {
    final m = left ~/ 60;
    final s = (left % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: done ? AppColors.completedSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.timer_outlined,
            color: done ? AppColors.primary : AppColors.muted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              done ? 'Ready! Enjoy your cup.' : '$m:$s',
              key: const ValueKey('brew-timer-text'),
              style: TextStyle(
                fontSize: done ? 16 : 24,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (left != widget.seconds || done)
            IconButton(
              key: const ValueKey('brew-timer-reset'),
              tooltip: 'Reset',
              onPressed: _reset,
              icon: const Icon(Icons.replay),
            ),
          FilledButton.tonal(
            key: const ValueKey('brew-timer-start'),
            onPressed: running ? _pause : _start,
            child: Text(
              running
                  ? 'Pause'
                  : done
                  ? 'Again'
                  : left == widget.seconds
                  ? 'Start timer'
                  : 'Resume',
            ),
          ),
        ],
      ),
    );
  }
}
