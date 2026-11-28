import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/models/pet.dart';
import '../../providers/pet_providers.dart';
import '../transfer/incoming_transfers.dart';
import 'pet_avatar.dart';

class MyPetsScreen extends ConsumerWidget {
  const MyPetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(myPetsProvider)) {
      AsyncData(value: final pets) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Someone without pets may still be offered one.
            const IncomingTransfers(),
            if (pets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Henüz kayıtlı hayvanın yok.', textAlign: .center),
              ),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              // Two columns on a phone, more on wider screens.
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.78,
              ),
              children: [
                for (final p in pets) _PetTile(pet: p),
                const _AddPetTile(),
              ],
            ),
          ],
        ),
      AsyncError() => const Center(child: Text('Hayvanların yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// A round photo filling the cell's width with a label under it.
class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    required this.label,
    required this.onTap,
    required this.avatar,
  });

  final String label;
  final VoidCallback onTap;
  final Widget Function(double radius) avatar;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Center(
                  child: avatar(
                    (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight) / 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: .center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PetTile extends StatelessWidget {
  const _PetTile({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    return _AvatarTile(
      label: pet.name,
      onTap: () => context.go(petPath(pet.id)),
      avatar: (radius) => PetAvatar(petId: pet.id, radius: radius),
    );
  }
}

class _AddPetTile extends StatelessWidget {
  const _AddPetTile();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _AvatarTile(
      label: 'Hayvan ekle',
      onTap: () => context.go(addPetPath),
      avatar: (radius) => CircleAvatar(
        radius: radius,
        backgroundColor: colors.secondaryContainer,
        foregroundColor: colors.onSecondaryContainer,
        child: Icon(Icons.add, size: radius * 0.6),
      ),
    );
  }
}
