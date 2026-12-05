import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vetmatch/data/models/clinic.dart';
import 'package:vetmatch/data/models/species.dart';
import 'package:vetmatch/domain/test_clinics.dart';

void main() {
  Clinic clinic(List<Species> species, List<String> caps) => Clinic(
        id: 'c',
        name: 'c',
        location: const LatLng(0, 0),
        species: species,
        capabilities: caps,
        address: '',
        phone: '',
        workingHours: const [],
        googleRating: 4,
      );

  test('a test needs its capability and the species', () {
    expect(canDoTest(clinic([Species.cat], ['echocardiography']), Species.cat, 'hcm_echo'), isTrue);
    expect(canDoTest(clinic([Species.cat], ['ultrasound']), Species.cat, 'hcm_echo'), isFalse);
    expect(canDoTest(clinic([Species.dog], ['echocardiography']), Species.cat, 'hcm_echo'), isFalse);
  });

  test('dogs need x-ray and an eye exam, rabbits an exotic clinic', () {
    expect(canDoTest(clinic([Species.dog], ['xray']), Species.dog, 'hip_elbow'), isTrue);
    expect(canDoTest(clinic([Species.dog], ['xray']), Species.dog, 'eye_exam'), isFalse);
    expect(canDoTest(clinic([Species.rabbit], ['exotic']), Species.rabbit, 'dental_exam'), isTrue);
    expect(canDoTest(clinic([Species.rabbit], ['xray']), Species.rabbit, 'dental_exam'), isFalse);
  });

  test('a DNA swab can be taken at any clinic that treats the species', () {
    expect(canDoTest(clinic([Species.cat], []), Species.cat, 'pkd_dna'), isTrue);
    expect(canDoTest(clinic([Species.dog], []), Species.cat, 'pkd_dna'), isFalse);
  });
}
