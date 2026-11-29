import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/emulator.dart';
import 'core/fake_mode.dart';
import 'core/session.dart';
import 'firebase_options.dart';
import 'providers/fake_overrides.dart';
import 'providers/theme_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance());
  if (useFake) {
    runApp(ProviderScope(overrides: [prefs, ...fakeOverrides()], child: const VetMatchApp()));
    return;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (useEmulator) {
    await connectToEmulators();
  }
  await dropStaleSession();
  runApp(ProviderScope(overrides: [prefs], child: const VetMatchApp()));
}
