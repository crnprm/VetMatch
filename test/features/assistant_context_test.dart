import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vetmatch/data/models/breed_rule.dart';
import 'package:vetmatch/data/models/clinic.dart';
import 'package:vetmatch/data/models/health_record.dart';
import 'package:vetmatch/data/models/pet.dart';
import 'package:vetmatch/data/models/species.dart';
import 'package:vetmatch/features/assistant/assistant_context.dart';

void main() {
  final now = DateTime(2026, 12, 5);
  const rule = BreedRule(
    id: 'sphynx',
    species: Species.cat,
    breed: 'Sfenks',
    requiredTests: [RequiredTest(testType: 'hcm_echo', validityMonths: 12)],
    minAgeMonths: 12,
    maxAgeMonths: 84,
  );
  Pet pet(String id, String name) => Pet(
        id: id,
        ownerId: 'u1',
        name: name,
        species: Species.cat,
        breed: 'sphynx',
        sex: Sex.female,
        birthDate: DateTime(2024, 3, 1),
        neutered: false,
        chipNo: '900000000000001',
        active: true,
      );
  Clinic clinic(String name, List<String> caps) => Clinic(
        id: name,
        name: name,
        location: const LatLng(0, 0),
        species: const [Species.cat],
        capabilities: caps,
        address: 'Adres',
        phone: '0422',
        workingHours: const ['Her gün: 7/24 açık'],
        googleRating: 4.5,
      );

  String build(List<HealthRecord> records) => assistantInstructions(
        ownerName: 'Ayşe',
        pets: [pet('p1', 'Pamuk')],
        rules: {'sphynx': rule},
        records: records,
        clinics: [
          (clinic: clinic('Yakın Klinik', ['ultrasound']), meters: 800),
          (clinic: clinic('Uzak Klinik', ['echocardiography']), meters: 5200),
        ],
        locationIsFallback: false,
        now: now,
      );

  test('a missing test comes with the clinics that can do it', () {
    final text = build(const []);
    expect(text, contains('Eşleşmeye uygun değil: Eksik test: HCM taraması (ekokardiyografi).'));
    expect(text, contains('testini yapabilen en yakın klinikler: Uzak Klinik (5,2 km).'));
    expect(text, contains('- Yakın Klinik | 800 m | Baktığı türler: Kedi | İmkânlar: Ultrason'));
  });

  test('a valid test is listed with its end date', () {
    final text = build([
      HealthRecord(
        id: 'r1',
        petId: 'p1',
        ownerId: 'u1',
        testType: 'hcm_echo',
        vetId: 'v',
        clinicId: 'c',
        status: HealthStatus.approved,
        createdAt: DateTime(2026, 6, 1),
        approvedAt: DateTime(2026, 6, 2),
        validUntil: DateTime(2027, 6, 2),
      ),
    ]);
    expect(text, contains('Eşleşmeye uygun.'));
    expect(text, contains('Geçerli testler: HCM taraması (ekokardiyografi) (02.06.2027 tarihine kadar).'));
    expect(text, isNot(contains('testini yapabilen')));
  });

  test('a pending test tells the owner to wait, not to upload again', () {
    final text = build([
      HealthRecord(
        id: 'r1',
        petId: 'p1',
        ownerId: 'u1',
        testType: 'hcm_echo',
        vetId: 'v',
        clinicId: 'c',
        status: HealthStatus.pending,
        createdAt: DateTime(2026, 12, 4),
      ),
    ]);
    expect(text, contains('belgesi yüklendi ve veterinerin onayını bekliyor; tekrar yüklemesi gerekmez'));
    expect(text, isNot(contains('testini yapabilen')));
  });
}
