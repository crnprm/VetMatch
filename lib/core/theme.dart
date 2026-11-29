import 'package:material_ui/material_ui.dart';

/// Day: calico colours. Ginger for actions and the app bar, peach for
/// avatars and quick facts, beige for grouped rows, cream behind it all,
/// near-black for text.
final lightTheme = ThemeData(
  colorScheme: .fromSeed(
    seedColor: const Color(0xFFD96A2B),
    primary: const Color(0xFFD96A2B),
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFFBE3CF),
    onPrimaryContainer: const Color(0xFF7A3510),
    secondaryContainer: const Color(0xFFF3E6D6),
    onSecondaryContainer: const Color(0xFF2B2320),
    surface: const Color(0xFFFFF8EF),
    onSurface: const Color(0xFF2B2320),
    surfaceContainerHighest: const Color(0xFFF3E6D6),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFE8893F),
    foregroundColor: Colors.white,
  ),
);

/// The black cat's yellow eyes; the dark theme's accent.
const catEyeYellow = Color(0xFFEEC643);

const _night = Color(0xFF141414);
const _navy = Color(0xFF011638);
const _dimNavy = Color(0xFF222D4D);
const _line = Color(0xFF2A3556);
const _peach = Color(0xFFE5CBBD);
const _text = Color(0xFFEFF0F2);

/// Night: a black cat. Near-black behind it all, navy for the app bar and
/// grouped rows, eye yellow for actions, peach for avatars and quick facts.
final darkTheme = ThemeData(
  colorScheme: .fromSeed(
    seedColor: catEyeYellow,
    brightness: Brightness.dark,
    primary: catEyeYellow,
    onPrimary: _night,
    primaryContainer: _peach,
    onPrimaryContainer: _night,
    secondaryContainer: _navy,
    onSecondaryContainer: _text,
    surface: _night,
    onSurface: _text,
    onSurfaceVariant: const Color(0xFFB4B8C3),
    surfaceContainerLowest: _navy,
    surfaceContainerLow: _navy,
    surfaceContainer: _navy,
    surfaceContainerHigh: _navy,
    surfaceContainerHighest: _navy,
    outline: _line,
    outlineVariant: _line,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: _navy,
    foregroundColor: _text,
  ),
  chipTheme: const ChipThemeData(
    backgroundColor: _dimNavy,
    side: BorderSide.none,
  ),
);
