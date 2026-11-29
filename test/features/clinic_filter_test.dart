import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vetmatch/data/models/clinic.dart';
import 'package:vetmatch/data/models/species.dart';
import 'package:vetmatch/features/home/clinic_filter.dart';

Clinic clinic(String id, List<Species> species, List<String> caps) => Clinic(
      id: id,
      name: id,
      location: const LatLng(0, 0),
      species: species,
      capabilities: caps,
      address: '',
      phone: '',
      workingHours: const [],
      googleRating: 4,
    );

void main() {
  final catsOnly = clinic('a', [Species.cat], ['ultrasound']);
  final both = clinic('b', [Species.cat, Species.dog], ['ultrasound', 'surgery']);
  final dogs = clinic('c', [Species.dog], ['surgery']);

  test('no filter keeps every clinic', () {
    expect(const ClinicFilter().matches(catsOnly), isTrue);
    expect(const ClinicFilter().isActive, isFalse);
  });

  test('every chosen species must be treated', () {
    const f = ClinicFilter(species: {Species.cat, Species.dog});
    expect([catsOnly, both, dogs].where(f.matches), [both]);
  });

  test('every chosen capability must be offered', () {
    const f = ClinicFilter(capabilities: {'ultrasound', 'surgery'});
    expect([catsOnly, both, dogs].where(f.matches), [both]);
  });

  test('species and capability combine', () {
    const f = ClinicFilter(species: {Species.dog}, capabilities: {'ultrasound'});
    expect([catsOnly, both, dogs].where(f.matches), [both]);
    expect(f.isActive, isTrue);
  });

  test('toggling adds and removes one choice', () {
    final f = const ClinicFilter().toggleSpecies(Species.cat).toggleCapability('xray');
    expect(f.species, {Species.cat});
    expect(f.capabilities, {'xray'});
    expect(f.toggleSpecies(Species.cat).species, isEmpty);
  });
}
