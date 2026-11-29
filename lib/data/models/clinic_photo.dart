/// `clinicPhotos/{clinicId}`: the clinic's photo as base64 JPEG, kept out of
/// `clinics` like `petPhotos` (ADR-001).
class ClinicPhoto {
  const ClinicPhoto({required this.clinicId, required this.imageBase64});

  final String clinicId;
  final String imageBase64;

  factory ClinicPhoto.fromMap(String clinicId, Map<String, dynamic> map) =>
      ClinicPhoto(clinicId: clinicId, imageBase64: map['imageBase64'] as String);

  Map<String, dynamic> toMap() => {'imageBase64': imageBase64};
}
