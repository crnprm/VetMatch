import 'package:latlong2/latlong.dart';

import '../models/app_user.dart';
import '../models/breed_rule.dart';
import '../models/clinic.dart';
import '../models/clinic_photo.dart';
import '../models/health_document.dart';
import '../models/health_record.dart';
import '../models/match_request.dart';
import '../models/pet.dart';
import '../models/pet_photo.dart';
import '../models/review.dart';
import '../models/spam_sender.dart';
import '../models/species.dart';
import '../models/user_photo.dart';
import 'fake_photos.dart';
import 'fake_store.dart';

/// Password of every fake account.
const fakePassword = 'test1234';

/// A 1x1 PNG, so the vet screen has an image to show.
const _tinyImage =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

/// Fills [store] with fictional demo data. Accounts:
/// - sahip1@vetmatch.test  Ayşe   (Sfenks Pamuk, eligible; incoming request;
///                                 British Gri, eligible)
/// - sahip2@vetmatch.test  Mehmet (Sfenks Duman, eligible; sent the request;
///                                 Golden Bal and Hollanda Lop Kartopu, eligible)
/// - sahip3@vetmatch.test  Zeynep (Golden Altın, one pending test; in Ayşe's spam box;
///                                 Sfenks Tarçın and Hollanda Lop Badem, eligible)
/// - sahip4@vetmatch.test  Elif   (British Karamel, eligible; budgie Limon;
///                                 Hollanda Lop Fındık, eligible)
/// - sahip5@vetmatch.test  Burak  (British Paşa, PKD1 test pending; Golden Odin, eligible;
///                                 Sfenks Leyla, eligible)
/// - sahip6@vetmatch.test  Selin  (Hollanda Lop Pofuduk, eligible; clownfish Mercan;
///                                 Golden Max, eligible)
/// Every owner has at most three pets, and every eligible pet has one or two
/// candidates.
/// - vet1@vetmatch.test    Dr. Ece Kaya     (Kayısı Veteriner Kliniği)
/// - vet2@vetmatch.test    Dr. Can Demir    (Fırat Hayvan Hastanesi)
/// - vet3@vetmatch.test    Dr. Deniz Yıldız (Beydağı Egzotik Hayvan Kliniği)
/// - vet4@vetmatch.test    Dr. Ali Er       (Patiler Veteriner Polikliniği)
FakeStore seedFakeStore({DateTime? now}) {
  final t = now ?? DateTime.now();
  final s = FakeStore();

  void account(String email, AppUser user, String phone) {
    s.accounts[email] = (uid: user.id, password: fakePassword);
    s.users[user.id] = user;
    s.phones[user.id] = phone;
  }

  account('sahip1@vetmatch.test',
      const AppUser(id: 'owner1', role: UserRole.owner, name: 'Ayşe Yılmaz', shareCode: 'VM-A1B2', city: 'Malatya', district: 'Battalgazi'),
      '+905550000001');
  account('sahip2@vetmatch.test',
      const AppUser(id: 'owner2', role: UserRole.owner, name: 'Mehmet Öz', shareCode: 'VM-C3D4', city: 'Malatya', district: 'Yeşilyurt'),
      '+905550000002');
  account('sahip3@vetmatch.test',
      const AppUser(id: 'owner3', role: UserRole.owner, name: 'Zeynep Ak', shareCode: 'VM-E5F6', city: 'Elazığ', district: 'Merkez'),
      '+905550000003');
  account('sahip4@vetmatch.test',
      const AppUser(id: 'owner4', role: UserRole.owner, name: 'Elif Arslan', shareCode: 'VM-G7H8', city: 'Malatya', district: 'Yeşilyurt'),
      '+905550000004');
  account('sahip5@vetmatch.test',
      const AppUser(id: 'owner5', role: UserRole.owner, name: 'Burak Çelik', shareCode: 'VM-J9K2', city: 'Malatya', district: 'Battalgazi'),
      '+905550000005');
  account('sahip6@vetmatch.test',
      const AppUser(id: 'owner6', role: UserRole.owner, name: 'Selin Koç', shareCode: 'VM-L3M4', city: 'Elazığ', district: 'Merkez'),
      '+905550000006');
  s.addresses['owner1'] = 'Çavuşoğlu Mah. Örnek Sok. No: 5, Battalgazi / Malatya';
  account('vet1@vetmatch.test',
      const AppUser(id: 'vet1', role: UserRole.vet, name: 'Dr. Ece Kaya', shareCode: 'VM-V1V1', clinicId: 'clinic1'),
      '+905550000011');
  account('vet2@vetmatch.test',
      const AppUser(id: 'vet2', role: UserRole.vet, name: 'Dr. Can Demir', shareCode: 'VM-V2V2', clinicId: 'clinic2'),
      '+905550000012');
  account('vet3@vetmatch.test',
      const AppUser(id: 'vet3', role: UserRole.vet, name: 'Dr. Deniz Yıldız', shareCode: 'VM-V3V3', clinicId: 'clinic4'),
      '+905550000013');
  account('vet4@vetmatch.test',
      const AppUser(id: 'vet4', role: UserRole.vet, name: 'Dr. Ali Er', shareCode: 'VM-V4V4', clinicId: 'clinic3'),
      '+905550000014');

  for (final c in [
    const Clinic(
      id: 'clinic1',
      name: 'Kayısı Veteriner Kliniği',
      location: LatLng(38.3554, 38.3335),
      species: [Species.cat, Species.dog],
      capabilities: ['echocardiography', 'ultrasound', 'xray'],
      address: 'Kışla Cad. No: 12, Battalgazi / Malatya',
      phone: '0422 000 00 01',
      workingHours: [
        'Pazartesi–Cuma: 09:00–19:00',
        'Cumartesi: 10:00–16:00',
        'Pazar: Kapalı',
      ],
      googleRating: 4.7,
    ),
    const Clinic(
      id: 'clinic2',
      name: 'Fırat Hayvan Hastanesi',
      location: LatLng(38.3401, 38.2853),
      species: [Species.cat, Species.dog],
      capabilities: ['xray', 'surgery', 'emergency_24h', 'eye_exam'],
      address: 'Fırat Mah. Turgut Özal Bulvarı No: 48, Yeşilyurt / Malatya',
      phone: '0422 000 00 02',
      workingHours: ['Her gün: 7/24 açık'],
      googleRating: 4.3,
    ),
    const Clinic(
      id: 'clinic3',
      name: 'Patiler Veteriner Polikliniği',
      location: LatLng(38.3682, 38.3101),
      species: [Species.cat],
      capabilities: ['ultrasound'],
      address: 'Çarmuzu Mah. Patiler Sok. No: 5, Battalgazi / Malatya',
      phone: '0422 000 00 03',
      workingHours: ['Pazartesi–Cumartesi: 09:30–18:30', 'Pazar: Kapalı'],
      googleRating: 4.9,
    ),
    const Clinic(
      id: 'clinic4',
      name: 'Beydağı Egzotik Hayvan Kliniği',
      location: LatLng(38.3297, 38.3418),
      species: [Species.cat, Species.dog, Species.rabbit, Species.bird, Species.fish],
      capabilities: ['exotic', 'xray'],
      address: 'Beydağı Cad. No: 77, Yeşilyurt / Malatya',
      phone: '0422 000 00 04',
      workingHours: [
        'Pazartesi–Cuma: 10:00–20:00',
        'Cumartesi–Pazar: 11:00–17:00',
      ],
      googleRating: 4.1,
    ),
  ]) {
    s.clinics[c.id] = c;
  }

  s.reviews['clinic1'] = {
    'owner2': Review(
      clinicId: 'clinic1',
      authorId: 'owner2',
      authorName: 'Mehmet Öz',
      rating: 5,
      comment: 'Ekokardiyografi için randevu hızlı verildi.',
      createdAt: t.subtract(const Duration(days: 20)),
    ),
  };

  // Demo values; see the open issue in PLAN.md about verifying them.
  s.breedRules['sphynx'] = const BreedRule(
    id: 'sphynx',
    species: Species.cat,
    breed: 'Sfenks',
    requiredTests: [RequiredTest(testType: 'hcm_echo', validityMonths: 12)],
    minAgeMonths: 12,
    maxAgeMonths: 84,
  );
  s.breedRules['golden_retriever'] = const BreedRule(
    id: 'golden_retriever',
    species: Species.dog,
    breed: 'Golden Retriever',
    requiredTests: [
      RequiredTest(testType: 'hip_elbow', validityMonths: 96),
      RequiredTest(testType: 'eye_exam', validityMonths: 12),
    ],
    minAgeMonths: 24,
    maxAgeMonths: 96,
  );
  s.breedRules['british_shorthair'] = const BreedRule(
    id: 'british_shorthair',
    species: Species.cat,
    breed: 'British Shorthair',
    requiredTests: [
      RequiredTest(testType: 'hcm_echo', validityMonths: 12),
      // A DNA test is done once.
      RequiredTest(testType: 'pkd_dna', validityMonths: 240),
    ],
    minAgeMonths: 12,
    maxAgeMonths: 84,
  );
  s.breedRules['holland_lop'] = const BreedRule(
    id: 'holland_lop',
    species: Species.rabbit,
    breed: 'Hollanda Lop',
    requiredTests: [RequiredTest(testType: 'dental_exam', validityMonths: 12)],
    minAgeMonths: 6,
    maxAgeMonths: 36,
  );

  for (final p in [
    Pet(
      id: 'pet1',
      ownerId: 'owner1',
      name: 'Pamuk',
      species: Species.cat,
      breed: 'sphynx',
      sex: Sex.female,
      birthDate: DateTime(t.year - 2, 3, 1),
      neutered: false,
      chipNo: '900000000000001',
      active: true,
    ),
    // Not in the demo scenario: a second pet so owner1's list has two.
    Pet(
      id: 'pet4',
      ownerId: 'owner1',
      name: 'Zeytin',
      species: Species.cat,
      breed: 'mixed',
      sex: Sex.male,
      birthDate: DateTime(t.year - 1, 5, 20),
      neutered: true,
      chipNo: '900000000000004',
      active: true,
    ),
    Pet(
      id: 'pet2',
      ownerId: 'owner2',
      name: 'Duman',
      species: Species.cat,
      breed: 'sphynx',
      sex: Sex.male,
      birthDate: DateTime(t.year - 3, 6, 15),
      neutered: false,
      chipNo: '900000000000002',
      active: true,
    ),
    Pet(
      id: 'pet3',
      ownerId: 'owner3',
      name: 'Altın',
      species: Species.dog,
      breed: 'golden_retriever',
      sex: Sex.female,
      birthDate: DateTime(t.year - 4, 1, 10),
      neutered: false,
      chipNo: '900000000000003',
      active: true,
    ),
    // Added for trying the new species and breeds.
    Pet(
      id: 'pet5',
      ownerId: 'owner4',
      name: 'Karamel',
      species: Species.cat,
      breed: 'british_shorthair',
      sex: Sex.female,
      birthDate: DateTime(t.year - 2, 8, 12),
      neutered: false,
      chipNo: '900000000000005',
      active: true,
    ),
    Pet(
      id: 'pet6',
      ownerId: 'owner4',
      name: 'Limon',
      species: Species.bird,
      breed: 'budgerigar',
      sex: Sex.male,
      birthDate: DateTime(t.year - 1, 4, 3),
      neutered: false,
      chipNo: '',
      active: true,
    ),
    Pet(
      id: 'pet11',
      ownerId: 'owner4',
      name: 'Fındık',
      species: Species.rabbit,
      breed: 'holland_lop',
      sex: Sex.male,
      birthDate: t.subtract(const Duration(days: 540)),
      neutered: false,
      chipNo: '900000000000011',
      active: true,
    ),
    Pet(
      id: 'pet7',
      ownerId: 'owner5',
      name: 'Paşa',
      species: Species.cat,
      breed: 'british_shorthair',
      sex: Sex.male,
      birthDate: DateTime(t.year - 3, 10, 1),
      neutered: false,
      chipNo: '900000000000007',
      active: true,
    ),
    Pet(
      id: 'pet8',
      ownerId: 'owner5',
      name: 'Odin',
      species: Species.dog,
      breed: 'golden_retriever',
      sex: Sex.male,
      birthDate: DateTime(t.year - 3, 2, 25),
      neutered: false,
      chipNo: '900000000000008',
      active: true,
    ),
    Pet(
      id: 'pet9',
      ownerId: 'owner6',
      name: 'Pofuduk',
      species: Species.rabbit,
      breed: 'holland_lop',
      sex: Sex.female,
      birthDate: t.subtract(const Duration(days: 430)),
      neutered: false,
      chipNo: '900000000000009',
      active: true,
    ),
    Pet(
      id: 'pet10',
      ownerId: 'owner6',
      name: 'Mercan',
      species: Species.fish,
      breed: 'clownfish',
      sex: Sex.female,
      birthDate: t.subtract(const Duration(days: 300)),
      neutered: false,
      chipNo: '',
      active: true,
    ),
    // More candidates, so every breed has a few.
    Pet(
      id: 'pet12',
      ownerId: 'owner3',
      name: 'Tarçın',
      species: Species.cat,
      breed: 'sphynx',
      sex: Sex.male,
      birthDate: DateTime(t.year - 2, 9, 4),
      neutered: false,
      chipNo: '900000000000012',
      active: true,
    ),
    Pet(
      id: 'pet13',
      ownerId: 'owner5',
      name: 'Leyla',
      species: Species.cat,
      breed: 'sphynx',
      sex: Sex.female,
      birthDate: DateTime(t.year - 3, 1, 18),
      neutered: false,
      chipNo: '900000000000013',
      active: true,
    ),
    Pet(
      id: 'pet14',
      ownerId: 'owner6',
      name: 'Max',
      species: Species.dog,
      breed: 'golden_retriever',
      sex: Sex.male,
      birthDate: DateTime(t.year - 3, 7, 7),
      neutered: false,
      chipNo: '900000000000014',
      active: true,
    ),
    Pet(
      id: 'pet15',
      ownerId: 'owner2',
      name: 'Bal',
      species: Species.dog,
      breed: 'golden_retriever',
      sex: Sex.female,
      birthDate: DateTime(t.year - 4, 4, 22),
      neutered: false,
      chipNo: '900000000000015',
      active: true,
    ),
    Pet(
      id: 'pet16',
      ownerId: 'owner1',
      name: 'Gri',
      species: Species.cat,
      breed: 'british_shorthair',
      sex: Sex.male,
      birthDate: DateTime(t.year - 2, 11, 30),
      neutered: false,
      chipNo: '900000000000016',
      active: true,
    ),
    Pet(
      id: 'pet17',
      ownerId: 'owner2',
      name: 'Kartopu',
      species: Species.rabbit,
      breed: 'holland_lop',
      sex: Sex.male,
      birthDate: t.subtract(const Duration(days: 600)),
      neutered: false,
      chipNo: '900000000000017',
      active: true,
    ),
    Pet(
      id: 'pet18',
      ownerId: 'owner3',
      name: 'Badem',
      species: Species.rabbit,
      breed: 'holland_lop',
      sex: Sex.female,
      birthDate: t.subtract(const Duration(days: 400)),
      neutered: false,
      chipNo: '900000000000018',
      active: true,
    ),
  ]) {
    s.pets[p.id] = p;
  }
  s.petPhotos['pet1'] = const PetPhoto(petId: 'pet1', imageBase64: pamukPhotoBase64);
  s.petPhotos['pet4'] = const PetPhoto(petId: 'pet4', imageBase64: zeytinPhotoBase64);
  s.petPhotos['pet16'] = const PetPhoto(petId: 'pet16', imageBase64: griPhotoBase64);
  s.userPhotos['owner1'] = const UserPhoto(uid: 'owner1', imageBase64: aysePhotoBase64);
  s.userPhotos['owner2'] = const UserPhoto(uid: 'owner2', imageBase64: mehmetPhotoBase64);
  s.petPhotos['pet2'] = const PetPhoto(petId: 'pet2', imageBase64: dumanPhotoBase64);
  s.petPhotos['pet15'] = const PetPhoto(petId: 'pet15', imageBase64: balPhotoBase64);
  s.petPhotos['pet17'] = const PetPhoto(petId: 'pet17', imageBase64: kartopuPhotoBase64);
  s.userPhotos['owner3'] = const UserPhoto(uid: 'owner3', imageBase64: zeynepPhotoBase64);
  s.petPhotos['pet3'] = const PetPhoto(petId: 'pet3', imageBase64: altinPhotoBase64);
  s.petPhotos['pet12'] = const PetPhoto(petId: 'pet12', imageBase64: tarcinPhotoBase64);
  s.petPhotos['pet18'] = const PetPhoto(petId: 'pet18', imageBase64: bademPhotoBase64);
  s.userPhotos['owner4'] = const UserPhoto(uid: 'owner4', imageBase64: elifPhotoBase64);
  s.petPhotos['pet5'] = const PetPhoto(petId: 'pet5', imageBase64: karamelPhotoBase64);
  s.petPhotos['pet6'] = const PetPhoto(petId: 'pet6', imageBase64: limonPhotoBase64);
  s.petPhotos['pet11'] = const PetPhoto(petId: 'pet11', imageBase64: findikPhotoBase64);
  s.petPhotos['pet7'] = const PetPhoto(petId: 'pet7', imageBase64: pasaPhotoBase64);
  s.petPhotos['pet8'] = const PetPhoto(petId: 'pet8', imageBase64: odinPhotoBase64);
  s.petPhotos['pet13'] = const PetPhoto(petId: 'pet13', imageBase64: leylaPhotoBase64);
  s.petPhotos['pet9'] = const PetPhoto(petId: 'pet9', imageBase64: pofudukPhotoBase64);
  s.petPhotos['pet10'] = const PetPhoto(petId: 'pet10', imageBase64: mercanPhotoBase64);
  s.petPhotos['pet14'] = const PetPhoto(petId: 'pet14', imageBase64: maxPhotoBase64);
  s.userPhotos['owner5'] = const UserPhoto(uid: 'owner5', imageBase64: burakPhotoBase64);
  s.userPhotos['owner6'] = const UserPhoto(uid: 'owner6', imageBase64: selinPhotoBase64);
  s.clinicPhotos['clinic1'] = const ClinicPhoto(clinicId: 'clinic1', imageBase64: clinic1PhotoBase64);
  s.clinicPhotos['clinic2'] = const ClinicPhoto(clinicId: 'clinic2', imageBase64: clinic2PhotoBase64);
  s.clinicPhotos['clinic3'] = const ClinicPhoto(clinicId: 'clinic3', imageBase64: clinic3PhotoBase64);
  s.clinicPhotos['clinic4'] = const ClinicPhoto(clinicId: 'clinic4', imageBase64: clinic4PhotoBase64);

  void record(HealthRecord r, {String image = _tinyImage}) {
    s.healthRecords[r.id] = r;
    s.healthDocuments[r.id] = HealthDocument(
      recordId: r.id,
      ownerId: r.ownerId,
      vetId: r.vetId,
      imageBase64: image,
    );
  }

  HealthRecord approved(String id, String petId, String ownerId, String test, String vetId, String clinicId, int months) {
    final approvedAt = t.subtract(const Duration(days: 30));
    return HealthRecord(
      id: id,
      petId: petId,
      ownerId: ownerId,
      testType: test,
      vetId: vetId,
      clinicId: clinicId,
      status: HealthStatus.approved,
      createdAt: approvedAt.subtract(const Duration(days: 2)),
      approvedAt: approvedAt,
      validUntil: DateTime(approvedAt.year, approvedAt.month + months, approvedAt.day),
    );
  }

  record(approved('record1', 'pet1', 'owner1', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record2', 'pet2', 'owner2', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record3', 'pet3', 'owner3', 'hip_elbow', 'vet2', 'clinic2', 96));
  record(HealthRecord(
    id: 'record4',
    petId: 'pet3',
    ownerId: 'owner3',
    testType: 'eye_exam',
    vetId: 'vet2',
    clinicId: 'clinic2',
    status: HealthStatus.pending,
    createdAt: t.subtract(const Duration(days: 1)),
  ), image: altinEyeReportBase64);
  record(approved('record5', 'pet5', 'owner4', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record6', 'pet5', 'owner4', 'pkd_dna', 'vet1', 'clinic1', 240));
  record(approved('record7', 'pet7', 'owner5', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(HealthRecord(
    id: 'record8',
    petId: 'pet7',
    ownerId: 'owner5',
    testType: 'pkd_dna',
    vetId: 'vet1',
    clinicId: 'clinic1',
    status: HealthStatus.pending,
    createdAt: t.subtract(const Duration(hours: 20)),
  ), image: pasaPkdReportBase64);
  record(approved('record9', 'pet8', 'owner5', 'hip_elbow', 'vet2', 'clinic2', 96));
  record(approved('record10', 'pet8', 'owner5', 'eye_exam', 'vet2', 'clinic2', 12));
  record(approved('record11', 'pet9', 'owner6', 'dental_exam', 'vet3', 'clinic4', 12));
  record(approved('record12', 'pet11', 'owner4', 'dental_exam', 'vet3', 'clinic4', 12));
  record(approved('record13', 'pet12', 'owner3', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record14', 'pet13', 'owner5', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record15', 'pet14', 'owner6', 'hip_elbow', 'vet2', 'clinic2', 96));
  record(approved('record16', 'pet14', 'owner6', 'eye_exam', 'vet2', 'clinic2', 12));
  record(approved('record17', 'pet15', 'owner2', 'hip_elbow', 'vet2', 'clinic2', 96));
  record(approved('record18', 'pet15', 'owner2', 'eye_exam', 'vet2', 'clinic2', 12));
  record(approved('record19', 'pet16', 'owner1', 'hcm_echo', 'vet1', 'clinic1', 12));
  record(approved('record20', 'pet16', 'owner1', 'pkd_dna', 'vet1', 'clinic1', 240));
  record(approved('record21', 'pet17', 'owner2', 'dental_exam', 'vet3', 'clinic4', 12));
  record(approved('record22', 'pet18', 'owner3', 'dental_exam', 'vet3', 'clinic4', 12));

  final sent = t.subtract(const Duration(hours: 5));
  final request = MatchRequest(
    fromPetId: 'pet2',
    toPetId: 'pet1',
    fromOwnerId: 'owner2',
    toOwnerId: 'owner1',
    status: MatchStatus.pending,
    createdAt: sent,
    resendAllowed: false,
    sendCount: 1,
    windowStart: sent,
  );
  s.matchRequests[request.id] = request;

  s.spamSenders['owner1'] = {
    'owner3': SpamSender(senderUid: 'owner3', flaggedAt: t.subtract(const Duration(hours: 2))),
  };

  return s;
}
