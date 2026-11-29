enum UserRole { owner, vet }

/// `users/{uid}`
class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.shareCode,
    this.clinicId,
    this.city,
    this.district,
  });

  final String id;
  final UserRole role;
  final String name;
  final String shareCode;

  /// Only set for vets.
  final String? clinicId;

  /// Province and district, e.g. `Malatya` / `Battalgazi`. Public, so
  /// candidates can be filtered by place.
  final String? city;
  final String? district;

  factory AppUser.fromMap(String id, Map<String, dynamic> map) => AppUser(
        id: id,
        role: UserRole.values.byName(map['role'] as String),
        name: map['name'] as String,
        shareCode: map['shareCode'] as String,
        clinicId: map['clinicId'] as String?,
        city: map['city'] as String?,
        district: map['district'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'role': role.name,
        'name': name,
        'shareCode': shareCode,
        if (clinicId != null) 'clinicId': clinicId,
        if (city != null) 'city': city,
        if (district != null) 'district': district,
      };
}
