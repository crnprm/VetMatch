import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/pet.dart';
import '../../providers/pet_providers.dart';
import '../pets/pet_avatar.dart';

/// First step of matching: pick which of your pets you are looking for.
/// The avatars stand in a centred column, sized so they all fit.
class MatchScreen extends ConsumerWidget {
  const MatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(myPetsProvider)) {
      AsyncData(value: final pets) when pets.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: .min,
              children: [
                const Text(
                  'Eşleşme aramak için önce bir hayvan eklemelisin.',
                  textAlign: .center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go(addPetPath),
                  child: const Text('Hayvan ekle'),
                ),
              ],
            ),
          ),
        ),
      AsyncData(value: final pets) => _Chooser(pets: pets),
      AsyncError() => const Center(child: Text('Hayvanların yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _Chooser extends StatelessWidget {
  const _Chooser({required this.pets});

  final List<Pet> pets;

  static const _title = 56.0;
  static const _label = 36.0;
  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final n = pets.length;
        // Height left for the circles once the title, names and gaps are in.
        final perPet =
            (c.maxHeight - 48 - _title - n * _label - (n - 1) * _gap) / n;
        final diameter = perPet < c.maxWidth * 0.5 ? perPet : c.maxWidth * 0.5;
        // Many pets scroll rather than shrink to dots.
        final radius = (diameter / 2).clamp(32.0, 90.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight - 48),
            child: Column(
              mainAxisAlignment: .center,
              children: [
                SizedBox(
                  height: _title,
                  child: Text(
                    'Hangi hayvanın için eşleşme arıyorsun?',
                    style: theme.textTheme.titleMedium,
                    textAlign: .center,
                  ),
                ),
                for (final (i, p) in pets.indexed) ...[
                  if (i > 0) const SizedBox(height: _gap),
                  InkWell(
                    onTap: () => context.go(matchPetPath(p.id)),
                    customBorder: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        children: [
                          PetAvatar(petId: p.id, radius: radius),
                          SizedBox(
                            height: _label - 8,
                            child: Center(
                              child: Text(
                                p.name,
                                style: theme.textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
