import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/share_branding_config.dart';
import '../services/india_map_repository.dart';
import 'card_share_page.dart';
import 'india_passport_map.dart';
import '../models/share_highlight.dart';

/// Colours for one category's share card.
class ShareTheme {
  final List<Color> background;
  final Color ink;
  final Color accent;
  final Color soft;

  /// Scenery colours, back to front: sun, far hills, near hills, path.
  final List<Color> scenery;
  final IconData icon;
  const ShareTheme({
    required this.background,
    required this.ink,
    required this.accent,
    required this.soft,
    required this.scenery,
    required this.icon,
  });

  static const nuts = ShareTheme(
    background: [Color(0xFFFFF7EA), Color(0xFFEFD9BC)],
    ink: Color(0xFF3B2412),
    accent: Color(0xFF9A5B2A),
    soft: Color(0xFFE6CBA6),
    scenery: [
      Color(0xFFE8AD51),
      Color(0xFFD9B98F),
      Color(0xFF9A6B3F),
      Color(0xFFF7E8D0),
    ],
    icon: Icons.spa_outlined,
  );
  static const drinks = ShareTheme(
    background: [Color(0xFFEFFAF5), Color(0xFFFFE1CC)],
    ink: Color(0xFF14332B),
    accent: Color(0xFF2E8B6E),
    soft: Color(0xFFBFE3D4),
    scenery: [
      Color(0xFFFFB067),
      Color(0xFF9FD3BF),
      Color(0xFF2E8B6E),
      Color(0xFFEFFAF5),
    ],
    icon: Icons.local_bar_outlined,
  );
  static const brews = ShareTheme(
    background: [Color(0xFFF7F1E4), Color(0xFFDCEBD3)],
    ink: Color(0xFF2E2216),
    accent: Color(0xFF6F4E37),
    soft: Color(0xFFD6C6A8),
    scenery: [
      Color(0xFFE9B861),
      Color(0xFFA9C99A),
      Color(0xFF4E7A45),
      Color(0xFFF1E9D6),
    ],
    icon: Icons.emoji_food_beverage_outlined,
  );
  static const spices = ShareTheme(
    background: [Color(0xFFFFF2E2), Color(0xFFF4C7A0)],
    ink: Color(0xFF3A1B0B),
    accent: Color(0xFFB4532A),
    soft: Color(0xFFF0C9A6),
    scenery: [
      Color(0xFFE7962F),
      Color(0xFFDBA07A),
      Color(0xFFA8492A),
      Color(0xFFFFE9D2),
    ],
    icon: Icons.local_fire_department_outlined,
  );
  static const world = ShareTheme(
    background: [Color(0xFFEEF5FF), Color(0xFFDDEEE3)],
    ink: Color(0xFF13294B),
    accent: Color(0xFF2B5DA8),
    soft: Color(0xFFC6D8F0),
    scenery: [
      Color(0xFFF2B95A),
      Color(0xFFA9C3E2),
      Color(0xFF4F8C7A),
      Color(0xFFEEF5FF),
    ],
    icon: Icons.public,
  );
  static const heritage = ShareTheme(
    background: [Color(0xFFFFF6E8), Color(0xFFF2D9C1)],
    ink: Color(0xFF3B2414),
    accent: Color(0xFFB5652B),
    soft: Color(0xFFEBCDB0),
    scenery: [
      Color(0xFFE8AD51),
      Color(0xFFD7B79C),
      Color(0xFF9C6B4A),
      Color(0xFFFFF3E1),
    ],
    icon: Icons.account_balance_outlined,
  );
  static const birds = ShareTheme(
    background: [Color(0xFFEAF6FF), Color(0xFFE3F2E6)],
    ink: Color(0xFF15302A),
    accent: Color(0xFF3E8E5A),
    soft: Color(0xFFC3E2CB),
    scenery: [
      Color(0xFFF6C35B),
      Color(0xFFA8D0B4),
      Color(0xFF3E8E5A),
      Color(0xFFEAF6FF),
    ],
    icon: Icons.flutter_dash,
  );
  static const sky = ShareTheme(
    background: [Color(0xFF121A33), Color(0xFF34306A)],
    ink: Colors.white,
    accent: Color(0xFFF4EBC8),
    soft: Color(0xFF3F4A7A),
    scenery: [
      Color(0xFFF4EBC8),
      Color(0xFF283058),
      Color(0xFF161D38),
      Color(0xFF3F4A7A),
    ],
    icon: Icons.nightlight_outlined,
  );
  static const phrases = ShareTheme(
    background: [Color(0xFFF1ECFF), Color(0xFFFFE4EE)],
    ink: Color(0xFF2A1B4A),
    accent: Color(0xFF6A4BC4),
    soft: Color(0xFFD9CCF5),
    scenery: [
      Color(0xFFF5B35C),
      Color(0xFFD2C2F0),
      Color(0xFF8C6CD6),
      Color(0xFFF7F2FF),
    ],
    icon: Icons.translate,
  );
  static const recap = ShareTheme(
    background: [Color(0xFFFFF4E0), Color(0xFFF7D9E3)],
    ink: Color(0xFF3A1F2B),
    accent: Color(0xFFB24A6E),
    soft: Color(0xFFF0CAD7),
    scenery: [
      Color(0xFFF2A65A),
      Color(0xFFEDC2CF),
      Color(0xFFB24A6E),
      Color(0xFFFFF4E0),
    ],
    icon: Icons.auto_awesome,
  );
}

