import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../providers/theme_providers.dart';

/// A calico cat by day, a black cat by night. A tap makes it blink; while its
/// eyes are shut the coat turns, the sun becomes the moon and the theme
/// changes, then it opens yellow (or dark) eyes.
class ThemeToggle extends ConsumerStatefulWidget {
  const ThemeToggle({super.key});

  @override
  ConsumerState<ThemeToggle> createState() => _ThemeToggleState();
}

class _ThemeToggleState extends ConsumerState<ThemeToggle> with TickerProviderStateMixin {
  static const _closeEnd = 0.275; // 110 ms of 400
  static const _openStart = 0.725;

  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  late final _coat = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  Timer? _swap;

  /// The theme the cat is heading to; differs from the current theme only
  /// while a blink is under way.
  late bool _night;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Follow the theme when it changes by itself (the phone's setting).
    if (_swap == null && !_coat.isAnimating) {
      _night = Theme.of(context).brightness == Brightness.dark;
      _coat.value = _night ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _swap?.cancel();
    _blink.dispose();
    _coat.dispose();
    super.dispose();
  }

  void _toggle() {
    _night = !_night;
    final night = _night;
    void apply() {
      _swap = null;
      ref.read(themeModeProvider.notifier).set(night ? ThemeMode.dark : ThemeMode.light);
    }

    _swap?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _coat.value = night ? 1 : 0;
      apply();
      return;
    }
    _blink.forward(from: 0);
    _swap = Timer(const Duration(milliseconds: 110), () {
      _coat.animateTo(night ? 1 : 0, curve: Curves.easeOutQuint);
      apply();
    });
  }

  /// 1 = eyes open, 0.08 = shut.
  double get _eyes {
    final t = _blink.value;
    if (!_blink.isAnimating || t >= 1) return 1;
    if (t < _closeEnd) return 1 - 0.92 * Curves.easeOutQuint.transform(t / _closeEnd);
    if (t < _openStart) return 0.08;
    return 0.08 + 0.92 * Curves.easeOutQuint.transform((t - _openStart) / (1 - _openStart));
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _night ? 'Açık tema' : 'Koyu tema',
      onPressed: _toggle,
      icon: AnimatedBuilder(
        animation: Listenable.merge([_blink, _coat]),
        builder: (_, _) => CustomPaint(
          size: const Size.square(28),
          painter: _CatPainter(coat: _coat.value, eyes: _eyes),
        ),
      ),
    );
  }
}

/// Drawn on a 48 x 48 grid and scaled to the canvas.
class _CatPainter extends CustomPainter {
  _CatPainter({required this.coat, required this.eyes});

  /// 0 = calico, 1 = black.
  final double coat;

  /// Eye height factor while blinking.
  final double eyes;

  static const _cream = Color(0xFFFDFAF4);
  static const _ginger = Color(0xFFE07A2F);
  static const _dark = Color(0xFF2B2320);
  static const _black = Color(0xFF16161B);
  static const _greyLine = Color(0xFF8D93A8);

  static final _head = Path()
    ..moveTo(8, 21)
    ..lineTo(9.5, 6)
    ..lineTo(19, 13.5)
    ..quadraticBezierTo(24, 12, 29, 13.5)
    ..lineTo(38.5, 6)
    ..lineTo(40, 21)
    ..quadraticBezierTo(44, 29, 40, 36.5)
    ..quadraticBezierTo(34, 44, 24, 44)
    ..quadraticBezierTo(14, 44, 8, 36.5)
    ..quadraticBezierTo(4, 29, 8, 21)
    ..close();

  static final _gingerPatch = Path()
    ..moveTo(2, 2)
    ..lineTo(22, 2)
    ..quadraticBezierTo(20, 16, 12, 22)
    ..quadraticBezierTo(6, 26, 2, 24)
    ..close();

  static final _blackPatch = Path()
    ..moveTo(30, 2)
    ..lineTo(46, 2)
    ..lineTo(46, 20)
    ..quadraticBezierTo(38, 22, 33, 16)
    ..quadraticBezierTo(29, 10, 30, 2)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final night = coat >= 0.5;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(_dark, _greyLine, coat)!;

    canvas.drawPath(_head, Paint()..color = Color.lerp(_cream, _black, coat)!);
    if (coat < 1) {
      canvas
        ..save()
        ..clipPath(_head)
        ..drawPath(_gingerPatch, Paint()..color = _ginger.withValues(alpha: 1 - coat))
        ..drawPath(_blackPatch, Paint()..color = _dark.withValues(alpha: 1 - coat))
        ..restore();
    }
    canvas.drawPath(_head, outline);

    for (final x in [17.0, 31.0]) {
      final eye = Rect.fromCenter(center: Offset(x, 28), width: 6.6, height: 7.6 * eyes);
      canvas.drawOval(eye, Paint()..color = night ? catEyeYellow : _dark);
      if (night && eyes > 0.5) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 28), width: 1.4, height: 6 * eyes),
            const Radius.circular(0.7),
          ),
          Paint()..color = const Color(0xFF0B0B0F),
        );
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(22.2, 33.2)
        ..lineTo(25.8, 33.2)
        ..lineTo(24, 35.4)
        ..close(),
      Paint()..color = const Color(0xFFE48F8F),
    );

    // Sun out, moon in, each turning as it goes.
    _sky(canvas, 1 - coat, 60 * coat, () {
      final sun = Paint()..color = const Color(0xFFFFD34D);
      canvas.drawCircle(const Offset(24, 5), 2.6, sun);
      final ray = Paint()
        ..color = const Color(0xFFFFD34D)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(const Offset(24, 0.2), const Offset(24, 1.6), ray)
        ..drawLine(const Offset(24, 8.4), const Offset(24, 9.8), ray)
        ..drawLine(const Offset(19.2, 5), const Offset(20.6, 5), ray)
        ..drawLine(const Offset(27.4, 5), const Offset(28.8, 5), ray);
    });
    _sky(canvas, coat, -60 * (1 - coat), () {
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: const Offset(24, 5), radius: 3.6)),
        Path()..addOval(Rect.fromCircle(center: const Offset(26.2, 3.4), radius: 3)),
      );
      canvas.drawPath(moon, Paint()..color = const Color(0xFFF4E7B4));
    });
  }

  /// Draws [draw] around the sky point with [opacity], turned by [degrees]
  /// and shrunk as it fades.
  void _sky(Canvas canvas, double opacity, double degrees, void Function() draw) {
    if (opacity <= 0) return;
    final scale = 0.6 + 0.4 * opacity;
    canvas
      ..save()
      ..translate(24, 5)
      ..rotate(degrees * math.pi / 180)
      ..scale(scale)
      ..translate(-24, -5)
      ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    draw();
    canvas
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_CatPainter old) => old.coat != coat || old.eyes != eyes;
}
