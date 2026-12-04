import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The everyday "added to your jar" moment: a marble flies from where you
/// tapped into a small jar in the corner, the lid opens and closes, and the
/// jar gives a little bounce. About 1.2 seconds, and it never blocks a tap.
class JarDrop extends StatelessWidget {
  /// 0 to 1 through the animation.
  final double progress;

  /// Where the marble starts, in this widget's coordinates; null flies it
  /// up from the bottom of the screen.
  final Offset? origin;

  /// The marble that's flying in now.
  final Color marble;

  /// Marbles already dropped in this run (quick repeat ticks).
  final List<Color> added;

  final bool reducedMotion;

  const JarDrop({
    super.key,
    required this.progress,
    required this.marble,
    this.origin,
    this.added = const [],
    this.reducedMotion = false,
  });

  static const jarSize = Size(44, 52);

  /// Where the jar sits: bottom right, clear of the navigation bar.
  static Offset jarTopLeft(Size screen, EdgeInsets padding) => Offset(
    screen.width - jarSize.width - 18,
    screen.height - padding.bottom - 84 - jarSize.height,
  );

  static double _segment(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final padding = MediaQuery.maybeOf(context)?.padding ?? EdgeInsets.zero;
      final size = box.biggest;
      final jarAt = jarTopLeft(size, padding);
      final mouth = jarAt + Offset(jarSize.width / 2, 10);
      final t = reducedMotion ? .6 : progress;

      // Jar: pops in, stays, fades out at the end.
      final appear = Curves.easeOutBack.transform(_segment(t, 0, .14));
      final leave = _segment(t, .86, 1);
      final jarOpacity = (appear.clamp(0.0, 1.0) * (1 - leave)).toDouble();
      final jarScale = .6 + .4 * appear;

      // Lid: opens as the marble arrives, closes after it lands.
      final open = Curves.easeOut.transform(_segment(t, .14, .32));
      final close = Curves.easeIn.transform(_segment(t, .58, .7));
      final lid = reducedMotion ? 0.0 : -.65 * (open - close);

      // Marble: arcs from the tap to the jar's mouth, then drops inside.
      final fly = Curves.easeInOutSine.transform(_segment(t, .06, .46));
      final start =
          origin ?? Offset(size.width / 2, size.height - padding.bottom - 40);
      final control = Offset(
        (start.dx + mouth.dx) / 2,
        math.min(start.dy, mouth.dy) - 90,
      );
      final flying = _bezier(start, control, mouth, fly);
      final landed = t >= .46;

      // A soft squash when it lands, and "+1" floating up.
      final squash = math.sin(math.pi * _segment(t, .46, .62));
      final plus = _segment(t, .46, .82);
      final label = _segment(t, .4, .52) * (1 - _segment(t, .8, .9));

      final inside = [...added, if (landed || reducedMotion) marble];
      return Stack(
        children: [
          if (!reducedMotion && !landed && fly > 0)
            Positioned(
              left: flying.dx - 6,
              top: flying.dy - 6,
              child: _Marble(color: marble, size: 12),
            ),
          Positioned(
            left: jarAt.dx,
            top: jarAt.dy,
            child: Opacity(
              opacity: jarOpacity,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(
                  jarScale * (1 + .1 * squash),
                  jarScale * (1 - .08 * squash),
                  1,
                ),
                child: CustomPaint(
                  key: const ValueKey('jar-drop'),
                  size: jarSize,
                  painter: _JarPainter(lid: lid, marbles: inside),
                ),
              ),
            ),
          ),
          if (plus > 0 && plus < 1 && !reducedMotion)
            Positioned(
              left: jarAt.dx,
              width: jarSize.width,
              top: jarAt.dy - 14 - 12 * plus,
              child: Opacity(
                opacity: math.sin(math.pi * plus),
                child: const Text(
                  '+1',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          Positioned(
            right: size.width - jarAt.dx + 6,
            top: jarAt.dy + jarSize.height / 2 - 14,
            child: Opacity(
              opacity: reducedMotion ? 1 : label,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: const Text(
                    'Added to your jar',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  static Offset _bezier(Offset a, Offset c, Offset b, double t) {
    final u = 1 - t;
    return a * (u * u) + c * (2 * u * t) + b * (t * t);
  }
}

class _Marble extends StatelessWidget {
  final Color color;
  final double size;
  const _Marble({required this.color, required this.size});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 1.5),
    ),
  );
}

class _JarPainter extends CustomPainter {
  final double lid;
  final List<Color> marbles;
  const _JarPainter({required this.lid, required this.marbles});

  // The jar is never empty: a few marbles from before, like the app icon.
  static const _base = [AppColors.rose, AppColors.blue, AppColors.purple];
  static const _spots = [
    Offset(14, 42),
    Offset(24, 43),
    Offset(33, 41),
    Offset(19, 35),
    Offset(29, 34),
    Offset(13, 31),
    Offset(24, 27),
    Offset(33, 28),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4, 13, 36, 37),
      const Radius.circular(10),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.accentSurface);
    final all = [..._base, ...marbles];
    final shown = all.length > _spots.length
        ? all.sublist(all.length - _spots.length)
        : all;
    for (final (i, color) in shown.indexed) {
      canvas.drawCircle(_spots[i], 4.4, Paint()..color = color);
    }
    canvas.drawRRect(
      body,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Lid hinged at its left edge.
    canvas.save();
    canvas.translate(6, 13);
    canvas.rotate(lid);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, -7, 32, 7),
        const Radius.circular(3),
      ),
      Paint()..color = AppColors.gold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_JarPainter old) =>
      old.lid != lid || old.marbles.length != marbles.length;
}
