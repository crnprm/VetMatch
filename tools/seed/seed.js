// Writes fictional demo data to the Auth and Firestore emulators.
// Run with `npm run seed`: it starts the emulators, runs this file and
// exports the result to emulator-data/ (which is committed).
// The same people and pets as lib/data/fake/fake_seed.dart, plus more clinics.

import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const projectId = JSON.parse(readFileSync(path.join(root, '.firebaserc'), 'utf8')).projects.default;

// Admin SDK talks to the emulators only; no service account is needed.
process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';

const { initializeApp } = await import('firebase-admin/app');
const { getAuth } = await import('firebase-admin/auth');
const { getFirestore, GeoPoint, Timestamp } = await import('firebase-admin/firestore');

initializeApp({ projectId });
const auth = getAuth();
const db = getFirestore();

const password = 'test1234';
const now = new Date();
const daysAgo = (n) => new Date(now.getTime() - n * 24 * 3600 * 1000);
const hoursAgo = (n) => new Date(now.getTime() - n * 3600 * 1000);
const ts = (d) => Timestamp.fromDate(d);

/// The base64 photos in fake_photos.dart, so both data sets show the same pets.
function fakePhoto(name) {
  const dart = readFileSync(path.join(root, 'lib', 'data', 'fake', 'fake_photos.dart'), 'utf8');
  const start = dart.indexOf('const ' + name + ' =');
  const body = dart.slice(start, dart.indexOf(';', start));
  return [...body.matchAll(/'([^']*)'/g)].map((m) => m[1]).join('');
}

/// A 1x1 PNG, so the vet screen has an image to show.
const tinyImage =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

async function clear() {
  const base = 'projects/' + projectId;
  await fetch('http://' + process.env.FIRESTORE_EMULATOR_HOST + '/emulator/v1/' + base + '/databases/(default)/documents', { method: 'DELETE' });
  await fetch('http://' + process.env.FIREBASE_AUTH_EMULATOR_HOST + '/emulator/v1/' + base + '/accounts', { method: 'DELETE' });
}

