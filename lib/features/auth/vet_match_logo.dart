import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// "Vet" over "Match"; a tilted paw with a heart pad fills the space next to
/// the shorter "Vet".
class VetMatchLogo extends StatelessWidget {
  const VetMatchLogo({super.key, this.size = 52});

  /// Font size of the words.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: size,
      height: 0.95,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      letterSpacing: -1.5,
      color: colors.onSurface,
      shadows: [
        Shadow(
          color: colors.primary.withValues(alpha: 0.25),
          offset: const Offset(0, 3),
          blurRadius: 6,
        ),
      ],
    );
    return Semantics(
      label: 'VetMatch',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Row(
            mainAxisSize: .min,
            children: [
              Text('Vet', style: style),
              SizedBox(width: size * 0.25),
              Transform.rotate(
                angle: 20 * math.pi / 180,
                child: HeartPaw(size: size * 0.95, color: colors.primary),
              ),
            ],
          ),
          // Ginger "Match" under near-black "Vet".
          Text('Match', style: style.copyWith(color: colors.primary)),
        ],
      ),
    );
  }
}

/// A paw print whose big pad is a heart.
class HeartPaw extends StatelessWidget {
  const HeartPaw({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _HeartPawPainter(color));
}

class _HeartPawPainter extends CustomPainter {
  _HeartPawPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()..color = color;
    // Four toe beans along an arc.
    for (final (x, y) in const [
      (0.16, 0.42),
      (0.36, 0.2),
      (0.64, 0.2),
      (0.84, 0.42),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x * s.width, y * s.height),
          width: s.width * 0.2,
          height: s.height * 0.26,
        ),
        paint,
      );
    }
    canvas.drawPath(
      heartPath(
        Rect.fromLTWH(
          s.width * 0.24,
          s.height * 0.42,
          s.width * 0.52,
          s.height * 0.52,
        ),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_HeartPawPainter old) => old.color != color;
}

/// A heart filling [r].
Path heartPath(Rect r) {
  final w = r.width;
  final h = r.height;
  return Path()
    ..moveTo(r.left + 0.5 * w, r.top + 0.25 * h)
    ..cubicTo(r.left + 0.5 * w, r.top, r.left, r.top, r.left, r.top + 0.3 * h)
    ..cubicTo(
      r.left,
      r.top + 0.6 * h,
      r.left + 0.5 * w,
      r.top + 0.8 * h,
      r.left + 0.5 * w,
      r.bottom,
    )
    ..cubicTo(
      r.left + 0.5 * w,
      r.top + 0.8 * h,
      r.right,
      r.top + 0.6 * h,
      r.right,
      r.top + 0.3 * h,
    )
    ..cubicTo(
      r.right,
      r.top,
      r.left + 0.5 * w,
      r.top,
      r.left + 0.5 * w,
      r.top + 0.25 * h,
    )
    ..close();
}