/// A number and what it counts, for the stats strip.
class ShareStat {
  final String value;
  final String label;
  const ShareStat(this.value, this.label);
}

/// The frame every category card shares, modelled on the My India Map card:
/// a headline, a progress ring, a big picture, scenery, stats and branding.
class VisualShareCard extends StatelessWidget {
  final ShareCardFormat format;
  final ShareBrandingConfig branding;
  final ShareTheme theme;
  final String title;
  final String subtitle;

  /// 0 to 1, or null for no ring.
  final double? ratio;
  final String? ringTitle;
  final String? ringDetail;
  final Widget Function(bool story) hero;
  final List<ShareStat> stats;

  const VisualShareCard({
    super.key,
    required this.format,
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.hero,
    required this.stats,
    this.branding = const ShareBrandingConfig(),
    this.ratio,
    this.ringTitle,
    this.ringDetail,
  });

  TextStyle _style(double size, {FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        inherit: false,
        fontFamily: 'Roboto',
        height: 1.2,
        fontSize: size,
        fontWeight: weight,
        color: theme.ink,
      );

  Widget _text(String value, double size, {FontWeight? weight}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      value,
      textAlign: TextAlign.center,
      style: _style(size, weight: weight ?? FontWeight.w500),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final story = format == ShareCardFormat.story;
    final ring = ratio == null
        ? null
        : ShareRing(
            ratio: ratio!,
            size: story ? 92 : 78,
            color: theme.accent,
            track: theme.soft,
            ink: theme.ink,
          );
    final header = Row(
      children: [
        Icon(theme.icon, size: 18, color: theme.accent),
        const SizedBox(width: 6),
        _text(branding.appName, 10, weight: FontWeight.w800),
      ],
    );
    final statsStrip = Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: theme.ink == Colors.white ? .08 : .55,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final s in stats)
            Expanded(
              child: Column(
                children: [
                  _text(s.value, 19, weight: FontWeight.w900),
                  _text(s.label, 9),
                ],
              ),
            ),
        ],
      ),
    );
    final footer = Column(
      children: [
        _text('Made with ${branding.appName}', 10, weight: FontWeight.w800),
        _text(branding.tagline, 9),
      ],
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
                  colors: theme.background,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                child: Column(
                  children: [
                    header,
                    SizedBox(height: story ? 18 : 6),
                    _text(title, story ? 30 : 23, weight: FontWeight.w900),
                    const SizedBox(height: 3),
                    _text(subtitle, 11),
                    if (story) ...[
                      if (ring != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ring,
                            const SizedBox(width: 20),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (ringTitle != null)
                                    _text(
                                      ringTitle!,
                                      16,
                                      weight: FontWeight.w800,
                                    ),
                                  if (ringDetail != null) ...[
                                    const SizedBox(height: 6),
                                    _text(ringDetail!, 12),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (ring == null && ringTitle != null) ...[
                        const SizedBox(height: 14),
                        _text(ringTitle!, 26, weight: FontWeight.w900),
                        if (ringDetail != null) _text(ringDetail!, 12),
                      ],
                      const SizedBox(height: 12),
                      Expanded(child: hero(true)),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: HillsScenery(theme.scenery),
                        ),
                      ),
                    ] else ...[
                      if (ring == null && ringTitle != null) ...[
                        const SizedBox(height: 4),
                        _text(ringTitle!, 18, weight: FontWeight.w900),
                      ],
                      const SizedBox(height: 8),
                      Expanded(
                        child: Row(
                          children: [
                            if (ring != null)
                              Expanded(
                                flex: 3,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ring,
                                    if (ringTitle != null) ...[
                                      const SizedBox(height: 6),
                                      _text(
                                        ringTitle!,
                                        11,
                                        weight: FontWeight.w800,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            Expanded(flex: 5, child: hero(false)),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 12,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: HillsScenery(theme.scenery),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    statsStrip,
                    SizedBox(height: story ? 10 : 5),
                    footer,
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

/// A static progress ring with a percentage in the middle.
class ShareRing extends StatelessWidget {
  final double ratio;
  final double size;
  final Color color;
  final Color track;
  final Color ink;
  const ShareRing({
    super.key,
    required this.ratio,
    required this.size,
    required this.color,
    required this.track,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: ratio.clamp(0, 1),
            strokeWidth: 7,
            strokeCap: StrokeCap.round,
            backgroundColor: track,
            color: color,
          ),
        ),
        Text(
          '${(ratio.clamp(0, 1) * 100).round()}%',
          style: TextStyle(
            inherit: false,
            fontFamily: 'Roboto',
            fontSize: size * .24,
            fontWeight: FontWeight.w900,
            color: ink,
          ),
        ),
      ],
    ),
  );
}

/// One passport-style stamp: a flag or icon and a short label.
class ShareStamp {
  final String label;
  final String? emoji;
  final IconData? icon;
  const ShareStamp(this.label, {this.emoji, this.icon});
}

/// A board of round, slightly tilted passport stamps that fills its space.
class StampBoard extends StatelessWidget {
  final List<ShareStamp> stamps;
  final ShareTheme theme;
  final int max;
  const StampBoard({
    super.key,
    required this.stamps,
    required this.theme,
    this.max = 12,
  });

  static const _tilts = [-.12, .08, -.04, .1, -.09, .05, -.07, .12, -.02, .06];

  /// Smallest stamp worth showing; a long record packs stamps down to this
  /// before falling back to a "+N more" stamp.
  static const _minStamp = 58.0;
  static const _most = 30;

  /// The biggest stamp size, and its column count, for [count] stamps.
  static (double, int) _fit(BoxConstraints box, int count) {
    var best = 0.0;
    var cols = 1;
    for (var c = 1; c <= count; c++) {
      final rows = (count / c).ceil();
      final s = min(box.maxWidth / c, box.maxHeight / rows);
      if (s > best) {
        best = s;
        cols = c;
      }
    }
    return (best, cols);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // A long record should still look full, not cut short: show more,
      // smaller stamps when they still read well.
      var limit = max;
      while (limit < stamps.length &&
          limit < _most &&
          _fit(box, limit + 1).$1 >= _minStamp) {
        limit++;
      }
      final extra = stamps.length > limit ? stamps.length - (limit - 1) : 0;
      final shown = extra > 0 ? stamps.take(limit - 1).toList() : stamps;
      final count = shown.length + (extra > 0 ? 1 : 0);
      if (count == 0) {
        return Center(child: Icon(theme.icon, size: 64, color: theme.soft));
      }
      // Pick the number of columns that gives the biggest stamps.
      final (best, cols) = _fit(box, count);
      final size = min(best, 104.0);
      final cells = [
        for (final (i, s) in shown.indexed) _stamp(s, size, i),
        if (extra > 0) _stamp(ShareStamp('+$extra more'), size, shown.length),
      ];
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < (cells.length / cols).ceil(); r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: cells.skip(r * cols).take(cols).toList(),
              ),
          ],
        ),
      );
    },
  );

  Widget _stamp(ShareStamp s, double size, int i) {
    final colors = [theme.accent, theme.ink, theme.scenery[2]];
    final color = colors[i % colors.length];
    final inner = size * .84;
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Transform.rotate(
          angle: _tilts[i % _tilts.length],
          child: Container(
            width: inner,
            height: inner,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: .55),
              border: Border.all(color: color.withValues(alpha: .8), width: 2),
            ),
            padding: EdgeInsets.all(inner * .1),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: .45)),
              ),
              padding: EdgeInsets.all(inner * .06),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (s.emoji != null)
                    Text(
                      s.emoji!,
                      style: TextStyle(inherit: false, fontSize: inner * .26),
                    )
                  else if (s.icon != null)
                    Icon(s.icon, size: inner * .26, color: color),
                  SizedBox(height: inner * .03),
                  SizedBox(
                    width: inner * .64,
                    height: inner * .26,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        stampLines(s.label.toUpperCase()),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          inherit: false,
                          fontFamily: 'Roboto',
                          height: 1.05,
                          fontSize: inner * .11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: .4,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Splits a label into at most two lines, only between words, as evenly as
/// possible: "Virgin Pina Colada" becomes "Virgin" over "Pina Colada".
String stampLines(String label) {
  final words = label.split(' ');
  if (words.length < 2) return label;
  var best = label;
  var bestWidth = label.length;
  for (var i = 1; i < words.length; i++) {
    final a = words.take(i).join(' ');
    final b = words.skip(i).join(' ');
    final w = max(a.length, b.length);
    if (w < bestWidth) {
      bestWidth = w;
      best = '$a\n$b';
    }
  }
  return best;
}

/// Speech bubbles, each a word in its own script.
class BubbleCloud extends StatelessWidget {
  final List<(String, String)> words;
  final ShareTheme theme;
  final int max;
  const BubbleCloud({
    super.key,
    required this.words,
    required this.theme,
    this.max = 14,
  });

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) {
      return Center(child: Icon(theme.icon, size: 64, color: theme.soft));
    }
    final shown = words.take(max).toList();
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 320,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 12,
            children: [
              for (final (i, (word, under)) in shown.indexed)
                Transform.rotate(
                  angle: StampBoard._tilts[i % StampBoard._tilts.length] * .6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: i.isEven
                          ? Colors.white.withValues(alpha: .85)
                          : theme.accent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                        bottomLeft: Radius.circular(4),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          word,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: i.isEven ? theme.ink : Colors.white,
                          ),
                        ),
                        Text(
                          under,
                          style: TextStyle(
                            inherit: false,
                            fontFamily: 'Roboto',
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: (i.isEven ? theme.ink : Colors.white)
                                .withValues(alpha: .7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A grid of the user's own photos, or nothing if there are none.
class PhotoCollage extends StatelessWidget {
  final List<Uint8List> photos;
  const PhotoCollage({super.key, required this.photos});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final shown = photos.take(4).toList();
      Widget tile(Uint8List p, double w, double h, double tilt) =>
          Transform.rotate(
            angle: tilt,
            child: Container(
              width: w,
              height: h,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(color: Color(0x22000000), blurRadius: 6),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.memory(
                  p,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
            ),
          );
      final cols = shown.length == 1 ? 1 : 2;
      final rows = (shown.length / cols).ceil();
      final w = box.maxWidth / cols - 10;
      final h = box.maxHeight / rows - 10;
      final side = min(w, h);
      return Center(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (i, p) in shown.indexed)
              tile(p, side, side, StampBoard._tilts[i] * .5),
          ],
        ),
      );
    },
  );
}

/// Rolling hills and a sun, in a category's colours.
class HillsScenery extends CustomPainter {
  final List<Color> colors;
  const HillsScenery(this.colors);

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawCircle(
      Offset(s.width * .78, s.height * .3),
      s.height * .2,
      Paint()..color = colors[0],
    );
    final far = Path()
      ..moveTo(0, s.height)
      ..lineTo(s.width * .16, s.height * .25)
      ..lineTo(s.width * .33, s.height * .62)
      ..lineTo(s.width * .5, s.height * .1)
      ..lineTo(s.width * .72, s.height * .78)
      ..lineTo(s.width, s.height * .38)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(far, Paint()..color = colors[1]);
    final near = Path()
      ..moveTo(0, s.height * .8)
      ..quadraticBezierTo(
        s.width * .3,
        s.height * .4,
        s.width * .5,
        s.height * .9,
      )
      ..quadraticBezierTo(s.width * .8, s.height * .5, s.width, s.height * .75)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(near, Paint()..color = colors[2]);
    final path = Path()
      ..moveTo(s.width * .55, s.height * .7)
      ..quadraticBezierTo(s.width * .35, s.height * .85, s.width * .6, s.height)
      ..lineTo(s.width * .77, s.height)
      ..quadraticBezierTo(
        s.width * .47,
        s.height * .85,
        s.width * .55,
        s.height * .7,
      );
    canvas.drawPath(path, Paint()..color = colors[3]);
  }

  @override
  bool shouldRepaint(HillsScenery old) => old.colors != colors;
}