const accounts = [
  ['owner1', 'sahip1@vetmatch.test', { role: 'owner', name: 'Ayşe Yılmaz', shareCode: 'VM-A1B2', city: 'Malatya', district: 'Battalgazi' }, '+905550000001', 'Çavuşoğlu Mah. Örnek Sok. No: 5, Battalgazi / Malatya'],
  ['owner2', 'sahip2@vetmatch.test', { role: 'owner', name: 'Mehmet Öz', shareCode: 'VM-C3D4', city: 'Malatya', district: 'Yeşilyurt' }, '+905550000002'],
  ['owner3', 'sahip3@vetmatch.test', { role: 'owner', name: 'Zeynep Ak', shareCode: 'VM-E5F6', city: 'Elazığ', district: 'Merkez' }, '+905550000003'],
  ['owner4', 'sahip4@vetmatch.test', { role: 'owner', name: 'Elif Arslan', shareCode: 'VM-G7H8', city: 'Malatya', district: 'Yeşilyurt' }, '+905550000004'],
  ['owner5', 'sahip5@vetmatch.test', { role: 'owner', name: 'Burak Çelik', shareCode: 'VM-J9K2', city: 'Malatya', district: 'Battalgazi' }, '+905550000005'],
  ['owner6', 'sahip6@vetmatch.test', { role: 'owner', name: 'Selin Koç', shareCode: 'VM-L3M4', city: 'Elazığ', district: 'Merkez' }, '+905550000006'],
  ['vet1', 'vet1@vetmatch.test', { role: 'vet', name: 'Dr. Ece Kaya', shareCode: 'VM-V1V1', clinicId: 'clinic1' }, '+905550000011'],
  ['vet2', 'vet2@vetmatch.test', { role: 'vet', name: 'Dr. Can Demir', shareCode: 'VM-V2V2', clinicId: 'clinic2' }, '+905550000012'],
  ['vet3', 'vet3@vetmatch.test', { role: 'vet', name: 'Dr. Deniz Yıldız', shareCode: 'VM-V3V3', clinicId: 'clinic4' }, '+905550000013'],
  // One vet for every other clinic, so a report can be sent to any of them.
  ['vet4', 'vet4@vetmatch.test', { role: 'vet', name: 'Dr. Ali Er', shareCode: 'VM-V4V4', clinicId: 'clinic3' }, '+905550000014'],
  ['vet5', 'vet5@vetmatch.test', { role: 'vet', name: 'Dr. Merve Tan', shareCode: 'VM-V5V5', clinicId: 'clinic5' }, '+905550000015'],
  ['vet6', 'vet6@vetmatch.test', { role: 'vet', name: 'Dr. Okan Uz', shareCode: 'VM-V6V6', clinicId: 'clinic6' }, '+905550000016'],
  ['vet7', 'vet7@vetmatch.test', { role: 'vet', name: 'Dr. Seda Bal', shareCode: 'VM-V7V7', clinicId: 'clinic7' }, '+905550000017'],
  ['vet8', 'vet8@vetmatch.test', { role: 'vet', name: 'Dr. Emre Gül', shareCode: 'VM-V8V8', clinicId: 'clinic8' }, '+905550000018'],
  ['vet9', 'vet9@vetmatch.test', { role: 'vet', name: 'Dr. Nil Ateş', shareCode: 'VM-V9V9', clinicId: 'clinic9' }, '+905550000019'],
  ['vet10', 'vet10@vetmatch.test', { role: 'vet', name: 'Dr. Umut Sarı', shareCode: 'VM-W1W1', clinicId: 'clinic10' }, '+905550000020'],
  ['vet11', 'vet11@vetmatch.test', { role: 'vet', name: 'Dr. İpek Ay', shareCode: 'VM-W2W2', clinicId: 'clinic11' }, '+905550000021'],
  ['vet12', 'vet12@vetmatch.test', { role: 'vet', name: 'Dr. Tolga Kurt', shareCode: 'VM-W3W3', clinicId: 'clinic12' }, '+905550000022'],
];

const clinic = (name, lat, lng, species, capabilities, address, phone, workingHours, googleRating) => ({
  name, location: new GeoPoint(lat, lng), species, capabilities, address, phone, workingHours, googleRating,
});
const weekdays = ['Pazartesi–Cuma: 09:00–19:00', 'Cumartesi: 10:00–16:00', 'Pazar: Kapalı'];

