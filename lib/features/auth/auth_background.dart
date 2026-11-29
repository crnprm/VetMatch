import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/motion.dart';
import 'vet_match_logo.dart';

/// Height kept free at the bottom for the reaching paws.
const reachingPawsHeight = 150.0;

/// Violet gradient with faint paw prints and hearts, and cat paws reaching
/// up from the bottom. Behind the sign-in and sign-up forms.
class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Theme(
      // Fields stay readable on the tinted background.
      data: theme.copyWith(
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: colors.surface,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.primaryContainer,
                    colors.surface,
                    Color.lerp(colors.surface, colors.primaryContainer, 0.6)!,
                  ],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: PawHeartPattern()),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: reachingPawsHeight,
            child: IgnorePointer(child: _ReachingPaws()),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Faint hearts and paw prints scattered over the screen.
/// Faint ginger hearts and dark paw prints; behind the sign-in pages and
/// every signed-in page.
class PawHeartPattern extends StatelessWidget {
  const PawHeartPattern({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: CustomPaint(
        painter: _PatternPainter(colors.primary, colors.onSurface),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter(this.heartColor, this.pawColor);

  final Color heartColor;
  final Color pawColor;

  // (x, y) as fractions of the screen, size in px, angle in degrees.
  static const _hearts = [
    (0.08, 0.06, 46.0, -15.0),
    (0.86, 0.12, 64.0, 12.0),
    (0.70, 0.36, 30.0, -8.0),
    (0.04, 0.48, 58.0, 18.0),
    (0.92, 0.58, 40.0, -20.0),
    (0.30, 0.70, 34.0, 10.0),
  ];
  static const _paws = [
    (0.32, 0.10, 36.0, 25.0),
    (0.62, 0.05, 28.0, -20.0),
    (0.14, 0.28, 30.0, -30.0),
    (0.88, 0.32, 34.0, 35.0),
    (0.20, 0.60, 26.0, 15.0),
    (0.78, 0.74, 32.0, -25.0),
  ];

  @override
  void paint(Canvas canvas, Size s) {
    void place(
      double x,
      double y,
      double size,
      double deg,
      void Function(Rect) draw,
    ) {
      canvas.save();
      canvas.translate(x * s.width, y * s.height);
      canvas.rotate(deg * math.pi / 180);
      draw(Rect.fromCenter(center: Offset.zero, width: size, height: size));
      canvas.restore();
    }

    final heart = Paint()..color = heartColor.withValues(alpha: 0.14);
    for (final (x, y, size, deg) in _hearts) {
      place(x, y, size, deg, (r) => canvas.drawPath(heartPath(r), heart));
    }
    final paw = Paint()..color = pawColor.withValues(alpha: 0.09);
    for (final (x, y, size, deg) in _paws) {
      place(x, y, size, deg, (r) {
        final w = r.width;
        for (final (tx, ty) in const [
          (-0.34, -0.1),
          (-0.14, -0.32),
          (0.14, -0.32),
          (0.34, -0.1),
        ]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(tx * w, ty * w),
              width: w * 0.2,
              height: w * 0.26,
            ),
            paw,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, w * 0.2),
            width: w * 0.5,
            height: w * 0.4,
          ),
          paw,
        );
      });
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) =>
      old.heartColor != heartColor || old.pawColor != pawColor;
}

enum _Coat { calico, white, black, tabby }

/// Four cat paws (calico, white, black, ginger tabby) that rise one after
/// another, then sway gently. Still when the system asks for less motion.
class _ReachingPaws extends StatefulWidget {
  const _ReachingPaws();

