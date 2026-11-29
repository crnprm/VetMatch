import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/emulator.dart';
import 'core/fake_mode.dart';
import 'core/router.dart';
import 'core/smoke_test.dart';
import 'providers/repository_providers.dart';

final _routerProvider = Provider(
  (ref) => buildRouter(
    ref,
    placeholderHome: useFake ? null : (_) => const _PlaceholderHome(),
  ),
);

class VetMatchApp extends ConsumerWidget {
  const VetMatchApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'VetMatch',
      // Turkish only: date pickers, dialog buttons and the text menu follow it.
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Calico colours: ginger for actions and the app bar, peach for
      // avatars and quick facts, beige for grouped rows, cream behind it all,
      // near-black for text.
      theme: ThemeData(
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
      ),
      routerConfig: ref.watch(_routerProvider),
    );
  }
}

final _fakeClinicsProvider = StreamProvider(
  (ref) => ref.watch(clinicRepositoryProvider).watchClinics(),
);

/// Phase 0 placeholder; replaced by go_router routes in Phase 4.
class _PlaceholderHome extends ConsumerStatefulWidget {
  const _PlaceholderHome();

  @override
  ConsumerState<_PlaceholderHome> createState() => _PlaceholderHomeState();
}

class _PlaceholderHomeState extends ConsumerState<_PlaceholderHome> {
  String _status = '';

  Future<void> _createTestUser() async {
    setState(() => _status = 'Oluşturuluyor...');
    try {
      final email = await createSmokeTestUser();
      setState(() => _status = 'Test kullanıcısı oluşturuldu: $email');
    } catch (e) {
      setState(() => _status = 'Hata: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (useFake) return _fakeHome();
    return Scaffold(
      appBar: AppBar(title: const Text('VetMatch')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              Text(useEmulator
                  ? 'Emülatöre bağlı ($emulatorHost)'
                  : 'Gerçek Firebase projesine bağlı'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _createTestUser,
                child: const Text('Test kullanıcısı oluştur'),
              ),
              const SizedBox(height: 16),
              Text(_status, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fakeHome() {
    final clinics = ref.watch(_fakeClinicsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('VetMatch')),
      body: Center(
        child: Text(switch (clinics) {
          AsyncData(:final value) => 'Sahte veri: ${value.length} klinik yüklendi',
          AsyncError(:final error) => 'Hata: $error',
          _ => 'Yükleniyor...',
        }),
      ),
    );
  }
}