/// A meadow scene with one flying bird for each bird spotted.
class MeadowHero extends StatelessWidget {
  final int birds;
  final List<String> names;
  final ShareTheme theme;
  const MeadowHero({
    super.key,
    required this.birds,
    required this.names,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: CustomPaint(painter: _MeadowPainter(birds, theme)),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 6,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n in names.take(6))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  n,
                  style: TextStyle(
                    inherit: false,
                    fontFamily: 'Roboto',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _MeadowPainter extends CustomPainter {
  final int birds;
  final ShareTheme theme;
  const _MeadowPainter(this.birds, this.theme);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Random(7);
    // Trees along the bottom.
    for (var i = 0; i < 5; i++) {
      final x = s.width * (.08 + i * .21);
      final base = s.height * .72;
      canvas.drawRect(
        Rect.fromLTWH(x - 2, base, 4, s.height * .12),
        Paint()..color = theme.ink.withValues(alpha: .35),
      );
      canvas.drawCircle(
        Offset(x, base - 4),
        s.height * (.07 + r.nextDouble() * .04),
        Paint()..color = theme.accent.withValues(alpha: .25 + i % 2 * .15),
      );
    }
    // A flying bird for each bird seen, up to 40.
    final pen = Paint()
      ..color = theme.ink.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < min(birds, 40); i++) {
      final x = s.width * (.06 + r.nextDouble() * .88);
      final y = s.height * (.06 + r.nextDouble() * .5);
      final w = 6 + r.nextDouble() * 7;
      final bird = Path()
        ..moveTo(x - w, y)
        ..quadraticBezierTo(x - w / 2, y - w * .6, x, y)
        ..quadraticBezierTo(x + w / 2, y - w * .6, x + w, y);
      canvas.drawPath(bird, pen);
    }
  }

  @override
  bool shouldRepaint(_MeadowPainter old) => old.birds != birds;
}

/// A night sky with the Moon and one bright star for each sight seen.
class StarfieldHero extends StatelessWidget {
  final int seen;
  final List<String> names;
  final ShareTheme theme;
  const StarfieldHero({
    super.key,
    required this.seen,
    required this.names,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: CustomPaint(painter: _StarPainter(seen, theme))),
      Positioned(
        left: 0,
        right: 0,
        bottom: 6,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n in names.take(6))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  border: Border.all(color: theme.accent.withValues(alpha: .5)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  n,
                  style: TextStyle(
                    inherit: false,
                    fontFamily: 'Roboto',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.accent,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _StarPainter extends CustomPainter {
  final int seen;
  final ShareTheme theme;
  const _StarPainter(this.seen, this.theme);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Random(11);
    final faint = Paint()..color = Colors.white.withValues(alpha: .45);
    for (var i = 0; i < 90; i++) {
      canvas.drawCircle(
        Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * .8),
        r.nextDouble() * 1.1 + .3,
        faint,
      );
    }
    // The Moon.
    canvas.drawCircle(
      Offset(s.width * .82, s.height * .14),
      s.height * .07,
      Paint()..color = theme.accent,
    );
    canvas.drawCircle(
      Offset(s.width * .85, s.height * .12),
      s.height * .065,
      Paint()..color = theme.background.first,
    );
    // Bright stars in small constellations, one star per sight seen.
    final bright = Paint()..color = theme.accent;
    final line = Paint()
      ..color = theme.accent.withValues(alpha: .4)
      ..strokeWidth = 1.1;
    final groups = (min(seen, 30) / 5).ceil();
    var placed = 0;
    for (var g = 0; g < groups; g++) {
      final centre = Offset(
        s.width * (.14 + (g % 3) * .33 + r.nextDouble() * .08),
        s.height * (.18 + (g ~/ 3) * .26 + r.nextDouble() * .06),
      );
      Offset? last;
      for (var i = 0; i < 5 && placed < min(seen, 30); i++, placed++) {
        final p =
            centre +
            Offset(
              (r.nextDouble() - .5) * s.width * .22,
              (r.nextDouble() - .5) * s.height * .16,
            );
        if (last != null) canvas.drawLine(last, p, line);
        canvas.drawCircle(p, 2.8, bright);
        last = p;
      }
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.seen != seen;
}

/// The India map with the states you've reached filled in.
class IndiaStatesHero extends StatelessWidget {
  final List<IndiaMapRegion> regions;
  final Set<String> states;
  final ShareTheme theme;
  const IndiaStatesHero({
    super.key,
    required this.regions,
    required this.states,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _IndiaPainter(regions, states, theme),
    child: const SizedBox.expand(),
  );
}

class _IndiaPainter extends CustomPainter {
  final List<IndiaMapRegion> regions;
  final Set<String> states;
  final ShareTheme theme;
  const _IndiaPainter(this.regions, this.states, this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Paint()
      ..color = theme.background.first
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7;
    for (final region in regions) {
      final path = IndiaPassportMap.fittedPath(region, size);
      final on = states.contains(region.stateId);
      canvas.drawPath(
        path,
        Paint()..color = on ? theme.accent : theme.soft.withValues(alpha: .8),
      );
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(_IndiaPainter old) => true;
}

/// Themes for the older categories, built from one accent colour.
ShareTheme themeFor(Color accent, IconData icon) => ShareTheme(
  background: [
    Color.lerp(accent, Colors.white, .92)!,
    Color.lerp(accent, Colors.white, .74)!,
  ],
  ink: Color.lerp(accent, Colors.black, .72)!,
  accent: Color.lerp(accent, Colors.black, .12)!,
  soft: Color.lerp(accent, Colors.white, .62)!,
  scenery: [
    const Color(0xFFF2B35C),
    Color.lerp(accent, Colors.white, .55)!,
    Color.lerp(accent, Colors.black, .1)!,
    Color.lerp(accent, Colors.white, .9)!,
  ],
  icon: icon,
);

/// Open the share preview for a card.
Future<void> openShareCard(
  BuildContext context, {
  required String title,
  required String fileName,
  required String shareText,
  required bool empty,
  required String emptyLabel,
  required Widget Function(ShareCardFormat format, ShareBrandingConfig branding)
  card,
}) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => CardSharePage(
      title: title,
      fileName: fileName,
      shareText: shareText,
      emptyLabel: empty ? emptyLabel : null,
      card: card,
    ),
  ),
);

/// A shelf of book spines, one for each book read.
class BookShelfHero extends StatelessWidget {
  final List<String> titles;
  final ShareTheme theme;
  final int max;
  const BookShelfHero({
    super.key,
    required this.titles,
    required this.theme,
    this.max = 14,
  });

  static const _perShelf = 7;

  @override
  Widget build(BuildContext context) {
    if (titles.isEmpty) {
      return Center(child: Icon(theme.icon, size: 64, color: theme.soft));
    }
    final colors = [
      theme.accent,
      theme.ink,
      theme.scenery[2],
      const Color(0xFF3F6E8C),
      const Color(0xFF8C3F4E),
      const Color(0xFF5E7A3A),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final perShelf = (box.maxWidth / 38).floor().clamp(3, _perShelf);
        final spine = min(34.0, box.maxWidth / perShelf - 4);
        final shown = titles.take(max).toList();
        final shelves = (shown.length / perShelf).ceil();
        final shelfHeight = min(box.maxHeight / shelves, 170.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var s = 0; s < shelves; s++)
              SizedBox(
                height: shelfHeight,
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final (i, t)
                              in shown
                                  .skip(s * perShelf)
                                  .take(perShelf)
                                  .indexed)
                            Container(
                              width: spine,
                              height:
                                  (shelfHeight - 12) *
                                  (.72 + ((i * 37 + s * 11) % 28) / 100),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: colors[(i + s * 3) % colors.length],
                                borderRadius: BorderRadius.circular(3),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: Center(
                                  child: Text(
                                    t,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      inherit: false,
                                      fontFamily: 'Roboto',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: theme.ink.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A row of pots, one plant growing in each.
class GardenSceneHero extends StatelessWidget {
  final int plants;
  final List<String> names;
  final ShareTheme theme;
  const GardenSceneHero({
    super.key,
    required this.plants,
    required this.names,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: CustomPaint(painter: _GardenPainter(plants, theme)),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 4,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final n in names.take(6))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  n,
                  style: TextStyle(
                    inherit: false,
                    fontFamily: 'Roboto',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _GardenPainter extends CustomPainter {
  final int plants;
  final ShareTheme theme;
  const _GardenPainter(this.plants, this.theme);

  @override
  void paint(Canvas canvas, Size s) {
    final n = plants.clamp(1, 8);
    final r = Random(5);
    final pot = Paint()..color = const Color(0xFFC27A4A);
    final rim = Paint()..color = const Color(0xFFA8623A);
    final stem = Paint()
      ..color = theme.accent
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final leaf = Paint()..color = theme.accent;
    final leafLight = Paint()..color = theme.scenery[1];
    final w = s.width / n;
    final potW = min(w * .62, 70.0);
    final potH = potW * .8;
    final ground = s.height * .95;
    for (var i = 0; i < n; i++) {
      final cx = w * (i + .5);
      final top = ground - potH;
      final body = Path()
        ..moveTo(cx - potW / 2, top)
        ..lineTo(cx + potW / 2, top)
        ..lineTo(cx + potW * .38, ground)
        ..lineTo(cx - potW * .38, ground)
        ..close();
      final height = s.height * (.25 + r.nextDouble() * .25);
      canvas.drawLine(Offset(cx, top), Offset(cx, top - height), stem);
      for (var j = 0; j < 3; j++) {
        final y = top - height * (.3 + j * .3);
        final side = j.isEven ? 1 : -1;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + side * potW * .22, y),
            width: potW * .42,
            height: potW * .2,
          ),
          j == 1 ? leafLight : leaf,
        );
      }
      if (i.isEven) {
        canvas.drawCircle(
          Offset(cx, top - height),
          potW * .12,
          Paint()..color = const Color(0xFFF2B35C),
        );
      }
      canvas.drawPath(body, pot);
      canvas.drawRect(
        Rect.fromLTWH(cx - potW * .55, top - 6, potW * 1.1, 8),
        rim,
      );
    }
  }

  @override
  bool shouldRepaint(_GardenPainter old) => old.plants != plants;
}

/// One ticket on a [TicketBoard]: a film or a show, with a line under it.
class ShareTicket {
  final String title;
  final String detail;
  const ShareTicket(this.title, this.detail);
}

/// A loose stack of ticket stubs, for films and live shows you've watched.
class TicketBoard extends StatelessWidget {
  final List<ShareTicket> tickets;
  final ShareTheme theme;
  final int max;
  const TicketBoard({
    super.key,
    required this.tickets,
    required this.theme,
    this.max = 6,
  });

  static const _tilts = [-.035, .03, -.02, .04, -.03, .02, -.04, .025];

  /// Shortest ticket worth showing in the two-column layout.
  static const _minTicket = 44.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Two columns only where there's width for readable stubs (the tall
      // story card); the square card keeps one roomy column.
      if (tickets.length > max && box.maxWidth >= 260) {
        final perColumn = (box.maxHeight / _minTicket).floor();
        if (perColumn * 2 > max) return _twoColumns(box, perColumn);
      }
      final extra = tickets.length > max ? tickets.length - (max - 1) : 0;
      final shown = extra > 0 ? tickets.take(max - 1).toList() : tickets;
      final rows = [
        ...shown,
        if (extra > 0) ShareTicket('+$extra more', '${tickets.length} in all'),
      ];
      if (rows.isEmpty) {
        return Center(child: Icon(theme.icon, size: 64, color: theme.soft));
      }
      final height = min(box.maxHeight / rows.length, 96.0);
      final width = min(box.maxWidth * .92, height * 4.6);
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, t) in rows.indexed)
              Transform.rotate(
                angle: _tilts[i % _tilts.length],
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: height * .07),
                    child: _ticket(t, i),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  /// A long watch list: two columns of smaller stubs, so the card shows
  /// the record rather than a "+15 more" stub.
  Widget _twoColumns(BoxConstraints box, int perColumn) {
    final room = perColumn * 2;
    final extra = tickets.length > room ? tickets.length - (room - 1) : 0;
    final cells = [
      ...(extra > 0 ? tickets.take(room - 1) : tickets),
      if (extra > 0) ShareTicket('+$extra more', '${tickets.length} in all'),
    ];
    final rows = (cells.length / 2).ceil();
    final height = min(box.maxHeight / rows, 72.0);
    final width = box.maxWidth * .48;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < rows; r++)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var c = 0; c < 2; c++)
                  if (r * 2 + c < cells.length)
                    Transform.rotate(
                      angle: _tilts[(r * 2 + c) % _tilts.length] * .6,
                      child: SizedBox(
                        width: width,
                        height: height,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: height * .07,
                            horizontal: width * .02,
                          ),
                          child: _ticket(cells[r * 2 + c], r * 2 + c),
                        ),
                      ),
                    )
                  else
                    SizedBox(width: width),
              ],
            ),
        ],
      ),
    );
  }