  @override
  State<_ReachingPaws> createState() => _ReachingPawsState();
}

class _ReachingPawsState extends State<_ReachingPaws>
    with TickerProviderStateMixin {
  // (coat, left edge as a fraction of the width, height fraction, tilt deg)
  static const _paws = [
    (_Coat.calico, 0.05, 0.80, -9.0),
    (_Coat.white, 0.29, 1.00, -3.0),
    (_Coat.black, 0.53, 0.90, 4.0),
    (_Coat.tabby, 0.77, 0.74, 10.0),
  ];

  late final _enter = AnimationController(
    vsync: this,
    duration:
        const Duration(milliseconds: 600) + Motion.stagger * (_paws.length - 1),
  );
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
    } else {
      _enter.forward();
      _sway.repeat();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _enter.duration!.inMilliseconds;
    return LayoutBuilder(
      builder: (context, c) {
        final pawWidth = math.min(88.0, c.maxWidth * 0.19);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (coat, left, heightFactor, tilt)) in _paws.indexed)
              Positioned(
                left: left * c.maxWidth,
                bottom: 0,
                width: pawWidth,
                height: c.maxHeight * heightFactor,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_enter, _sway]),
                  builder: (context, child) {
                    final start = Motion.stagger.inMilliseconds * i / total;
                    final t = Interval(
                      start,
                      start + 600 / total,
                      curve: Motion.enter,
                    ).transform(_enter.value);
                    // Each paw sways on its own phase.
                    final wave = math.sin(
                      2 * math.pi * (_sway.value + i * 0.27),
                    );
                    return Transform.translate(
                      offset: Offset(0, (1 - t) * c.maxHeight + wave * 4),
                      child: Transform.rotate(
                        alignment: Alignment.bottomCenter,
                        angle: (tilt + wave * 2) * math.pi / 180,
                        child: child,
                      ),
                    );
                  },
                  // Reaches a little below the screen edge so swaying never
                  // shows the bottom of the arm.
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: c.maxHeight * heightFactor + 24,
                    child: CustomPaint(
                      size: Size(pawWidth, c.maxHeight * heightFactor + 24),
                      painter: _ArmPainter(coat),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ArmPainter extends CustomPainter {
  _ArmPainter(this.coat);

  final _Coat coat;

  static const _orange = Color(0xFFE8A25A);
  static const _darkOrange = Color(0xFFC77A36);
  static const _black = Color(0xFF2E2B30);
  static const _white = Color(0xFFFFFBF7);
  static const _pad = Color(0xFFF2A7B8);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final arm = Path()
      ..addRRect(
        RRect.fromLTRBAndCorners(
          0,
          0,
          w,
          s.height,
          topLeft: Radius.circular(w / 2),
          topRight: Radius.circular(w / 2),
        ),
      );

    canvas.save();
    canvas.clipPath(arm);
    canvas.drawPaint(
      Paint()
        ..color = switch (coat) {
          _Coat.black => _black,
          _Coat.tabby => _orange,
          _ => _white,
        },
    );
    switch (coat) {
      case _Coat.calico:
        canvas.drawOval(
          Rect.fromLTWH(-w * 0.3, w * 0.9, w * 0.8, w * 0.9),
          Paint()..color = _orange,
        );
        canvas.drawOval(
          Rect.fromLTWH(w * 0.5, w * 1.5, w * 0.8, w * 0.8),
          Paint()..color = _black,
        );
        canvas.drawOval(
          Rect.fromLTWH(-w * 0.2, w * 2.2, w * 0.7, w * 0.6),
          Paint()..color = _black,
        );
      case _Coat.tabby:
        final stripe = Paint()
          ..color = _darkOrange
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.09
          ..strokeCap = StrokeCap.round;
        for (var y = w * 1.15; y < s.height; y += w * 0.42) {
          canvas.drawPath(
            Path()
              ..moveTo(-w * 0.1, y)
              ..quadraticBezierTo(w * 0.5, y - w * 0.18, w * 1.1, y),
            stripe,
          );
        }
      case _Coat.white || _Coat.black:
        break;
    }
    canvas.restore();

    canvas.drawPath(
      arm,
      Paint()
        ..color = coat == _Coat.black
            ? const Color(0xFF151316)
            : const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Toe beans and the big pad, facing the viewer.
    final pad = Paint()
      ..color = coat == _Coat.black ? const Color(0xFFD9879C) : _pad;
    for (final (x, y) in const [(0.24, 0.40), (0.5, 0.27), (0.76, 0.40)]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x * w, y * w),
          width: w * 0.18,
          height: w * 0.22,
        ),
        pad,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, w * 0.74),
        width: w * 0.48,
        height: w * 0.34,
      ),
      pad,
    );
  }

  @override
  bool shouldRepaint(_ArmPainter old) => old.coat != coat;
}
