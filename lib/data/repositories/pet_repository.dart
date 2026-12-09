import '../models/pet.dart';
import '../models/pet_photo.dart';

abstract interface class PetRepository {
  /// Active and inactive pets of [ownerId].
  Stream<List<Pet>> watchPetsOfOwner(String ownerId);

  Future<Pet?> getPet(String petId);

  /// `petPhotos/{petId}`, or null when the pet has no photo.
  Stream<PetPhoto?> watchPetPhoto(String petId);

  /// Creates or replaces `petPhotos/{petId}`.
  Future<void> setPetPhoto(String petId, String imageBase64);

  /// Active pets of a breed; candidate filtering happens on the phone.
  Stream<List<Pet>> watchActivePetsOfBreed(String breed);

  /// Whether an active pet other than [exceptPetId] already has [chipNo].
  Future<bool> isChipInUse(String chipNo, {String? exceptPetId});

  /// Returns the new pet id. [pet]'s id is ignored.
  Future<String> addPet(Pet pet);

  Future<void> updatePet(Pet pet);

  /// Sets `active: false` and cancels the pet's pending match requests in
  /// the same batch.
  Future<void> deactivatePet(String petId);
}
