import 'package:material_ui/material_ui.dart';

/// Shared curves and durations (see the flutter-motion-and-worst-case skill).
abstract final class Motion {
  /// Things entering or leaving the screen.
  static const enter = Curves.easeOutQuint;

  /// Things moving while on screen.
  static const move = Curves.easeInOutQuart;

  /// Gap between items of a group entrance.
  static const stagger = Duration(milliseconds: 80);
}
