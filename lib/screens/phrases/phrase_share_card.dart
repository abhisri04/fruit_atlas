import 'package:flutter/material.dart';

import '../../models/phrase.dart';
import '../../models/share_branding_config.dart';
import '../../models/share_highlight.dart';
import '../../widgets/card_share_page.dart';

/// The phrases you know, ready for a card.
class PhraseLog {
  final PhraseBook book;
  final Set<String> learned;
  const PhraseLog(this.book, this.learned);

  List<PhraseLanguage> get languages => book.started(learned);

  String shareText({String appName = 'UPLYFA'}) {
    final n = languages.length;
    return "I've learned ${learned.length} "
        '${learned.length == 1 ? 'phrase' : 'phrases'} in $n Indian '
        '${n == 1 ? 'language' : 'languages'}. Made with $appName.';
  }
}

class PhraseLogCard extends StatelessWidget {
  final PhraseLog log;
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  const PhraseLogCard({
    super.key,
    required this.log,
    this.format = ShareCardFormat.story,
    this.branding = const ShareBrandingConfig(),
  });

  @override
  Widget build(BuildContext context) {
    final langs = log.languages;
    return LifeCardFrame(
      format: format,
      branding: branding,
      icon: Icons.translate,
      label: 'My Languages',
      colors: const [Color(0xFFEDE7FF), Color(0xFFFFE6EF)],
      ink: const Color(0xFF2A1B4A),
      accent: const Color(0xFF6A4BC4),
      children: (story, style) => [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            langs.isEmpty
                ? 'Ready to say hello'
                : '${langs.length} ${langs.length == 1 ? 'language' : 'languages'}',
            style: style(story ? 38 : 30, weight: FontWeight.w900),
          ),
        ),
        Text(
          '${log.learned.length} ${log.learned.length == 1 ? 'phrase' : 'phrases'} learned',
          style: style(14),
        ),
        SizedBox(height: story ? 22 : 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final l in langs.take(story ? 14 : 6))
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l.ownName,
                  style: style(story ? 18 : 15, weight: FontWeight.w800),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
