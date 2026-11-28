import 'package:latlong2/latlong.dart';

import 'species.dart';

/// `clinics/{clinicId}`
class Clinic {
  const Clinic({
    required this.id,
    required this.name,
    required this.location,
    required this.species,
    required this.capabilities,
    required this.address,
    required this.phone,
    required this.workingHours,
    required this.googleRating,
  });

  final String id;
  final String name;
  final LatLng location;
  final List<Species> species;

  /// Capability keys such as `echocardiography`; labels live in the UI.
  final List<String> capabilities;

  final String address;
  final String phone;

  /// Display lines such as `Pazartesi–Cuma: 09:00–19:00`.
  final List<String> workingHours;

  /// Fictional demo value shown as the clinic's Google rating (0 to 5);
  /// not fetched from Google and unrelated to in-app reviews.
  final double googleRating;

  factory Clinic.fromMap(String id, Map<String, dynamic> map) => Clinic(
        id: id,
        name: map['name'] as String,
        location: map['location'] as LatLng,
        species: [
          for (final s in map['species'] as List) Species.values.byName(s as String),
        ],
        capabilities: List<String>.from(map['capabilities'] as List),
        address: map['address'] as String,
        phone: map['phone'] as String,
        workingHours: List<String>.from(map['workingHours'] as List),
        googleRating: (map['googleRating'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'location': location,
        'species': [for (final s in species) s.name],
        'capabilities': capabilities,
        'address': address,
        'phone': phone,
        'workingHours': workingHours,
        'googleRating': googleRating,
      };
}