// All fictional; coordinates are spread around central Malatya.
const clinics = {
  clinic1: clinic('Kayısı Veteriner Kliniği', 38.3554, 38.3335, ['cat', 'dog'], ['echocardiography', 'ultrasound', 'xray'],
    'Kışla Cad. No: 12, Battalgazi / Malatya', '0422 000 00 01', weekdays, 4.7),
  clinic2: clinic('Fırat Hayvan Hastanesi', 38.3401, 38.2853, ['cat', 'dog'], ['xray', 'surgery', 'emergency_24h', 'eye_exam'],
    'Fırat Mah. Turgut Özal Bulvarı No: 48, Yeşilyurt / Malatya', '0422 000 00 02', ['Her gün: 7/24 açık'], 4.3),
  clinic3: clinic('Patiler Veteriner Polikliniği', 38.3682, 38.3101, ['cat'], ['ultrasound'],
    'Çarmuzu Mah. Patiler Sok. No: 5, Battalgazi / Malatya', '0422 000 00 03', ['Pazartesi–Cumartesi: 09:30–18:30', 'Pazar: Kapalı'], 4.9),
  clinic4: clinic('Beydağı Egzotik Hayvan Kliniği', 38.3297, 38.3418, ['cat', 'dog', 'rabbit', 'bird', 'fish'], ['exotic', 'xray'],
    'Beydağı Cad. No: 77, Yeşilyurt / Malatya', '0422 000 00 04', ['Pazartesi–Cuma: 10:00–20:00', 'Cumartesi–Pazar: 11:00–17:00'], 4.1),
  clinic5: clinic('Kernek Veteriner Kliniği', 38.3610, 38.3240, ['cat', 'dog'], ['echocardiography', 'xray', 'surgery'],
    'Kernek Mah. Sevgi Sok. No: 9, Battalgazi / Malatya', '0422 000 00 05', weekdays, 4.5),
  clinic6: clinic('İnönü Pati Kliniği', 38.3330, 38.3050, ['cat', 'dog'], ['ultrasound', 'eye_exam'],
    'İnönü Cad. No: 140, Yeşilyurt / Malatya', '0422 000 00 06', weekdays, 3.9),
  clinic7: clinic('Dilek Veteriner Polikliniği', 38.3725, 38.3480, ['dog'], ['xray', 'surgery'],
    'Dilek Mah. Bahar Sok. No: 3, Battalgazi / Malatya', '0422 000 00 07', ['Pazartesi–Cumartesi: 09:00–18:00', 'Pazar: Kapalı'], 4.2),
  clinic8: clinic('Yeşilyurt Hayvan Sağlığı Merkezi', 38.2995, 38.2470, ['cat', 'dog', 'rabbit'], ['emergency_24h', 'xray', 'ultrasound'],
    'Cumhuriyet Mah. Çınar Cad. No: 21, Yeşilyurt / Malatya', '0422 000 00 08', ['Her gün: 7/24 açık'], 4.6),
  clinic9: clinic('Battalgazi Kedi Kliniği', 38.4010, 38.3620, ['cat'], ['echocardiography', 'ultrasound'],
    'Hıdırlık Mah. Kayısı Sok. No: 14, Battalgazi / Malatya', '0422 000 00 09', weekdays, 4.8),
  clinic10: clinic('Turgut Özal Veteriner Kliniği', 38.3470, 38.2700, ['cat', 'dog'], ['xray', 'eye_exam', 'surgery'],
    'Turgut Özal Bulvarı No: 210, Yeşilyurt / Malatya', '0422 000 00 10', ['Pazartesi–Cuma: 08:30–18:30', 'Cumartesi: 09:00–14:00', 'Pazar: Kapalı'], 4.0),
  clinic11: clinic('Paşaköşkü Veteriner Kliniği', 38.3580, 38.3010, ['cat', 'dog'], ['ultrasound'],
    'Paşaköşkü Mah. Lale Sok. No: 7, Yeşilyurt / Malatya', '0422 000 00 11', weekdays, 3.7),
  clinic12: clinic('Malatya Egzotik ve Kuş Kliniği', 38.3390, 38.3240, ['rabbit', 'bird', 'fish'], ['exotic'],
    'Saray Mah. Kuşluk Sok. No: 2, Battalgazi / Malatya', '0422 000 00 12', ['Salı–Cumartesi: 10:00–18:00', 'Pazar–Pazartesi: Kapalı'], 4.4),
};

// Demo values; see the open issue in PLAN.md about verifying them.
const breedRules = {
  sphynx: { species: 'cat', breed: 'Sfenks', requiredTests: [{ testType: 'hcm_echo', validityMonths: 12 }], minAgeMonths: 12, maxAgeMonths: 84 },
  golden_retriever: {
    species: 'dog', breed: 'Golden Retriever',
    requiredTests: [{ testType: 'hip_elbow', validityMonths: 96 }, { testType: 'eye_exam', validityMonths: 12 }],
    minAgeMonths: 24, maxAgeMonths: 96,
  },
  british_shorthair: {
    species: 'cat', breed: 'British Shorthair',
    // A DNA test is done once.
    requiredTests: [{ testType: 'hcm_echo', validityMonths: 12 }, { testType: 'pkd_dna', validityMonths: 240 }],
    minAgeMonths: 12, maxAgeMonths: 84,
  },
  holland_lop: { species: 'rabbit', breed: 'Hollanda Lop', requiredTests: [{ testType: 'dental_exam', validityMonths: 12 }], minAgeMonths: 6, maxAgeMonths: 36 },
};

