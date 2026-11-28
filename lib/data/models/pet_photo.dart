/// `petPhotos/{petId}`: the pet's compressed JPEG as base64, kept out of
/// `pets` so candidate lists stay small (same approach as ADR-001).
/// Ownership is checked through `pets/{petId}.ownerId`, so a transfer needs
/// no change here.
class PetPhoto {
  const PetPhoto({required this.petId, required this.imageBase64});

  final String petId;
  final String imageBase64;

  factory PetPhoto.fromMap(String petId, Map<String, dynamic> map) =>
      PetPhoto(petId: petId, imageBase64: map['imageBase64'] as String);

  Map<String, dynamic> toMap() => {'imageBase64': imageBase64};
}
