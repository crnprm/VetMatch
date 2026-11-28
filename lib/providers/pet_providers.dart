import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/breed_rule.dart';
import '../data/models/health_record.dart';
import '../data/models/pet.dart';
import '../data/models/pet_photo.dart';
import 'repository_providers.dart';

/// The signed-in owner's active pets, sorted by name.
final myPetsProvider = StreamProvider<List<Pet>>((ref) {
  final uid = ref.watch(authStateProvider).value;
  if (uid == null) return Stream.value(const []);
  return ref.watch(petRepositoryProvider).watchPetsOfOwner(uid).map(
        (pets) => [for (final p in pets) if (p.active) p]
          ..sort((a, b) => a.name.compareTo(b.name)),
      );
});

final petPhotoProvider = StreamProvider.family<PetPhoto?, String>(
  (ref, petId) => ref.watch(petRepositoryProvider).watchPetPhoto(petId),
);

/// Health records of one pet, newest first.
final petRecordsProvider = StreamProvider.family<List<HealthRecord>, String>(
  (ref, petId) => ref
      .watch(healthRepositoryProvider)
      .watchRecordsOfPets([petId]).map(
        (list) => list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      ),
);

/// Breed rules keyed by breed id (e.g. `sphynx`).
final breedRulesProvider = FutureProvider<Map<String, BreedRule>>((ref) async {
  final rules = await ref.watch(healthRepositoryProvider).getBreedRules();
  return {for (final r in rules) r.id: r};
});
