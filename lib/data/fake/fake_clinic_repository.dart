import '../models/clinic.dart';
import '../models/clinic_photo.dart';
import '../repositories/clinic_repository.dart';
import 'fake_store.dart';

class FakeClinicRepository implements ClinicRepository {
  FakeClinicRepository(this._s);

  final FakeStore _s;

  @override
  Stream<List<Clinic>> watchClinics() => _s.watch(() => _s.clinics.values.toList());

  @override
  Future<Clinic?> getClinic(String clinicId) async => _s.clinics[clinicId];

  @override
  Future<void> updateClinicInfo(
    String clinicId, {
    required String address,
    required String phone,
    required List<String> workingHours,
  }) async {
    final c = _s.clinics[clinicId]!;
    _s.clinics[clinicId] = Clinic.fromMap(clinicId, {
      ...c.toMap(),
      'address': address,
      'phone': phone,
      'workingHours': workingHours,
    });
    _s.notify();
  }

  @override
  Stream<ClinicPhoto?> watchClinicPhoto(String clinicId) =>
      _s.watch(() => _s.clinicPhotos[clinicId]);

  @override
  Future<void> setClinicPhoto(String clinicId, String imageBase64) async {
    _s.clinicPhotos[clinicId] =
        ClinicPhoto(clinicId: clinicId, imageBase64: imageBase64);
    _s.notify();
  }
}
