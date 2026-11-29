import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opened once in main.dart, before the first frame, so the saved theme is
/// there from the start.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('main.dart overrides sharedPreferencesProvider'),
);

const _key = 'themeMode';

/// Follows the phone until the user picks light or dark; the pick is kept on
/// this device only.
class ThemeModeSetting extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.watch(sharedPreferencesProvider).getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void set(ThemeMode mode) {
    state = mode;
    ref.read(sharedPreferencesProvider).setString(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeSetting, ThemeMode>(ThemeModeSetting.new);