const pet = (ownerId, name, species, breed, sex, birthDate, neutered, chipNo) =>
  ({ ownerId, name, species, breed, sex, birthDate: ts(birthDate), neutered, chipNo, active: true });
const y = now.getFullYear();
const pets = {
  pet1: pet('owner1', 'Pamuk', 'cat', 'sphynx', 'female', new Date(y - 2, 2, 1), false, '900000000000001'),
  pet4: pet('owner1', 'Zeytin', 'cat', 'mixed', 'male', new Date(y - 1, 4, 20), true, '900000000000004'),
  pet2: pet('owner2', 'Duman', 'cat', 'sphynx', 'male', new Date(y - 3, 5, 15), false, '900000000000002'),
  pet3: pet('owner3', 'Altın', 'dog', 'golden_retriever', 'female', new Date(y - 4, 0, 10), false, '900000000000003'),
  // Added for trying the new species and breeds.
  pet5: pet('owner4', 'Karamel', 'cat', 'british_shorthair', 'female', new Date(y - 2, 7, 12), false, '900000000000005'),
  pet6: pet('owner4', 'Limon', 'bird', 'budgerigar', 'male', new Date(y - 1, 3, 3), false, ''),
  pet11: pet('owner4', 'Fındık', 'rabbit', 'holland_lop', 'male', daysAgo(540), false, '900000000000011'),
  pet7: pet('owner5', 'Paşa', 'cat', 'british_shorthair', 'male', new Date(y - 3, 9, 1), false, '900000000000007'),
  pet8: pet('owner5', 'Odin', 'dog', 'golden_retriever', 'male', new Date(y - 3, 1, 25), false, '900000000000008'),
  pet9: pet('owner6', 'Pofuduk', 'rabbit', 'holland_lop', 'female', daysAgo(430), false, '900000000000009'),
  pet10: pet('owner6', 'Mercan', 'fish', 'clownfish', 'female', daysAgo(300), false, ''),
  // More candidates, so every breed has a few; no owner has more than three pets.
  pet12: pet('owner3', 'Tarçın', 'cat', 'sphynx', 'male', new Date(y - 2, 8, 4), false, '900000000000012'),
  pet13: pet('owner5', 'Leyla', 'cat', 'sphynx', 'female', new Date(y - 3, 0, 18), false, '900000000000013'),
  pet14: pet('owner6', 'Max', 'dog', 'golden_retriever', 'male', new Date(y - 3, 6, 7), false, '900000000000014'),
  pet15: pet('owner2', 'Bal', 'dog', 'golden_retriever', 'female', new Date(y - 4, 3, 22), false, '900000000000015'),
  pet16: pet('owner1', 'Gri', 'cat', 'british_shorthair', 'male', new Date(y - 2, 10, 30), false, '900000000000016'),
  pet17: pet('owner2', 'Kartopu', 'rabbit', 'holland_lop', 'male', daysAgo(600), false, '900000000000017'),
  pet18: pet('owner3', 'Badem', 'rabbit', 'holland_lop', 'female', daysAgo(400), false, '900000000000018'),
};

