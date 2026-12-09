import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/pet.dart';
import '../models/pet_photo.dart';
import '../repositories/pet_repository.dart';
import 'codec.dart';
import 'match_queries.dart';

class FirebasePetRepository implements PetRepository {
  final _db = FirebaseFirestore.instance;

  Pet _pet(DocumentSnapshot<Map<String, dynamic>> s) => Pet.fromMap(s.id, dataOf(s));

  @override
  Stream<List<Pet>> watchPetsOfOwner(String ownerId) =>
      watchQuery(_db.collection('pets').where('ownerId', isEqualTo: ownerId), _pet);

  @override
  Future<Pet?> getPet(String petId) async {
    final s = await _db.doc('pets/$petId').get();
    return s.exists ? _pet(s) : null;
  }

  @override
  Stream<PetPhoto?> watchPetPhoto(String petId) =>
      watchDoc(_db.doc('petPhotos/$petId'), (s) => PetPhoto.fromMap(petId, dataOf(s)));

  @override
  Future<void> setPetPhoto(String petId, String imageBase64) =>
      _db.doc('petPhotos/$petId').set(PetPhoto(petId: petId, imageBase64: imageBase64).toMap());

  @override
  Stream<List<Pet>> watchActivePetsOfBreed(String breed) => watchQuery(
      _db.collection('pets').where('breed', isEqualTo: breed).where('active', isEqualTo: true),
      _pet);

  @override
  Future<bool> isChipInUse(String chipNo, {String? exceptPetId}) async {
    final q = await _db.collection('pets').where('chipNo', isEqualTo: chipNo).get();
    return q.docs.any((d) => d.id != exceptPetId && d.data()['active'] == true);
  }

  @override
  Future<String> addPet(Pet pet) async {
    final ref = _db.collection('pets').doc();
    await ref.set(encode(pet.toMap()));
    return ref.id;
  }

  @override
  Future<void> updatePet(Pet pet) => _db.doc('pets/${pet.id}').set(encode(pet.toMap()));

  @override
  Future<void> deactivatePet(String petId) async {
    final pet = (await getPet(petId))!;
    final pending = await pendingRequestsOfPet(_db, petId, ownerId: pet.ownerId);
    final batch = _db.batch()..update(_db.doc('pets/$petId'), {'active': false});
    for (final r in pending) {
      batch.update(r, {'status': 'cancelled'});
    }
    await batch.commit();
  }
}
