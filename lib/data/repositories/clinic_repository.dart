import '../models/clinic.dart';
import '../models/clinic_photo.dart';

abstract interface class ClinicRepository {
  /// All clinics; filtering and distance are done on the phone.
  Stream<List<Clinic>> watchClinics();

  Future<Clinic?> getClinic(String clinicId);

  /// A vet of the clinic changes the contact fields; the rest stays seed-only.
  Future<void> updateClinicInfo(
    String clinicId, {
    required String address,
    required String phone,
    required List<String> workingHours,
  });

  Stream<ClinicPhoto?> watchClinicPhoto(String clinicId);

  Future<void> setClinicPhoto(String clinicId, String imageBase64);
}
