/// `userPhotos/{uid}`: the profile photo as base64 JPEG, kept out of `users`
/// like `petPhotos` (ADR-001).
class UserPhoto {
  const UserPhoto({required this.uid, required this.imageBase64});

  final String uid;
  final String imageBase64;

  factory UserPhoto.fromMap(String uid, Map<String, dynamic> map) =>
      UserPhoto(uid: uid, imageBase64: map['imageBase64'] as String);

  Map<String, dynamic> toMap() => {'imageBase64': imageBase64};
}