  Widget _ticket(ShareTicket t, int i) {
    final colors = [theme.accent, theme.ink, theme.scenery[2]];
    final color = colors[i % colors.length];
    return CustomPaint(
      painter: _TicketPainter(color),
      child: LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight;
          return Row(
            children: [
              SizedBox(
                width: h * 1.05,
                child: Center(
                  child: Icon(theme.icon, color: Colors.white, size: h * .42),
                ),
              ),
              SizedBox(width: h * .18),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: h * .22),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.title,
                          maxLines: 1,
                          style: TextStyle(
                            inherit: false,
                            fontFamily: 'Roboto',
                            fontSize: h * .3,
                            fontWeight: FontWeight.w800,
                            color: theme.ink,
                          ),
                        ),
                      ),
                      if (t.detail.isNotEmpty)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            t.detail.toUpperCase(),
                            maxLines: 1,
                            style: TextStyle(
                              inherit: false,
                              fontFamily: 'Roboto',
                              fontSize: h * .16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: color,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A ticket: a coloured stub on the left, perforation, and a light body,
/// with half-circle notches cut where the two meet.
class _TicketPainter extends CustomPainter {
  final Color color;
  const _TicketPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height * .12;
    final stub = size.height * 1.05;
    final notch = size.height * .13;
    final shape = Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)),
      ),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(stub, 0), radius: notch))
        ..addOval(
          Rect.fromCircle(center: Offset(stub, size.height), radius: notch),
        ),
    );
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, stub, size.height),
      Paint()..color = color,
    );
    canvas.restore();
    canvas.drawPath(
      shape,
      Paint()
        ..color = color.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final dash = Paint()
      ..color = color.withValues(alpha: .5)
      ..strokeWidth = 1.5;
    for (var y = notch + 3; y < size.height - notch - 3; y += 7) {
      canvas.drawLine(Offset(stub + 4, y), Offset(stub + 4, y + 3.5), dash);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter old) => old.color != color;
}
