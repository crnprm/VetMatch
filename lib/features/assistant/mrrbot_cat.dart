import 'package:material_ui/material_ui.dart';

// The same cat as the theme toggle (lib/features/shell/theme_toggle.dart),
// without the sun and moon. Kept as a copy so that file stays untouched.

const _cream = Color(0xFFFDFAF4);
const _ginger = Color(0xFFE07A2F);
const _dark = Color(0xFF2B2320);
const _albino = Color(0xFFF7F5F2);
const _albinoEye = Color(0xFF9CCBEA);
const _greyLine = Color(0xFF8D93A8);

bool _isNight(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// MrrBot's face: calico by day, a white albino cat with blue eyes by night.
class MrrBotFace extends StatelessWidget {
  const MrrBotFace({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FacePainter(night: _isNight(context)),
    );
  }
}

/// The cat's head over the message box: hidden behind the box up to the
/// eyes, raised while [up]. Place its bottom edge on the box's top edge and
/// paint the box after it, so the box covers the lower part of the head.
class PeekingCatHead extends StatelessWidget {
  const PeekingCatHead({super.key, required this.up});

  final bool up;

  static const size = 56.0;

  /// How far the head reaches below the box's top edge when down: enough to
  /// hide the chin and nose, not the eyes.
  static const _hidden = 18.0;

  /// How far above the box's top edge the chin sits when up.
  static const _lifted = 6.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: size,
      height: size + _lifted,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedPositioned(
            duration: still ? Duration.zero : const Duration(milliseconds: 320),
            curve: Curves.easeOutQuint,
            left: 0,
            bottom: up ? _lifted : -_hidden,
            child: const MrrBotFace(size: size),
          ),
        ],
      ),
    );
  }
}

/// The cat's two front paws, painted over the message box's top edge in
/// front of [PeekingCatHead].
class CatPaws extends StatelessWidget {
  const CatPaws({super.key});

  @override
  Widget build(BuildContext context) {
    final night = _isNight(context);
    return SizedBox(
      width: PeekingCatHead.size - 8,
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          _Paw(color: night ? _albino : _cream, night: night),
          _Paw(color: night ? _albino : _ginger, night: night),
        ],
      ),
    );
  }
}

class _Paw extends StatelessWidget {
  const _Paw({required this.color, required this.night});

  final Color color;
  final bool night;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(20, 14),
      painter: _PawPainter(color: color, line: night ? _greyLine : _dark),
    );
  }
}

class _PawPainter extends CustomPainter {
  _PawPainter({required this.color, required this.line});

  final Color color;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final paw = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: Radius.circular(size.width / 2),
      topRight: Radius.circular(size.width / 2),
      bottomLeft: const Radius.circular(5),
      bottomRight: const Radius.circular(5),
    );
    canvas.drawRRect(paw, Paint()..color = color);
    canvas.drawRRect(
      paw,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = line,
    );
    // Toe lines.
    final toe = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = line;
    for (final x in [size.width * 0.36, size.width * 0.64]) {
      canvas.drawLine(Offset(x, size.height * 0.15), Offset(x, size.height * 0.42), toe);
    }
  }

  @override
  bool shouldRepaint(_PawPainter old) => old.color != color || old.line != line;
}

/// Drawn on a 48 x 48 grid and scaled to the canvas.
class _FacePainter extends CustomPainter {
  _FacePainter({required this.night});

  final bool night;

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
    canvas.drawPath(_head, Paint()..color = night ? _albino : _cream);
    if (!night) {
      canvas
        ..save()
        ..clipPath(_head)
        ..drawPath(_gingerPatch, Paint()..color = _ginger)
        ..drawPath(_blackPatch, Paint()..color = _dark)
        ..restore();
    }
    canvas.drawPath(
      _head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = night ? _greyLine : _dark,
    );
    for (final x in [17.0, 31.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 28), width: 6.6, height: 7.6),
        Paint()..color = night ? _albinoEye : _dark,
      );
      if (night) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 28), width: 1.4, height: 6),
            const Radius.circular(0.7),
          ),
          Paint()..color = const Color(0xFF2E4A63),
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
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.night != night;
}