function approved(petId, ownerId, testType, vetId, clinicId, months) {
  const approvedAt = daysAgo(30);
  const validUntil = new Date(approvedAt);
  validUntil.setMonth(validUntil.getMonth() + months);
  return {
    petId, ownerId, testType, vetId, clinicId, status: 'approved',
    createdAt: ts(daysAgo(32)), approvedAt: ts(approvedAt), validUntil: ts(validUntil),
  };
}
const records = {
  record1: approved('pet1', 'owner1', 'hcm_echo', 'vet1', 'clinic1', 12),
  record2: approved('pet2', 'owner2', 'hcm_echo', 'vet1', 'clinic1', 12),
  record3: approved('pet3', 'owner3', 'hip_elbow', 'vet2', 'clinic2', 96),
  record4: { petId: 'pet3', ownerId: 'owner3', testType: 'eye_exam', vetId: 'vet2', clinicId: 'clinic2', status: 'pending', createdAt: ts(daysAgo(1)) },
  record5: approved('pet5', 'owner4', 'hcm_echo', 'vet1', 'clinic1', 12),
  record6: approved('pet5', 'owner4', 'pkd_dna', 'vet1', 'clinic1', 240),
  record7: approved('pet7', 'owner5', 'hcm_echo', 'vet1', 'clinic1', 12),
  record8: { petId: 'pet7', ownerId: 'owner5', testType: 'pkd_dna', vetId: 'vet1', clinicId: 'clinic1', status: 'pending', createdAt: ts(hoursAgo(20)) },
  record9: approved('pet8', 'owner5', 'hip_elbow', 'vet2', 'clinic2', 96),
  record10: approved('pet8', 'owner5', 'eye_exam', 'vet2', 'clinic2', 12),
  record11: approved('pet9', 'owner6', 'dental_exam', 'vet3', 'clinic4', 12),
  record12: approved('pet11', 'owner4', 'dental_exam', 'vet3', 'clinic4', 12),
  record13: approved('pet12', 'owner3', 'hcm_echo', 'vet1', 'clinic1', 12),
  record14: approved('pet13', 'owner5', 'hcm_echo', 'vet1', 'clinic1', 12),
  record15: approved('pet14', 'owner6', 'hip_elbow', 'vet2', 'clinic2', 96),
  record16: approved('pet14', 'owner6', 'eye_exam', 'vet2', 'clinic2', 12),
  record17: approved('pet15', 'owner2', 'hip_elbow', 'vet2', 'clinic2', 96),
  record18: approved('pet15', 'owner2', 'eye_exam', 'vet2', 'clinic2', 12),
  record19: approved('pet16', 'owner1', 'hcm_echo', 'vet1', 'clinic1', 12),
  record20: approved('pet16', 'owner1', 'pkd_dna', 'vet1', 'clinic1', 240),
  record21: approved('pet17', 'owner2', 'dental_exam', 'vet3', 'clinic4', 12),
  record22: approved('pet18', 'owner3', 'dental_exam', 'vet3', 'clinic4', 12),
};

