import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/clinic.dart';
import '../models/clinic_photo.dart';
import '../repositories/clinic_repository.dart';
import 'codec.dart';

class FirebaseClinicRepository implements ClinicRepository {
  final _db = FirebaseFirestore.instance;

  Clinic _clinic(DocumentSnapshot<Map<String, dynamic>> s) => Clinic.fromMap(s.id, dataOf(s));

  @override
  Stream<List<Clinic>> watchClinics() => watchQuery(_db.collection('clinics'), _clinic);

  @override
  Future<Clinic?> getClinic(String clinicId) async {
    final s = await _db.doc('clinics/$clinicId').get();
    return s.exists ? _clinic(s) : null;
  }

  @override
  Future<void> updateClinicInfo(
    String clinicId, {
    required String address,
    required String phone,
    required List<String> workingHours,
  }) =>
      _db.doc('clinics/$clinicId').update({
        'address': address,
        'phone': phone,
        'workingHours': workingHours,
      });

  @override
  Stream<ClinicPhoto?> watchClinicPhoto(String clinicId) => watchDoc(
      _db.doc('clinicPhotos/$clinicId'), (s) => ClinicPhoto.fromMap(clinicId, dataOf(s)));

  @override
  Future<void> setClinicPhoto(String clinicId, String imageBase64) => _db
      .doc('clinicPhotos/$clinicId')
      .set(ClinicPhoto(clinicId: clinicId, imageBase64: imageBase64).toMap());
}
