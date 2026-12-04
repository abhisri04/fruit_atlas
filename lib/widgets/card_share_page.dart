import 'package:flutter/material.dart';

import '../models/share_branding_config.dart';
import '../models/share_highlight.dart';
import '../services/share_studio_service.dart';
import '../theme/app_colors.dart';
import '../services/analytics.dart';

/// Preview a card in story or square format and share it as an image.
class CardSharePage extends StatefulWidget {
  final String title;
  final String fileName;
  final String shareText;
  final String? emptyLabel;
  final Widget Function(ShareCardFormat format, ShareBrandingConfig branding)
  card;
  final ShareStudioService service;
  final ShareBrandingConfig branding;
  final Widget? header;
  const CardSharePage({
    super.key,
    required this.title,
    required this.fileName,
    required this.shareText,
    required this.card,
    this.emptyLabel,
    this.header,
    this.service = const ShareStudioService(),
    this.branding = const ShareBrandingConfig(),
  });

  @override
  State<CardSharePage> createState() => _CardSharePageState();
}

class _CardSharePageState extends State<CardSharePage> {
  final boundary = GlobalKey();
  ShareCardFormat format = ShareCardFormat.story;
  bool sharing = false;

  Future<void> _share() async {
    setState(() => sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      await widget.service.shareCard(
        boundaryKey: boundary,
        text: widget.shareText,
        origin: box.localToGlobal(Offset.zero) & box.size,
        fileName: widget.fileName,
      );
      Analytics.shared(widget.fileName.replaceAll('.png', '')).ignore();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to share. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = widget.emptyLabel;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          children: [
            ?widget.header,
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ShareCardFormat>(
                segments: [
                  for (final value in ShareCardFormat.values)
                    ButtonSegment(value: value, label: Text(value.label)),
                ],
                selected: {format},
                onSelectionChanged: sharing
                    ? null
                    : (v) => setState(() => format = v.single),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: RepaintBoundary(
                    key: boundary,
                    child: widget.card(format, widget.branding),
                  ),
                ),
              ),
            ),
            const Text(
              'Only shared when you tap Share.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                key: const ValueKey('card-share-action'),
                onPressed: sharing || empty != null ? null : _share,
                icon: const Icon(Icons.ios_share),
                label: Text(empty ?? (sharing ? 'Preparing…' : 'Share')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The frame every life card shares: gradient, title row, branding.
class LifeCardFrame extends StatelessWidget {
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  final IconData icon;
  final String label;
  final List<Color> colors;
  final Color ink;
  final Color accent;
  final List<Widget> Function(
    bool story,
    TextStyle Function(double, {FontWeight weight}) style,
  )
  children;
  const LifeCardFrame({
    super.key,
    required this.format,
    required this.branding,
    required this.icon,
    required this.label,
    required this.colors,
    required this.ink,
    required this.accent,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final story = format == ShareCardFormat.story;
    TextStyle style(double size, {FontWeight weight = FontWeight.w500}) =>
        TextStyle(
          inherit: false,
          fontFamily: 'Roboto',
          fontSize: size,
          fontWeight: weight,
          height: 1.25,
          color: ink,
        );
    return AspectRatio(
      aspectRatio: story ? 9 / 16 : 1,
      child: FittedBox(
        child: SizedBox(
          width: 360,
          height: story ? 640 : 360,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 18, color: accent),
                        const SizedBox(width: 6),
                        Text(label, style: style(13, weight: FontWeight.w800)),
                      ],
                    ),
                    SizedBox(height: story ? 26 : 12),
                    ...children(story, style),
                    const Spacer(),
                    Align(
                      child: Text(
                        'Made with ${branding.appName} · ${branding.tagline}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style(10)
                            .copyWith(color: ink.withValues(alpha: .6)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
