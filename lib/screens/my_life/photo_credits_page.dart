import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/photo_credits.dart';
import '../../theme/app_colors.dart';

/// Thanks to everyone whose photos appear in the app, with each licence.
class PhotoCreditsPage extends StatefulWidget {
  const PhotoCreditsPage({super.key});

  @override
  State<PhotoCreditsPage> createState() => _PhotoCreditsPageState();
}

class _PhotoCreditsPageState extends State<PhotoCreditsPage> {
  List<PhotoCredit>? credits;
  String query = '';

  @override
  void initState() {
    super.initState();
    PhotoCredits.all().then((c) {
      if (mounted) setState(() => credits = c);
    });
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label link copied')));
  }

  @override
  Widget build(BuildContext context) {
    final all = credits;
    final q = query.trim().toLowerCase();
    final shown = [
      for (final c in all ?? const <PhotoCredit>[])
        if (q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.creator.toLowerCase().contains(q))
          c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Photo credits')),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: shown.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return _header(all.length);
                final c = shown[index - 1];
                final newSection =
                    index == 1 || shown[index - 2].section != c.section;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (newSection)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
                        child: Text(
                          c.section,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    _CreditTile(credit: c, onCopy: _copy),
                  ],
                );
              },
            ),
    );
  }

  Widget _header(int count) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Thank you to everyone whose photos help you see what to look for. '
        'These $count photos are used under the licences shown; some were '
        'cropped and resized. The Yoga pose images were made for TriJar with '
        'AI image generation (ChatGPT).',
        style: const TextStyle(color: AppColors.muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('credits-search'),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search a fruit, bird, place or photographer',
        ),
        onChanged: (value) => setState(() => query = value),
      ),
    ],
  );
}

class _CreditTile extends StatelessWidget {
  final PhotoCredit credit;
  final Future<void> Function(String label, String value) onCopy;
  const _CreditTile({required this.credit, required this.onCopy});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              credit.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              'Photo: ${credit.creator}'
              '${credit.platform.isEmpty ? '' : ', via ${credit.platform}'}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            Wrap(
              spacing: 4,
              children: [
                if (credit.licenseUrl.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => onCopy('Licence', credit.licenseUrl),
                    icon: const Icon(Icons.gavel_outlined, size: 16),
                    label: Text(credit.license),
                  ),
                if (credit.source.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => onCopy('Source', credit.source),
                    icon: const Icon(Icons.link, size: 16),
                    label: const Text('Source'),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