async function main() {
  await clear();
  const batch = db.batch();
  for (const [uid, email, user, phone, address] of accounts) {
    await auth.createUser({ uid, email, password, displayName: user.name });
    batch.set(db.doc('users/' + uid), user);
    batch.set(db.doc('users/' + uid + '/private/contact'), address ? { phone, address } : { phone });
  }
  for (const [id, c] of Object.entries(clinics)) batch.set(db.doc('clinics/' + id), c);
  batch.set(db.doc('clinics/clinic1/reviews/owner2'), {
    authorName: 'Mehmet Öz', rating: 5, comment: 'Ekokardiyografi için randevu hızlı verildi.', createdAt: ts(daysAgo(20)),
  });
  for (const [id, r] of Object.entries(breedRules)) batch.set(db.doc('breedRules/' + id), r);
  for (const [id, p] of Object.entries(pets)) batch.set(db.doc('pets/' + id), p);
  batch.set(db.doc('petPhotos/pet1'), { imageBase64: fakePhoto('pamukPhotoBase64') });
  batch.set(db.doc('petPhotos/pet4'), { imageBase64: fakePhoto('zeytinPhotoBase64') });
  batch.set(db.doc('petPhotos/pet16'), { imageBase64: fakePhoto('griPhotoBase64') });
  batch.set(db.doc('userPhotos/owner1'), { imageBase64: fakePhoto('aysePhotoBase64') });
  batch.set(db.doc('userPhotos/owner2'), { imageBase64: fakePhoto('mehmetPhotoBase64') });
  batch.set(db.doc('petPhotos/pet2'), { imageBase64: fakePhoto('dumanPhotoBase64') });
  batch.set(db.doc('petPhotos/pet15'), { imageBase64: fakePhoto('balPhotoBase64') });
  batch.set(db.doc('petPhotos/pet17'), { imageBase64: fakePhoto('kartopuPhotoBase64') });
  batch.set(db.doc('userPhotos/owner3'), { imageBase64: fakePhoto('zeynepPhotoBase64') });
  batch.set(db.doc('petPhotos/pet3'), { imageBase64: fakePhoto('altinPhotoBase64') });
  batch.set(db.doc('petPhotos/pet12'), { imageBase64: fakePhoto('tarcinPhotoBase64') });
  batch.set(db.doc('petPhotos/pet18'), { imageBase64: fakePhoto('bademPhotoBase64') });
  batch.set(db.doc('userPhotos/owner4'), { imageBase64: fakePhoto('elifPhotoBase64') });
  batch.set(db.doc('petPhotos/pet5'), { imageBase64: fakePhoto('karamelPhotoBase64') });
  batch.set(db.doc('petPhotos/pet6'), { imageBase64: fakePhoto('limonPhotoBase64') });
  batch.set(db.doc('petPhotos/pet11'), { imageBase64: fakePhoto('findikPhotoBase64') });
  batch.set(db.doc('petPhotos/pet7'), { imageBase64: fakePhoto('pasaPhotoBase64') });
  batch.set(db.doc('petPhotos/pet8'), { imageBase64: fakePhoto('odinPhotoBase64') });
  batch.set(db.doc('petPhotos/pet13'), { imageBase64: fakePhoto('leylaPhotoBase64') });
  batch.set(db.doc('petPhotos/pet9'), { imageBase64: fakePhoto('pofudukPhotoBase64') });
  batch.set(db.doc('petPhotos/pet10'), { imageBase64: fakePhoto('mercanPhotoBase64') });
  batch.set(db.doc('petPhotos/pet14'), { imageBase64: fakePhoto('maxPhotoBase64') });
  batch.set(db.doc('userPhotos/owner5'), { imageBase64: fakePhoto('burakPhotoBase64') });
  batch.set(db.doc('userPhotos/owner6'), { imageBase64: fakePhoto('selinPhotoBase64') });
  for (let i = 1; i <= 12; i++) {
    batch.set(db.doc('clinicPhotos/clinic' + i), { imageBase64: fakePhoto('clinic' + i + 'PhotoBase64') });
  }
  // The pending records get a fictional report the vet can read; the rest keep the 1x1 image.
  const reportImages = { record4: 'altinEyeReportBase64', record8: 'pasaPkdReportBase64' };
  for (const [id, r] of Object.entries(records)) {
    batch.set(db.doc('healthRecords/' + id), r);
    const image = reportImages[id] ? fakePhoto(reportImages[id]) : tinyImage;
    batch.set(db.doc('healthDocuments/' + id), { ownerId: r.ownerId, vetId: r.vetId, imageBase64: image });
  }
  const sent = ts(hoursAgo(5));
  batch.set(db.doc('matchRequests/pet2_pet1'), {
    fromPetId: 'pet2', toPetId: 'pet1', fromOwnerId: 'owner2', toOwnerId: 'owner1',
    status: 'pending', createdAt: sent, resendAllowed: false, sendCount: 1, windowStart: sent,
  });
  batch.set(db.doc('requestStats/owner2_owner1'), { fromUid: 'owner2', toUid: 'owner1', sendCount: 1, windowStart: sent });
  batch.set(db.doc('users/owner1/spamSenders/owner3'), { flaggedAt: ts(hoursAgo(2)) });
  await batch.commit();
  console.log('Seed tamam: ' + accounts.length + ' hesap, ' + Object.keys(clinics).length + ' klinik, ' + Object.keys(pets).length + ' hayvan.');
}

await main();
