import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/age.dart';
import '../../core/router.dart';
import '../../data/models/pet.dart';
import '../../providers/pet_providers.dart';
import '../clinics/clinic_labels.dart';
import '../transfer/incoming_transfers.dart';
import 'pet_avatar.dart';
import 'pet_labels.dart';

class MyPetsScreen extends ConsumerWidget {
  const MyPetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(myPetsProvider)) {
      AsyncData(value: final pets) when pets.isEmpty => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            // Someone without pets may still be offered one.
            IncomingTransfers(),
            SizedBox(height: 48),
            Text('Henüz kayıtlı hayvanın yok.', textAlign: .center),
            SizedBox(height: 12),
            _AddPetButton(),
          ],
        ),
      AsyncData(value: final pets) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const IncomingTransfers(),
            for (final p in pets) ...[
              _PetCard(pet: p),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            const _AddPetButton(),
          ],
        ),
      AsyncError() => const Center(child: Text('Hayvanların yüklenemedi.')),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _AddPetButton extends StatelessWidget {
  const _AddPetButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.go(addPetPath),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      icon: const Icon(Icons.add),
      label: const Text('Hayvan ekle'),
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    final summary = [
      speciesLabels[pet.species]!,
      breedLabel(pet.breed),
      formatAge(pet.birthDate, DateTime.now()),
    ].join(' · ');
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: PetAvatar(petId: pet.id, radius: 28),
        title: Text(
          pet.name,
          style: Theme.of(context).textTheme.titleMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(summary),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(petPath(pet.id)),
      ),
    );
  }
}
